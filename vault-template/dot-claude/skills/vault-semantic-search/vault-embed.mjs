#!/usr/bin/env node
// Semantic (embedding) search for the Obsidian second brain, via a local Ollama.
//
// Zero npm deps (Node 18+: built-in fetch). Companion to vault-index.mjs — that
// one is lexical/graph; this one is semantic recall ("surface what I didn't know
// to grep for").
//
// Usage (from the vault root, or pass root as the last arg):
//   node vault-embed.mjs status            # endpoint + model + staleness check
//   node vault-embed.mjs build             # (re)embed changed notes -> .vault-embeddings.json
//   node vault-embed.mjs search <terms...> # semantic top-N   [-n=10] [--full]
//
// Config (env):
//   OLLAMA_URL   default http://localhost:11434
//   EMBED_MODEL  default nomic-embed-text
//
// Storage: .vault-embeddings.json — {model, dim, notes: {path: {mtime, chunks:
// [{h, t, v}]}}} with v = base64 Float32Array. ~5–8 MB for ~700 notes. Gitignored.
// Incremental: only notes whose mtime changed are re-embedded.

import fs from "node:fs";
import path from "node:path";

const STORE = ".vault-embeddings.json";
const SKIP = [".git", "node_modules", ".obsidian", ".claude", ".trash",
  ".playwright-mcp", ".opencode", ".pytest_cache", "_archive", "_templates"];
const DEFAULT_URLS = [
  process.env.OLLAMA_URL,
  "http://localhost:11434",
].filter(Boolean);
const MODEL = process.env.EMBED_MODEL || "nomic-embed-text";
const CHUNK_MAX = 1400;   // chars (~350 tokens)
const BATCH = 16;

const rel = (root, p) => path.relative(root, p).split(path.sep).join("/");

function findNotes(root) {
  const out = [];
  (function walk(dir) {
    let entries;
    try { entries = fs.readdirSync(dir, { withFileTypes: true }); } catch { return; }
    for (const e of entries) {
      const full = path.join(dir, e.name);
      if (e.isDirectory()) { if (!SKIP.includes(e.name)) walk(full); }
      else if (e.name.endsWith(".md")) out.push(rel(root, full));
    }
  })(root);
  return out.sort();
}

function chunkNote(relPath, text) {
  // strip frontmatter but keep the title for context
  let title = path.basename(relPath, ".md");
  const fm = /^---\n([\s\S]*?)\n---\n?/.exec(text);
  if (fm) {
    const t = fm[1].match(/^title:\s*"?(.+?)"?\s*$/m);
    if (t) title = t[1];
    text = text.slice(fm[0].length);
  }
  // split into heading-scoped sections
  const lines = text.split("\n");
  const sections = [];
  let heading = "", buf = [];
  const flush = () => { if (buf.join("").trim()) sections.push({ heading, body: buf.join("\n").trim() }); buf = []; };
  for (const line of lines) {
    const m = /^#{1,4}\s+(.*)$/.exec(line);
    if (m) { flush(); heading = m[1].trim(); } else buf.push(line);
  }
  flush();
  // pack sections into chunks <= CHUNK_MAX, splitting oversized sections on paragraphs
  const chunks = [];
  const push = (h, body) => {
    const ctx = `${title}${h ? " § " + h : ""}\n`;
    chunks.push({ h, t: (ctx + body).slice(0, CHUNK_MAX + 200) });
  };
  for (const { heading: h, body } of sections) {
    if (body.length <= CHUNK_MAX) { push(h, body); continue; }
    let cur = "";
    for (const para of body.split(/\n\n+/)) {
      if (cur && cur.length + para.length > CHUNK_MAX) { push(h, cur); cur = ""; }
      cur = cur ? cur + "\n\n" + para : para;
      while (cur.length > CHUNK_MAX * 1.5) { push(h, cur.slice(0, CHUNK_MAX)); cur = cur.slice(CHUNK_MAX); }
    }
    if (cur.trim()) push(h, cur);
  }
  if (!chunks.length && text.trim()) push("", text.trim().slice(0, CHUNK_MAX));
  return chunks;
}

