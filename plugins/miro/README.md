<!-- markdownlint-disable -->

# Miro Codex Plugin

Local Codex plugin bundle for Miro MCP. This directory is intentionally
self-contained and does not require a marketplace file.

## Overview

The plugin gives Codex guided access to Miro boards through:

- `.codex-plugin/plugin.json` for Codex plugin metadata
- `.mcp.json` for the remote Miro MCP server
- `skills/*/SKILL.md` for Miro-specific workflows and guardrails

The MCP endpoint is `https://mcp.miro.com/` with the `X-AI-Source:
codex-plugin` header.

## Skills

Base skills from `miroapp/miro-ai`:

- `$miro:miro-browse`
- `$miro:miro-code-review`
- `$miro:miro-code-spec`
- `$miro:miro-diagram`
- `$miro:miro-doc`
- `$miro:miro-table`

Codex-focused additions:

- `$miro:miro-layout`
- `$miro:miro-workflow-visualization`
- `$miro:miro-architecture-board`
- `$miro:miro-board-verify`

## Local Global Use

Codex CLI currently installs plugins from configured marketplace snapshots.
The plugin itself does not contain or depend on marketplace metadata, but a
minimal local marketplace wrapper is needed for global installation.

For a public GitHub marketplace package, use:

```bash
codex plugin marketplace add kangminlee-maker/plugin-codex-miro
codex plugin add miro@miro-codex
```

Recommended global layout:

```text
~/plugins/miro/                       # this plugin bundle
~/.agents/plugins/marketplace.json    # tiny local install wrapper
```

The marketplace entry should point to `./plugins/miro` from the personal
marketplace root. Then install with:

```bash
codex plugin add miro@personal
```

Do not also configure a separate manual Miro MCP server for the same Codex
client, because duplicate Miro MCP connections can cause repeated OAuth prompts
and duplicated tools.

## Verification

From the repository root:

```bash
jq empty codex-plugins/miro/.codex-plugin/plugin.json codex-plugins/miro/.mcp.json
npx --yes markdownlint-cli2 "codex-plugins/miro/**/*.md"
python3 ~/.codex/skills/.system/plugin-creator/scripts/validate_plugin.py codex-plugins/miro
```
