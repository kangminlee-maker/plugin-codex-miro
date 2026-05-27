# Miro Codex Plugin

<!-- markdownlint-disable MD013 -->

Codex plugin bundle for Miro MCP, packaged as a tiny Codex marketplace repo.

This repository lets Codex users install the Miro plugin with:

```bash
codex plugin marketplace add kangminlee-maker/plugin-codex-miro
codex plugin add miro@miro-codex
```

## What It Provides

- Miro MCP connection to `https://mcp.miro.com/`
- Codex plugin manifest at `plugins/miro/.codex-plugin/plugin.json`
- Miro-specific skills for browse, diagram, doc, table, code spec, and code review
- Codex-focused skills for layout, workflow visualization, architecture boards, and board verification

## Included Skills

Base skills adapted from [`miroapp/miro-ai`](https://github.com/miroapp/miro-ai):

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

## Install

Add this repository as a Codex marketplace:

```bash
codex plugin marketplace add kangminlee-maker/plugin-codex-miro
```

Install the plugin:

```bash
codex plugin add miro@miro-codex
```

Open a new Codex thread after installation so the new skills and MCP tools are loaded.

## Avoid Duplicate MCP Connections

Use only one Miro MCP connection per Codex client. If you install this plugin, do not also keep a separate manual Miro MCP config for the same client. Duplicate connections can cause repeated OAuth prompts or duplicate tool surfaces.

## Repository Layout

```text
.agents/plugins/marketplace.json
plugins/miro/
  .codex-plugin/plugin.json
  .mcp.json
  README.md
  skills/
```

## Verify Locally

```bash
jq empty .agents/plugins/marketplace.json plugins/miro/.codex-plugin/plugin.json plugins/miro/.mcp.json
npx --yes markdownlint-cli2 README.md "plugins/miro/**/*.md"
python3 ~/.codex/skills/.system/plugin-creator/scripts/validate_plugin.py plugins/miro
```

## Update From Upstream

This repo tracks the upstream Miro AI repository in
[`upstream/miro-ai.lock.json`](upstream/miro-ai.lock.json).

Run:

```bash
scripts/update_from_miro_ai.sh
```

The script checks the latest `miroapp/miro-ai` main commit. If the hash changed,
it updates upstream-owned Codex plugin files and base skills while preserving
this repository's marketplace wrapper and Codex-specific custom skills.

Use `--force` to refresh from the currently locked commit:

```bash
scripts/update_from_miro_ai.sh --force
```

## Attribution

This plugin is based on the Miro-authored [`miroapp/miro-ai`](https://github.com/miroapp/miro-ai) project. The upstream project is licensed under MIT.