async function pickEndpoint() {
  for (const url of DEFAULT_URLS) {
    try {
      const r = await fetch(`${url}/api/version`, { signal: AbortSignal.timeout(3000) });
      if (r.ok) return url;
    } catch {}
  }
  return null;
}

async function embedBatch(url, texts) {
  // modern endpoint first
  try {
    const r = await fetch(`${url}/api/embed`, {
      method: "POST", headers: { "content-type": "application/json" },
      body: JSON.stringify({ model: MODEL, input: texts }),
      signal: AbortSignal.timeout(120000),
    });
    if (r.ok) {
      const j = await r.json();
      if (j.embeddings) return j.embeddings;
    }
  } catch {}
  // legacy fallback, one at a time
  const out = [];
  for (const t of texts) {
    const r = await fetch(`${url}/api/embeddings`, {
      method: "POST", headers: { "content-type": "application/json" },
      body: JSON.stringify({ model: MODEL, prompt: t }),
      signal: AbortSignal.timeout(120000),
    });
    if (!r.ok) throw new Error(`embed failed: HTTP ${r.status} ${await r.text()}`);
    out.push((await r.json()).embedding);
  }
  return out;
}

const b64 = v => Buffer.from(new Float32Array(v).buffer).toString("base64");
const unb64 = s => new Float32Array(Buffer.from(s, "base64").buffer, 0, Buffer.from(s, "base64").length / 4);

function cosine(a, b) {
  let dot = 0, na = 0, nb = 0;
  for (let i = 0; i < a.length; i++) { dot += a[i] * b[i]; na += a[i] * a[i]; nb += b[i] * b[i]; }
  return dot / (Math.sqrt(na) * Math.sqrt(nb) || 1);
}

function loadStore(root) {
  try { return JSON.parse(fs.readFileSync(path.join(root, STORE), "utf8")); }
  catch { return { model: MODEL, dim: 0, notes: {} }; }
}

async function build(root) {
  const url = await pickEndpoint();
  if (!url) { console.error(`Ollama unreachable (tried: ${DEFAULT_URLS.join(", ")}). Set OLLAMA_URL or start Ollama.`); process.exit(1); }
  const store = loadStore(root);
  if (store.model !== MODEL) { console.log(`model changed (${store.model} -> ${MODEL}) — full rebuild`); store.notes = {}; store.model = MODEL; }
  const notes = findNotes(root);
  const live = new Set(notes);
  for (const p of Object.keys(store.notes)) if (!live.has(p)) delete store.notes[p];

  const todo = [];
  for (const p of notes) {
    let mtime = 0, text = "";
    try {
      const full = path.join(root, p.split("/").join(path.sep));
      mtime = fs.statSync(full).mtimeMs;
      if (store.notes[p]?.mtime === mtime) continue;
      text = fs.readFileSync(full, "utf8");
    } catch { continue; }
    const chunks = chunkNote(p, text);
    if (chunks.length) todo.push({ p, mtime, chunks });
  }
  console.log(`notes=${notes.length} unchanged=${notes.length - todo.length} to-embed=${todo.length} (endpoint=${url}, model=${MODEL})`);

  let done = 0;
  const flat = todo.flatMap(n => n.chunks.map(c => ({ n, c })));
  for (let i = 0; i < flat.length; i += BATCH) {
    const batch = flat.slice(i, i + BATCH);
    const vecs = await embedBatch(url, batch.map(x => x.c.t));
    vecs.forEach((v, j) => { batch[j].c.v = b64(v); store.dim = v.length; });
    done += batch.length;
    if (done % (BATCH * 5) < BATCH) console.log(`  embedded ${done}/${flat.length} chunks…`);
  }
  for (const { p, mtime, chunks } of todo) {
    store.notes[p] = { mtime, chunks: chunks.map(c => ({ h: c.h, t: c.t.slice(0, 160), v: c.v })) };
  }
  store.generated_at = new Date().toISOString();
  fs.writeFileSync(path.join(root, STORE), JSON.stringify(store));
  const total = Object.values(store.notes).reduce((s, n) => s + n.chunks.length, 0);
  console.log(`wrote ${STORE}: ${Object.keys(store.notes).length} notes, ${total} chunks, dim=${store.dim}`);
}

