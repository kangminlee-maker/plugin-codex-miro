---
name: miro-code-spec
description: Use when the user wants to extract a Miro board's specs (documents, diagrams, prototypes, tables, frames, images) to local `.miro/specs/` files for AI-assisted planning and implementation — accepts a board URL or single-item URL.
---

<!-- markdownlint-disable -->

# Extract Miro Specs

Extract specification content from a Miro board or item and save to `.miro/specs/` so it can be referenced during planning and implementation without repeated API calls.

The user provides one URL: a board URL (extract all spec items) or an item URL with a `moveToWidget` / `focusWidget` parameter (extract that single item). Miro MCP must be available.

## Workflow

### 1. Identify the URL from the user's request

- If the user provided a Miro URL, use it.
- If not, ask the user for one.

### 2. Determine URL Scope

Decide whether the user gave a **board URL** (extract every spec item on the
board) or a **single-item URL** — i.e. a board URL with a `moveToWidget` or
`focusWidget` query parameter naming one item. Pass the URL through to Miro
MCP as-is — MCP handles the URL.

### 3. Check/Prepare Output Directory

- Check if `.miro/specs/` exists and has content.
- If it has content, ask the user:
  - "The `.miro/specs/` directory already contains files. What should I do?"
  - Options:
    - "Clean and extract fresh" — remove existing content
    - "Add to existing" — keep existing files
    - "Cancel" — abort operation
- Create the directory structure if needed:
  ```
  .miro/specs/
  ├── documents/      # Markdown documents
  ├── diagrams/       # Diagram descriptions
  ├── prototypes/     # Containers (Markdown) and screens (HTML)
  ├── tables/         # Table JSON data
  ├── frames/         # Frame summaries
  ├── other/          # Unknown types (slides, etc.)
  └── images/         # Extracted images
  ```

### 4. Discover Items to Extract

**For Board URLs:**
- Use the Miro MCP board-overview tool with the board URL.
- Each returned item includes its type, URL (with `moveToWidget` parameter), and title.
- Collect all items with their types, URLs, and titles for extraction.

**For Item URLs:**
- Create a single-item URL list.

### 5. Create a Work Plan for Extraction (MANDATORY)

🚨 **THIS STEP IS MANDATORY — DO NOT SKIP**

Create a work-plan item for EVERY item discovered so nothing is missed. In
Codex, use the available planning/progress mechanism when present; otherwise
keep a concise internal checklist and report progress in chat.

**Work-plan item structure:**
- **Subject:** "Extract [type]: [title]" (use title if available from the board-overview tool, otherwise use id)
- **Description:** Include item type, id, URL, and target file path
- **Active form:** "Extracting [type]: [title]" (use title if available, otherwise use id)

**Example with title:**
```
Subject: "Extract document: Product Requirements"
Description: "Extract document item 3458764612345 from board. Save to .miro/specs/documents/3458764612345.md"
activeForm: "Extracting document: Product Requirements"
```

**Example without title:**
```
Subject: "Extract diagram: 3458764612347"
Description: "Extract diagram item 3458764612347 from board. Save to .miro/specs/diagrams/3458764612347.md"
activeForm: "Extracting diagram: 3458764612347"
```

**⚠️ IMPORTANT: Work Item Count by Type**

Create work items according to this exact breakdown:
- Each document → **1 item**
- Each diagram → **1 item**
- Each prototype container → **1 item**
- Each prototype screen → **3 items** (HTML + Images + URLs)
  1. "Get and save HTML: [title]"
  2. "Extract images: [title]"
  3. "Update image URLs: [title]"
- Each frame → **1 item**
- Each table → **1 item**
- Each other item → **1 item**
- Final step → **1 item** "Finalize metadata index"

**Critical:** Prototype screens are NOT 1 work item, they are 3 work items. If you create only 1 item per screen, images will be missed.

**Naming Convention:**
- Use titles from the board-overview tool for readability
- Use item IDs in file paths for uniqueness and filesystem safety

**This work-plan step ensures:**
✓ All items are tracked
✓ Nothing gets skipped
✓ Progress is visible
✓ Extraction workflow is structured

### 6. Initialize Metadata Index

Create `.miro/specs/index.json` with initial structure:
```json
{
  "board_url": "original board URL",
  "extracted_at": "ISO timestamp",
  "items": [],
  "images": [],
  "summary": {
    "total_items": 0,
    "by_type": {},
    "total_images": 0
  }
}
```

This file will be updated progressively as each item is extracted.

