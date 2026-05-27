# Miro Codex Plugin

<!-- markdownlint-disable MD013 -->

Codex plugin bundle for Miro MCP, packaged as a tiny Codex marketplace repo.

This repository lets Codex users install the Miro plugin with:

```bash
codex plugin marketplace add kangminlee-maker/codex-miro-plugin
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
codex plugin marketplace add kangminlee-maker/codex-miro-plugin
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

## Attribution

This plugin is based on the Miro-authored [`miroapp/miro-ai`](https://github.com/miroapp/miro-ai) project. The upstream project is licensed under MIT.
