#!/usr/bin/env node
// Zero-dependency vault index + graph queries for the Obsidian second brain.
//
// Runs on any machine that has Node (Claude Code is a Node app, so Node is
// guaranteed wherever this skill runs). No Python, no jq, no npm install.
// Cross-platform: paths are normalised to forward slashes internally.
//
// Usage (run from the vault root, or pass it as the last arg):
//   node vault-index.mjs build            # (re)build .vault-index.json
//   node vault-index.mjs check            # exit 0 if fresh, 1 if stale
//   node vault-index.mjs orphans          # notes with 0 inbound links
//   node vault-index.mjs isolated         # 0 in AND 0 out
//   node vault-index.mjs unresolved       # dead / ambiguous-cross-folder links
//   node vault-index.mjs no-frontmatter   # notes missing YAML frontmatter
//   node vault-index.mjs ambiguous        # basenames shared by >1 note
//   node vault-index.mjs tags             # tag -> count (desc)
//   node vault-index.mjs hubs [n=10]      # most-linked-to notes
//   node vault-index.mjs backlinks <path> # who links to <path>
//   node vault-index.mjs stale-logs [d=30]# session logs older than d days
//   node vault-index.mjs stranded         # work-notes unreachable from index chain
//   node vault-index.mjs summary          # one-line counts
//   node vault-index.mjs search <terms..> # ranked full-text search (BM25-lite)
//                                         #   flags: -n=15 (results), --tag=x, --type=y
//
// Query subcommands auto-(re)build the index when stale. `.vault-index.json` is
// gitignored (derived).

import fs from "node:fs";
import path from "node:path";

const INDEX = ".vault-index.json";
const SKIP = [".git", "node_modules", ".obsidian", ".claude",
  ".playwright-mcp", ".opencode", ".pytest_cache", "_archive", ".trash"];