### 7. Extract Content from Each Item

**CRITICAL: You MUST write all content received from MCP tools to the file system immediately. Do not skip the file-writing step.**

**Workflow for each item (with work-plan tracking and progressive index updates):**

**For most items (documents, diagrams, containers, frames, tables, other):**
1. Update your work plan to mark the item's entry as `in_progress`
2. Call the appropriate MCP tool to get content
3. **IMMEDIATELY** write the content to disk
4. Read current `index.json`, add this item to the items array, then write the updated `index.json`
5. Update your work plan to mark the item's entry as `completed`

**For prototype screens (MANDATORY isolated extraction workflow):**
- Keep each screen isolated to avoid context bloat.
- If Codex exposes a multi-agent tool in the current session, use it for each screen.
- If no multi-agent tool is available, process one screen at a time, write the raw HTML to disk immediately, and avoid pasting large HTML into the chat response.
- Each screen performs all 3 steps: Get HTML → Extract images → Update URLs.

**Document items:**
- Call the appropriate Miro MCP item-retrieval tool with the item URL
- **MUST write** content to `.miro/specs/documents/<board item ID>.md`
- Extract title from content if available
- Update `index.json` with this item

**Diagram items:**
- Call the appropriate Miro MCP item-retrieval tool with the item URL
- **MUST write** content to `.miro/specs/diagrams/<board item ID>.md`
- Update `index.json` with this item

**Prototype container items:**
- Call the appropriate Miro MCP item-retrieval tool with the item URL
- **MUST write** to `.miro/specs/prototypes/<board item ID>-container.md`
- Update `index.json` with this item

**Prototype screen items (MANDATORY 3-step isolated workflow):**

⚠️ **EACH PROTOTYPE SCREEN REQUIRES 3 SEPARATE WORK ITEMS**

**Why isolate:** the Miro MCP context tool can return large HTML for prototype screens, which bloats context. Keep the raw HTML in files and, when available, in an isolated worker context.

For each prototype screen, execute the following three steps sequentially. If a multi-agent tool is available, pass this as the worker prompt; otherwise run the steps in the main agent while writing files immediately.

**Worker prompt template:**
```
Extract prototype screen and its images from Miro board.

Context:
- Miro board URL targeting the prototype screen: [url]

Execute these 3 tasks in order:

Task 1: Get and save HTML
- Call the appropriate Miro MCP item-retrieval tool with the item URL
- Save the returned raw HTML to .miro/specs/prototypes/<board item ID>-screen.html
- Read index.json, add this item to items array, Write updated index.json

Task 2: Extract images
- Read the saved HTML file
- Parse HTML for ALL image URLs in `src` attributes
- For EACH image URL found:
  1. Extract resource ID from URL path
  2. Call the appropriate Miro MCP image tool to obtain a download URL for the image
  3. Take the download URL from response
  4. Download: `curl -sL -o .miro/specs/images/<image resource ID>.png "[download_url]"`
  5. Read index.json, add image entry to images array, Write updated index.json:
     {"id": "<image resource ID>", "path": "images/<image resource ID>.png", "referenced_by": ["prototypes/<board item ID>-screen.html"]}
- If any download fails: log warning, continue with others

Task 3: Update image URLs in HTML
- Read the HTML file from .miro/specs/prototypes/<board item ID>-screen.html
- Replace ALL original image URLs with relative paths: src="../images/<image resource ID>.png"
- Save the updated HTML
- Verify all image src attributes now point to ../images/

Report back: number of images found, downloaded, and any failures.
```

**Main agent workflow for each screen:**
1. Update your internal checklist to mark "Get and save HTML: [title]" as `in_progress`
2. Use an isolated worker if available, or execute the three steps directly while writing files immediately
3. When extraction completes, mark all 3 work items for this screen as `completed`
4. Move to next screen

**⚠️ CRITICAL REQUIREMENTS FOR PROTOTYPE SCREENS:**
- ✗ DO NOT paste raw screen HTML into the chat response
- ✓ Prefer an isolated worker if multi-agent tools are available
- ✓ CREATE 3 work items per prototype screen (for visibility)
- ✓ Complete all 3 steps: HTML → Images → URLs
- ✓ Use the Miro MCP image tool to obtain a download URL, then curl to download
- ✓ ALL image URLs must be replaced with local paths before moving on

**Frame items:**
- Call the appropriate Miro MCP item-retrieval tool with the item URL
- **MUST write** content to `.miro/specs/frames/<board item ID>.md`
- Update `index.json` with this item

