---
name: standup
description: Generate a standup update from recent vault notes and, if connected, issue-tracker tickets. Use when the user says "standup", "what did I do yesterday", "standup update", or "generate standup".
disable-model-invocation: true
---

# Standup Generator

Generate a standup update by combining vault context and, if connected, issue-tracker data.

## Steps

1. **Read yesterday's daily note** from `01-daily/`. If yesterday was a weekend, check the last working day.

2. **Read recent session logs** from `07-session-logs/` for the last 1-2 working days.

3. **Pull tracker tickets**: If an issue-tracker connector (Jira, Linear, GitHub Issues) is connected, use it; otherwise skip this step:
   - Recently updated tickets: `assignee = currentUser() AND updated >= -2d ORDER BY updated DESC`
   - In-progress tickets: `assignee = currentUser() AND status = "In Progress"`

4. **Generate a standup** in this format:

```
**Yesterday:**
- (what was done, pulled from daily notes + session logs)

**Today:**
- (what's planned, pulled from open items in session logs + in-progress tickets)

**Blockers:**
- (any blockers mentioned in notes or the tracker)
```

5. **Output** a Slack-ready version formatted with Slack mrkdwn (bold with `*text*`). Print it only; do not save it to the daily note (`01-daily/CLAUDE.md`: standup content is recomputed on demand, never stored).

6. **Ask** if the user wants to send it to a specific channel. Never post without an explicit "yes send".
