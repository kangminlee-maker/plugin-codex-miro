---
name: miro-board-verify
description: Use after creating or updating Miro content to verify board structure, item counts, tables, diagrams, frame scope, and local blueprint alignment.
---

<!-- markdownlint-disable -->

# Miro Board Verify

Use this skill after any meaningful Miro board mutation. Verification should
prove that the board changed as intended and that local documentation still
matches the visual workspace.

## Verification Workflow

1. Run `board_list_items` on the board URL. Capture total count and counts by
   item type.
2. For important frames, run scoped `board_list_items` or `layout_read` with
   the frame URL.
3. For tables, use `table_list_rows` to verify row counts and key cells.
4. For docs, use `doc_get` to verify the markdown content after creation or
   update.
5. For diagrams, verify the diagram count and keep the source DSL or summary in
   local docs.
6. Update local JSON/Markdown blueprint files with the rendered board URL,
   frame URLs, counts, and known limitations.
7. Run local validators for changed files, such as `jq empty` for JSON and
   markdown lint for Markdown.

## What To Report

- Board URL.
- Frames added or updated.
- Tables/docs/diagrams added or updated.
- Item counts by type.
- Verification commands run and results.
- Any remaining visual risk that tool output cannot prove, such as table
  geometry returned as `null`.

## Known Miro MCP Limits

- Table geometry can be unavailable or imprecise through item listings.
- Diagram internals may not surface as board-level connector items.
- `diagram_create` can add helper items such as `ai_generation_result`.
- Board-level item counts prove existence, not human readability. Use layout
  rules and scoped inspection to reduce visual risk.

## Failure Handling

- If item counts are lower than expected, inspect the target frame before
  retrying creation.
- If an update uses exact DSL find-and-replace and fails, run `layout_read`
  again and patch against the current DSL.
- If table or diagram geometry is uncertain, isolate the object in a dedicated
  frame rather than trying to precisely place dense content around it.