const NAV_EXEMPT = ["01-daily/", "07-session-logs/", "_templates/"];
const ORPHAN_EXEMPT_BASE = new Set(["CLAUDE.md", "MEMORY.md"]);
const WATCH = ["02-projects/", "04-research/", "06-references/"];
const LINK_RE = /\[\[([^\]\|#]+)(?:[#\|][^\]]*)?\]\]/g;
const FM_RE = /^---\n([\s\S]*?)\n---/;

const rel = (root, p) => path.relative(root, p).split(path.sep).join("/");

// Links quoted as examples inside code are documentation, not graph edges.
const linkText = (t) => t
  .replace(/^ {0,3}(`{3,}|~{3,})[\s\S]*?^ {0,3}\1/gm, "")
  .replace(/`[^`\n]*`/g, "");

function findNotes(root) {
  const out = [];
  (function walk(dir) {
    let entries;
    try { entries = fs.readdirSync(dir, { withFileTypes: true }); }
    catch { return; }
    for (const e of entries) {
      const full = path.join(dir, e.name);
      if (e.isDirectory()) {
        // `_archive` is skipped everywhere except under 07-session-logs/, where
        // /rotate-session-logs parks real notes that the rest of the vault still links to.
        const isLogArchive = e.name === "_archive" && rel(root, full).startsWith("07-session-logs/");
        if (SKIP.includes(e.name) && !isLogArchive) continue;
        walk(full);
      } else if (e.name.endsWith(".md")) {
        out.push(rel(root, full));
      }
    }
  })(root);
  return out.sort();
}

function parseFrontmatter(text) {
  const m = FM_RE.exec(text);
  let title = null, type = null, tags = [];
  if (m) {
    const body = m[1];
    const t = body.match(/^title:\s*"?(.+?)"?\s*$/m); if (t) title = t[1].trim();
    const ty = body.match(/^type:\s*(.+)$/m); if (ty) type = ty[1].trim();
    const inline = body.match(/^tags:\s*\[(.*?)\]/m);
    if (inline) {
      tags = inline[1].split(",").map(x => x.trim().replace(/^["']|["']$/g, "").replace(/^#/, "")).filter(Boolean);
    } else {
      const block = body.match(/^tags:\s*\n((?:\s*-\s*.+\n?)+)/m);
      if (block) tags = [...block[1].matchAll(/-\s*(.+)/g)].map(x => x[1].trim().replace(/^["']|["']$/g, "").replace(/^#/, ""));
    }
  }
  return { title, type, tags, hasFrontmatter: !!m };
}

function build(root) {
  const notes = findNotes(root);
  const noext = new Map();          // lower full-path-no-ext -> path
  const byBase = new Map();         // lower basename-no-ext -> [paths]
  for (const p of notes) {
    noext.set(p.replace(/\.md$/i, "").toLowerCase(), p);
    const base = path.basename(p).replace(/\.md$/i, "").toLowerCase();
    if (!byBase.has(base)) byBase.set(base, []);
    byBase.get(base).push(p);
  }
  const ambiguous = {};
  for (const [b, v] of byBase) if (v.length > 1) ambiguous[b] = v;

  const records = {}, rawLinks = {};
  for (const p of notes) {
    let text = "";
    try { text = fs.readFileSync(path.join(root, p.split("/").join(path.sep)), "utf8"); } catch {}
    const fm = parseFrontmatter(text);
    rawLinks[p] = [...linkText(text).matchAll(LINK_RE)]
      .map(m => m[1].trim().replace(/\\+$/, ""));
    let mtime = 0;
    try { mtime = fs.statSync(path.join(root, p.split("/").join(path.sep))).mtimeMs / 1000; } catch {}
    records[p] = {
      path: p,
      title: fm.title || path.basename(p).replace(/\.md$/i, ""),
      type: fm.type,
      tags: fm.tags,
      mtime,
      tokens: Math.floor(text.length / 4),
      has_frontmatter: fm.hasFrontmatter,
      outlinks: [],
    };
  }

  const resolve = (tgt, source) => {
    const key = tgt.toLowerCase();
    if (noext.has(key)) return noext.get(key);
    // A subpath written relative to the linking note, e.g. [[_plans/_summary]] inside
    // 02-projects/<proj>/_index.md. More specific than the basename fallback, so it is
    // tried first -- and it is the only thing that resolves a shared name like _summary.
    if (tgt.includes("/")) {
      const srcDir0 = source.includes("/") ? source.slice(0, source.lastIndexOf("/")) : "";
      if (srcDir0) {
        const relKey = (srcDir0 + "/" + tgt).toLowerCase();
        if (noext.has(relKey)) return noext.get(relKey);
      }
    }
    const base = tgt.split("/").pop().toLowerCase();
    if (ambiguous[base]) {
      // Obsidian shortest-path: prefer a same-directory candidate; else unresolved.
      const srcDir = source.includes("/") ? source.slice(0, source.lastIndexOf("/")) : "";
      const same = ambiguous[base].filter(c => {
        const d = c.includes("/") ? c.slice(0, c.lastIndexOf("/")) : "";
        return d === srcDir;
      });
      return same.length === 1 ? same[0] : null;
    }
    if (byBase.has(base)) return byBase.get(base)[0];
    return null;
  };

  const indeg = {}; for (const p of notes) indeg[p] = 0;
  const unresolved = [];
  for (const p of notes) {
    const seen = new Set();
    for (const tgt of rawLinks[p]) {
      const r = resolve(tgt, p);
      if (r && r !== p) {
        if (!seen.has(r)) { records[p].outlinks.push(r); indeg[r]++; seen.add(r); }
      } else if (r === null) {
        unresolved.push({ source: p, target: tgt });
      }
    }
  }
  for (const p of notes) records[p].inlinks = indeg[p];

  const orphans = notes.filter(p =>
    indeg[p] === 0 &&
    !ORPHAN_EXEMPT_BASE.has(path.basename(p)) &&
    path.basename(p) !== "_index.md" &&
    !NAV_EXEMPT.some(pre => p.startsWith(pre)));
  const isolated = notes.filter(p => indeg[p] === 0 && records[p].outlinks.length === 0);
  const noFm = notes.filter(p => !records[p].has_frontmatter);

  return {
    generated_at: new Date().toISOString(),
    note_count: notes.length,
    total_tokens: notes.reduce((s, p) => s + records[p].tokens, 0),
    edge_count: notes.reduce((s, p) => s + records[p].outlinks.length, 0),
    stats: {
      orphans: orphans.sort(),
      isolated: isolated.sort(),
      no_frontmatter: noFm.sort(),
      unresolved,
      ambiguous_basenames: Object.fromEntries(Object.entries(ambiguous).sort()),
    },
    notes: records,
  };
}

function newestMtime(root) {
  let n = 0;
  for (const p of findNotes(root)) {
    try { n = Math.max(n, fs.statSync(path.join(root, p.split("/").join(path.sep))).mtimeMs); } catch {}
  }
  return n;
}
function isStale(root) {
  const idx = path.join(root, INDEX);
  if (!fs.existsSync(idx)) return true;
  return fs.statSync(idx).mtimeMs < newestMtime(root);
}
function writeIndex(root) {
  const data = build(root);
  fs.writeFileSync(path.join(root, INDEX), JSON.stringify(data, null, 1));
  return data;
}
function loadFresh(root) {
  if (isStale(root)) writeIndex(root);
  return JSON.parse(fs.readFileSync(path.join(root, INDEX), "utf8"));
}

function main() {
  const args = process.argv.slice(2);
  const cmd = args[0] || "build";
  // last arg that exists as a dir = root; else cwd
  let root = process.cwd();
  const maybe = args[args.length - 1];
  if (maybe && maybe !== cmd) {
    try { if (fs.statSync(maybe).isDirectory()) root = path.resolve(maybe); } catch {}
  }

  if (cmd === "build") {
    const d = writeIndex(root);
    const s = d.stats;
    console.log(`Wrote ${path.join(root, INDEX)}`);
    console.log(`  notes=${d.note_count} edges=${d.edge_count} tokens=${d.total_tokens.toLocaleString()}`);
    console.log(`  orphans=${s.orphans.length} isolated=${s.isolated.length} unresolved=${s.unresolved.length} no_frontmatter=${s.no_frontmatter.length} ambiguous_basenames=${Object.keys(s.ambiguous_basenames).length}`);
    return;
  }
  if (cmd === "check") { process.exit(isStale(root) ? 1 : 0); }

  const d = loadFresh(root);
  const s = d.stats, notes = d.notes;
  switch (cmd) {
    case "orphans": s.orphans.forEach(p => console.log(p)); break;
    case "isolated": s.isolated.forEach(p => console.log(p)); break;
    case "no-frontmatter": s.no_frontmatter.forEach(p => console.log(p)); break;
    case "ambiguous":
      for (const [b, v] of Object.entries(s.ambiguous_basenames)) console.log(`${b}: ${v.join(", ")}`);
      break;
    case "unresolved":
      s.unresolved.forEach(u => console.log(`${u.source} -> [[${u.target}]]`)); break;
    case "tags": {
      const c = {};
      for (const p in notes) for (const t of notes[p].tags) c[t] = (c[t] || 0) + 1;
      Object.entries(c).sort((a, b) => b[1] - a[1]).forEach(([t, n]) => console.log(`${String(n).padStart(4)}  ${t}`));
      break;
    }
    case "hubs": {
      const n = parseInt(args[1]) || 10;
      Object.values(notes).sort((a, b) => b.inlinks - a.inlinks).slice(0, n)
        .forEach(r => console.log(`${String(r.inlinks).padStart(4)}  ${r.path}`));
      break;
    }
    case "backlinks": {
      const tgt = args[1];
      if (!tgt) { console.error("usage: backlinks <path>"); process.exit(2); }
      Object.values(notes).filter(r => r.outlinks.includes(tgt)).forEach(r => console.log(r.path));
      break;
    }
    case "stale-logs": {
      const days = parseInt(args[1]) || 30;
      const cut = Date.now() / 1000 - days * 86400;
      Object.values(notes).filter(r => r.path.startsWith("07-session-logs/") && r.mtime < cut)
        .map(r => r.path).sort().forEach(p => console.log(p));
      break;
    }
    case "stranded": {
      const roots = Object.keys(notes).filter(p =>
        p.startsWith("_state/") || p.startsWith("_context/") || path.basename(p) === "_index.md");
      const seen = new Set(roots), q = [...roots];
      while (q.length) {
        const cur = q.shift();
        for (const t of (notes[cur]?.outlinks || [])) if (!seen.has(t)) { seen.add(t); q.push(t); }
      }
      const stranded = Object.keys(notes).filter(p =>
        WATCH.some(w => p.startsWith(w)) && !seen.has(p) && path.basename(p) !== "CLAUDE.md").sort();
      console.log(`reachable: ${seen.size}/${Object.keys(notes).length}`);
      console.log(`STRANDED work-notes: ${stranded.length}`);
      stranded.forEach(p => {
        const parent = p.startsWith("02-projects/")
          ? p.split("/").slice(0, 2).join("/") + "/_index.md" : "(area index)";
        console.log(`  ${p}   -> link from ${parent}`);
      });
      break;
    }
    case "summary":
      console.log(`notes=${d.note_count} edges=${d.edge_count} tokens=${d.total_tokens.toLocaleString()} | orphans=${s.orphans.length} isolated=${s.isolated.length} unresolved=${s.unresolved.length} no_frontmatter=${s.no_frontmatter.length}`);
      break;
    case "search": {
      // BM25-lite ranked full-text search. Solves the "long tail unreachable by
      // the index chain" gap: recall across all ~900 notes without loading them
      // into agent context. Usage: search <terms...> [-n=15] [--tag=x] [--type=y]
      let topN = 10, ftag = null, ftype = null;
      const terms = [];
      for (const a of args.slice(1)) {
        if (a === maybe && a !== args[1]) continue;              // trailing root dir
        const nm = a.match(/^-n=?(\d+)$/); if (nm) { topN = +nm[1]; continue; }
        const tm = a.match(/^--tag=(.+)$/); if (tm) { ftag = tm[1].toLowerCase(); continue; }
        const ym = a.match(/^--type=(.+)$/); if (ym) { ftype = ym[1].toLowerCase(); continue; }
        terms.push(...a.toLowerCase().split(/[^a-z0-9]+/).filter(w => w.length > 1));
      }
      if (!terms.length) { console.error("usage: search <terms...> [-n=15] [--tag=x] [--type=y]"); process.exit(2); }
      const tok = t => t.toLowerCase().split(/[^a-z0-9]+/).filter(Boolean);
      // document frequency for IDF
      const df = Object.fromEntries(terms.map(t => [t, 0]));
      const docs = [];
      for (const p in notes) {
        const r = notes[p];
        if (ftag && !r.tags.some(t => t.toLowerCase() === ftag)) continue;
        if (ftype && (r.type || "").toLowerCase() !== ftype) continue;
        let text = "";
        try { text = fs.readFileSync(path.join(root, p.split("/").join(path.sep)), "utf8"); } catch {}
        const lower = text.toLowerCase();
        const present = terms.filter(t => lower.includes(t));
        if (!present.length) continue;
        for (const t of new Set(present)) df[t]++;
        docs.push({ p, r, text, lower });
      }
      const N = Math.max(Object.keys(notes).length, 1);
      const idf = t => Math.log(1 + (N - df[t] + 0.5) / (df[t] + 0.5));
      const avgLen = 2000;
      const scored = docs.map(({ p, r, text, lower }) => {
        const titleToks = tok(r.title), tagToks = r.tags.flatMap(tok);
        const headings = [...text.matchAll(/^#{1,6}\s+(.+)$/gm)].flatMap(m => tok(m[1]));
        let score = 0;
        for (const t of new Set(terms)) {
          const tf = (lower.match(new RegExp(t.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"), "g")) || []).length;
          if (!tf) continue;
          const norm = tf / (tf + 1.2 * (0.25 + 0.75 * (text.length / 4) / avgLen));
          let boost = 1;
          if (titleToks.includes(t) || p.toLowerCase().includes(t)) boost += 5;
          if (tagToks.includes(t)) boost += 3;
          if (headings.includes(t)) boost += 2;
          score += idf(t) * norm * boost;
        }
        // freshness nudge: notes touched in the last 60 days rank slightly higher
        const ageDays = (Date.now() / 1000 - r.mtime) / 86400;
        score *= ageDays < 60 ? 1.15 : 1;
        // matched-term coverage matters more than raw tf
        score *= new Set(terms.filter(t => lower.includes(t))).size / new Set(terms).size;
        // best snippet: first line containing the most query terms
        let best = "", bestHits = 0;
        for (const line of text.split("\n")) {
          const ll = line.toLowerCase();
          const hits = terms.filter(t => ll.includes(t)).length;
          if (hits > bestHits && line.trim().length > 3) { bestHits = hits; best = line.trim(); }
        }
        return { p, score, snippet: best.slice(0, 160) };
      }).sort((a, b) => b.score - a.score).slice(0, topN);
      if (!scored.length) { console.log("(no matches)"); break; }
      scored.forEach(({ p, score, snippet }) =>
        console.log(`${score.toFixed(2).padStart(7)}  ${p}\n         ${snippet}`));
      break;
    }
    default:
      console.error(`unknown command: ${cmd}`); process.exit(2);
  }
}

main();