**Table items:**
- Call the appropriate Miro MCP table-retrieval tool for the table item
- **MUST write** JSON content to `.miro/specs/tables/<board item ID>.json`
- Include column definitions and all row data in JSON
- Update `index.json` with this item

**Unknown/Other item types** (e.g., slides, or any new types):
- Call the appropriate Miro MCP item-retrieval tool with the item URL
- **MUST write** content to `.miro/specs/other/<board item ID>.md`
- Preserve original type name in metadata for reference
- Update `index.json` with this item

### 8. Finalize Metadata Index

Read the current `index.json` and calculate the summary section:
- Count `total_items` from items array
- Count `by_type` (group items by type field)
- Count `total_images` from images array

Update `index.json` with the calculated summary:
```json
{
  "summary": {
    "total_items": 8,
    "by_type": {
      "document": 2,
      "diagram": 2,
      "prototype": 2,
      "table": 1,
      "frame": 1
    },
    "total_images": 3
  }
}
```

**MUST write** the updated `index.json`.

### 9. Verify and Display Summary

**Verification Checklist (MUST DO):**
- [ ] Count files actually written to `.miro/specs/` directories
- [ ] Verify file count matches number of items processed
- [ ] If mismatch, identify and save any missing items
- [ ] **Prototype screens: Verify all image URLs have been replaced with local paths**
- [ ] **Check that all work-plan items have been marked as completed**
- [ ] Count images in `.miro/specs/images/` matches `index.json` `total_images`

**Display to user:**
- Total items extracted (by type)
- Total files written to disk
- **Total images downloaded and embedded**
- Output directory path
- Next steps: "Use these specs for planning and implementation"

**If verification fails, DO NOT report success:**
- If any prototype screens still have original image URLs in HTML → Images won't work locally
- If task count doesn't match item count → Some items were skipped
- Re-extract missing items before finishing

## Common Mistakes to Avoid

🚨 **These are the most common reasons extraction fails or is incomplete:**

1. **NOT CREATING WORK-PLAN ITEMS**
   - ✗ Wrong: Extract all items without creating work-plan items
   - ✓ Correct: Create an internal checklist item for every single item before extraction
   - Result: Items get skipped, no visibility into progress

2. **TREATING PROTOTYPE SCREENS AS 1 WORK ITEM**
   - ✗ Wrong: Create 1 work item for a prototype screen
   - ✓ Correct: Create 3 work items (HTML, Images, URLs) and isolate extraction
   - Result: Images are never extracted

3. **PASTING LARGE PROTOTYPE HTML INTO CHAT**
   - ✗ Wrong: Paste raw prototype screen HTML into the chat response or keep it only in context
   - ✓ Correct: Save HTML to disk immediately; use an isolated worker if available
   - Result: Main agent context overflows, extraction fails

4. **NOT PARSING HTML FOR IMAGES**
   - ✗ Wrong: Skip parsing HTML, assume no images exist
   - ✓ Correct: Search for all image `src` attributes in HTML
   - Result: Images aren't discovered or downloaded

5. **NOT UPDATING IMAGE URLS IN HTML**
   - ✗ Wrong: Download images but leave original URLs in HTML
   - ✓ Correct: Replace ALL original URLs with `../images/[id].png`
   - Result: HTML still references remote URLs instead of local files

6. **NOT TRACKING IMAGE METADATA**
   - ✗ Wrong: Download images but don't update `index.json`
   - ✓ Correct: Add image entries to `index.json` images array
   - Result: Loss of tracking which images belong to which screens

7. **NOT VERIFYING COMPLETION**
   - ✗ Wrong: Finish extraction without checking files
   - ✓ Correct: Verify all tasks completed, all images downloaded, all URLs replaced
   - Result: Incomplete extraction discovered too late

## Error Handling

- If Miro MCP is not available → inform user they need to install it
- If URL is invalid → ask user to provide valid Miro URL
- If board/item not found → show error and ask for valid URL
- If the context fetch fails for an item → log warning, continue with other items
- If image download fails → log warning, update HTML with relative path anyway (so you can see it failed)

## Implementation Notes

**File Writing:**
- **CRITICAL:** Every item retrieved from MCP MUST be written to disk
- Pattern: MCP call → get content → write file → confirm saved
- Never skip the file-writing step — content only in memory is lost
- Write all file types: .md, .html, .json, .png

**Directory Operations:**
- Use Bash for directory operations (mkdir, rm if cleaning)
- Create directories before writing files