async function search(root, args) {
  let topN = 10, full = false;
  const terms = [];
  for (const a of args) {
    const nm = a.match(/^-n=?(\d+)$/); if (nm) { topN = +nm[1]; continue; }
    if (a === "--full") { full = true; continue; }
    terms.push(a);
  }
  const q = terms.join(" ");
  if (!q) { console.error("usage: search <query...> [-n=10] [--full]"); process.exit(2); }
  const store = loadStore(root);
  const paths = Object.keys(store.notes);
  if (!paths.length) { console.error(`no ${STORE} — run: node vault-embed.mjs build`); process.exit(1); }
  const url = await pickEndpoint();
  if (!url) { console.error("Ollama unreachable — fall back to lexical: node .claude/skills/vault-query/vault-index.mjs search …"); process.exit(1); }
  const [qv] = await embedBatch(url, [q]);

  const scored = [];
  for (const p of paths) {
    let best = null, bestScore = -1, second = 0;
    for (const c of store.notes[p].chunks) {
      if (!c.v) continue;
      const s = cosine(qv, unb64(c.v));
      if (s > bestScore) { second = Math.max(second, bestScore); bestScore = s; best = c; }
      else if (s > second) second = s;
    }
    if (best) scored.push({ p, score: bestScore + 0.1 * Math.max(second, 0), h: best.h, t: best.t });
  }
  scored.sort((a, b) => b.score - a.score);
  for (const { p, score, h, t } of scored.slice(0, topN)) {
    console.log(`${score.toFixed(3).padStart(7)}  ${p}${h ? `  § ${h}` : ""}`);
    if (full) console.log(`         ${t.replace(/\n/g, " ").slice(0, 150)}`);
  }
}

async function status(root) {
  const url = await pickEndpoint();
  console.log(`endpoint: ${url || "UNREACHABLE (" + DEFAULT_URLS.join(", ") + ")"}`);
  if (url) {
    try {
      const tags = await (await fetch(`${url}/api/tags`, { signal: AbortSignal.timeout(4000) })).json();
      const have = (tags.models || []).some(m => (m.name || "").startsWith(MODEL));
      console.log(`model ${MODEL}: ${have ? "available" : `NOT PULLED — run: ollama pull ${MODEL}`}`);
    } catch { console.log("model check failed"); }
  }
  const store = loadStore(root);
  const n = Object.keys(store.notes).length;
  let stale = 0;
  for (const p of findNotes(root)) {
    try {
      const mt = fs.statSync(path.join(root, p.split("/").join(path.sep))).mtimeMs;
      if (store.notes[p]?.mtime !== mt) stale++;
    } catch {}
  }
  console.log(`store: ${n ? `${n} notes embedded (dim=${store.dim}, ${store.generated_at || "?"})` : "absent"}; stale/new: ${stale}`);
}

async function main() {
  const args = process.argv.slice(2);
  const cmd = args[0] || "status";
  let root = process.cwd();
  const maybe = args[args.length - 1];
  if (maybe && maybe !== cmd) {
    try { if (fs.statSync(maybe).isDirectory()) { root = path.resolve(maybe); args.pop(); } } catch {}
  }
  if (cmd === "build") await build(root);
  else if (cmd === "search") await search(root, args.slice(1));
  else if (cmd === "status") await status(root);
  else { console.error(`unknown command: ${cmd}`); process.exit(2); }
}

main().catch(e => { console.error(e.message || e); process.exit(1); });
