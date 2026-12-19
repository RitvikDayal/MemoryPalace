# Status line

A three-line status line under the Claude Code prompt: the model, how full the context window is, whether extended thinking is on, and how much of your plan's 5-hour, weekly and extra usage is left, with reset times.

![Status line](screenshot.png)

The screenshot is the real script rendered on sample numbers, so the values are illustrative.

| Line | Shows | Source |
|---|---|---|
| 1 | Model, tokens used / window size, % used and remaining, thinking on or off | The JSON Claude Code pipes to the script on stdin |
| 2 | Bars for the 5-hour window, the weekly window and paid extra usage (dollars used / monthly limit) | Your plan's usage, fetched once a minute and cached |
| 3 | When each of those resets, in local time | Same fetch |

Bars turn orange at 50%, yellow at 70% and red at 90%.

## How it works

Claude Code runs the command in `statusLine` after each update and prints whatever it writes. The script:

1. Reads the session JSON from stdin with `jq`: model name, context window size and current token usage.
2. Reads `alwaysThinkingEnabled` from `~/.claude/settings.json` for the thinking flag.
3. For lines 2 and 3, reads your Claude login token (environment variable `CLAUDE_CODE_OAUTH_TOKEN`, then the macOS Keychain, then `~/.claude/.credentials.json` on Linux, then GNOME Keyring), calls `https://api.anthropic.com/api/oauth/usage`, and caches the answer in `/tmp/claude/statusline-usage-cache.json` for 60 seconds.
4. Remembers the last extra-usage reading in `~/.claude/statusline-extra-last.json`, so the column still shows after extra usage is switched off or runs out (then it shows a full red bar).

Know before you install:

- **The usage endpoint is undocumented.** It is what the Claude apps use, not a public API, so it can change or disappear without notice. If it does, lines 2 and 3 simply stop appearing; line 1 keeps working.
- **The script reads your login token** to make that one call to Anthropic's own API. It sends it nowhere else. Read the script before installing it, as with any script that touches credentials.
- **Works on macOS and Linux.** Dates use BSD `date` and fall back to GNU `date`. Every `~/.claude` path follows `CLAUDE_CONFIG_DIR` when it's set.
- **The thinking flag** reads the older `alwaysThinkingEnabled` setting. If you control thinking through effort levels instead, it shows `Off`.

## Install

The MemoryPalace installer sets this up with `--with statusline`. By hand: it needs `bash`, `jq` and `curl` (`brew install jq` on macOS).

```bash
cp statusline-command.sh ~/.claude/statusline-command.sh
```

Then add this to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/statusline-command.sh"
  }
}
```

Test it without starting Claude Code:

```bash
echo '{"model":{"display_name":"Opus"},"context_window":{"context_window_size":200000,"current_usage":{"input_tokens":1000,"cache_creation_input_tokens":0,"cache_read_input_tokens":50000}}}' | bash ~/.claude/statusline-command.sh
```

## Changing it

- Colours are the variables at the top (24-bit RGB escape codes).
- Bar width: `bar_width=10`. Column widths: `col1w`, `col2w`.
- Refresh rate for the usage call: `cache_max_age=60` (seconds). Lower means more calls.
- To drop the usage lines entirely, delete everything from the `get_oauth_token` function down to the final `printf` block, and keep only `printf "%b" "$line1"`.

You can also ask Claude Code to build or change one: `/statusline` writes a status line command for you from a description.