**Output:**
- Keep console output concise with progress indicators
- Show what's being extracted and saved in real-time

**Prototype Screens:**
- ⚠️ **Isolate prototype screen extraction** to avoid context bloat
- Each screen performs all 3 steps: Get HTML → Extract images → Update URLs
- Use the Miro MCP image tool to get a download URL, then curl to save image to disk
- If image download fails for a specific image, log warning but continue with others

**Priority:**
- Prioritize documents, prototypes, and tables (most valuable for specs)
- Images are NOT optional — if prototype screens exist, image extraction is mandatory

## Background

### What is miro-spec?

The miro-spec plugin extracts specification content from Miro boards and saves it to local files. This enables AI to reference specs during planning and implementation without requiring repeated API calls.

Use it when you need to:
- Extract product requirements from Miro boards
- Save design specifications for implementation
- Download prototypes and diagrams for reference
- Create local copies of documentation from Miro
- Work with specs offline or in version control

### Content Types

| Type | Saves As | Contains |
|------|----------|----------|
| **Documents** | `.md` | Markdown content with formatting; preserved headings and structure |
| **Diagrams** | `.md` | AI-generated description; flow analysis and component relationships |
| **Prototype containers** | `.md` (suffix `-container`) | Markdown with navigation map |
| **Prototype screens** | `.html` (suffix `-screen`) | HTML markup with UI layout |
| **Tables** | `.json` | Structured data with column definitions and all row data |
| **Frames** | `.md` | AI-generated summary of frame contents |
| **Images** | `.png` | Automatically extracted from prototypes; named by Miro item ID |

### Board URLs vs Item URLs

**Board URLs** — extract complete specifications. Best for comprehensive spec extraction across all related documents and diagrams. Lists all items on the board, filters for spec-related types, extracts each individually.

**Item URLs** — extract a single document, diagram, or prototype screen. Best for targeted extraction or updating one item. Faster for single items; uses `moveToWidget` parameter.

### How Images Are Extracted

1. Plugin scans prototype screen HTML content
2. Finds Miro image URLs in `src` attributes
3. Looks up each image via Miro MCP using the URL
4. Downloads each image via Miro MCP
5. Replaces original URLs with relative paths

Original HTML:
```html
<img src="https://miro.com/api/v2/boards/uXjVK123abc=/images/3458764612345"/>
```

After extraction:
```html
<img src="../images/3458764612345.png"/>
```

Benefits: images work offline, no API calls needed to view documents, faster local loading, and the extracted folder can be committed to version control.

### Using Specs for Implementation Planning

Once specs are extracted, the user can ask their AI assistant to plan or implement against them. Example prompts:

- "Review the product requirements in `.miro/specs/documents/` and create a technical implementation plan"
- "Reference the architecture diagram in `.miro/specs/diagrams/3458764612345.md` and implement the database schema"
- "Compare the authentication flow I implemented against the spec in `.miro/specs/prototypes/3458764612346-screen.html`"

The AI assistant reads the relevant files automatically during planning. Always check `.miro/specs/index.json` first to see what was extracted.

### Best Practices

**Extraction strategy:**
- Use board URLs for initial comprehensive extraction
- Use item URLs for updating specific documents
- Extract before starting implementation
- Re-extract when specs change

**Directory management:**
- Keep `.miro/specs/` in `.gitignore` if specs are temporary
- Commit to version control if specs should be shared
- Clean extraction when board structure changes significantly
- Add to existing when updating individual items

**Working with specs:**
- Always check `index.json` first to understand what's available
- Read HTML files directly for full prototype content
- Use markdown files for quick diagram overviews
- Parse JSON files for structured table data

**Performance tips:**
- Extract from specific frames using item URLs if board is large
- Clean old extractions to avoid confusion
- Use board URLs sparingly (can be slow for large boards)
- Cache extractions between implementation sessions

### Troubleshooting

**No items extracted from board:**
- Board may not contain document/frame/table items
- Try using an item URL for specific content
- Verify the board URL is correct

**Images not downloading:**
- Some images may not be accessible via MCP
- Original URLs are preserved if download fails
- Documents remain readable with external image URLs

**Files not found after extraction:**
- Check `.miro/specs/index.json` for actual paths
- Verify extraction completed successfully
- Look for error messages in extraction output

**Large boards taking too long:**
- Use item URLs to extract specific content
- Extract individual frames instead of the entire board
- Consider filtering by content type

## See Also

- [Spec Storage Format](references/spec-storage.md) — Detailed file format documentation
- Plugin README — Installation and setup instructions
