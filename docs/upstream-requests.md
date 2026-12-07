# Upstream requests (drafts)

Two small changes would remove herdr-clip's workarounds. Neither has been filed yet.

---

## 1. Claude Code: link `[Image #N]` chips when running inside herdr

**Repo:** anthropics/claude-code · **Type:** feature request

**Summary.** When hyperlinks are supported, Claude Code renders the `[Image #N]` chip in the prompt as an OSC 8 `file://` link to `<temp>/claude/<project>/<session>/images/<N>.png`. Inside [herdr](https://herdr.dev), a terminal multiplexer, the check fails, so the chip is plain text.

**Why.** Hyperlink detection looks at `TERM_PROGRAM`, using a list that already includes ghostty, kitty, iTerm and WezTerm. herdr is a full terminal emulator that renders OSC 8 links, but it doesn't set `TERM_PROGRAM`. Panes do get `HERDR_ENV=1`.

**Ask.** Treat `HERDR_ENV=1` as hyperlink-capable, or document `FORCE_HYPERLINK=1` as the supported switch for chip links.

**Workaround today.** `{"env": {"FORCE_HYPERLINK": "1"}}` in `~/.claude/settings.json`.

**Environment.** Claude Code 2.1.332, herdr 0.8.0, Windows 11 / Windows Terminal; same logic on macOS / Ghostty.

---

## 2. herdr: include the agent session id in plugin context

**Repo:** herdrdev/herdr · **Type:** feature request

**Summary.** `HERDR_PLUGIN_CONTEXT_JSON` gives plugins `focused_pane_agent` (for example `"claude"`) but not the agent's session id. `herdr agent get` doesn't show it either, even though `pane report-agent-session` exists.

**Why.** Claude Code stores each pasted image as `<temp>/claude/<project>/<session-id>/images/<N>.png` as soon as it's pasted. With the session id, a plugin could preview `[Image #N]` straight from that file. Without it, herdr-clip has to keep its own copy of every paste and read chip numbers off the screen.

**Ask.** Add `focused_pane_agent_session_id` (or similar) to the plugin context and to `herdr agent get`, whenever an integration has reported one.
