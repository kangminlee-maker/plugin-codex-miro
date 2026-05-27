---
name: miro-workflow-visualization
description: Use when a Miro board must show a readable process, data flow, governance loop, roadmap dependency, or workflow without visual overlap.
---

<!-- markdownlint-disable -->

# Miro Workflow Visualization

Use this skill when workflow visibility matters. The goal is not merely to
avoid overlap; the reader must be able to follow what happens next.

## Core Rule

Workflow must remain visible. Avoiding connectors is not a reason to hide the
flow. Instead, choose the smallest visual form that keeps direction readable.

## Recommended Patterns

| Pattern | Use when | How |
| --- | --- | --- |
| Arrow row | 4-8 sequential steps | Large cards separated by `right_arrow` shapes |
| Compact flowchart | 3-5 nodes where connector semantics matter | `diagram_create` in a dedicated frame |
| Lane workflow | Responsibility changes by actor/system | Wide lane shapes with cards inside each lane |
| Decision table | Flow depends on status/owner/date | `table_create` with typed columns |
| Doc | Explanation is long or policy-like | `doc_create` with Markdown |

## Anti-Patterns

- One giant connector network across many frames.
- Large `diagram_create` diagrams with many nodes inside a tight frame.
- Removing arrows entirely so the workflow becomes only a cluster of cards.
- Mixing table, diagram, and dense cards in one small frame.
- Cross-frame connectors that force readers to zoom and pan constantly.

## Workflow

1. Identify the workflow question in plain language.
2. Limit one visual to one workflow family: data flow, governance flow,
   accounting formula, approval loop, or roadmap dependency.
3. If the flow has more than 5 nodes, start with an arrow row.
4. If connector meaning is essential, split into multiple compact flowcharts.
5. Put every compact flowchart in a dedicated frame with a clear title.
6. Verify readability by listing item counts and checking the target frame.

## Defaults

- Use left-to-right direction for business/process flows.
- Use top-to-bottom only for state machines or decision trees.
- Keep node labels short. Move details into card bodies, docs, or tables.
- Add sequence numbers when the process order is important.
