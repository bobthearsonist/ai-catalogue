---
name: diagrams
description: >-
  Create presentation-quality visuals using PlantUML, Mermaid, and AntVis
  Infographic with autonomous iteration. Use for technical diagrams (sequence,
  class, ERD, C4, state machine, flowchart, architecture) AND presentational
  infographics (summaries, timelines, comparisons, status overviews, SWOT,
  charts, data layouts). Triggers on "diagram", "flowchart", "sequence diagram",
  "architecture diagram", "PlantUML", "Mermaid", "visualize", "draw",
  "chart the flow", "map out", "C4 diagram", "component diagram", "infographic",
  "visual summary", "status overview", "timeline", "comparison visual", "SWOT",
  "data layout", "process overview".
---

# Diagrams

Create, render, analyze, and iteratively refine diagrams until they are polished,
human-consumable artifacts with meaningful colors, clear labels, and visual emphasis
on the areas the diagram is meant to highlight.

## Engine Selection

Before starting the workflow, determine which engine to use.

### Decision Heuristic

**Use PlantUML / Mermaid when:**
- The output is a technical/structural diagram (sequence, ERD, class, C4, state machine)
- The audience is developers working on the system
- Precise notation and relationships matter more than visual polish

**Use AntVis Infographic when:**
- The output is presentational (summary, overview, timeline, comparison, SWOT, chart)
- The audience is broader than developers (stakeholders, future-you for knowledge capture)
- Visual appeal and information density matter more than structural precision
- The content fits a list, hierarchy, sequence, comparison, or chart pattern

**Use visual-notes skill when:**
- The output is a session knowledge artifact (concept map, daily overview, session whiteboard)
- The visual is generated from session metadata, not user-authored content
- The visual needs layout stability (nodes must not shift when updated)
- The visual will be embedded in an Obsidian daily note via iframe

When this applies, invoke the `visual-notes` skill instead of proceeding with the diagram workflow below.

**Either works for:** flowcharts, architecture overviews — choose based on audience.

### Infographic Path

When you choose AntVis Infographic, invoke the appropriate skill:

| Task | Invoke Skill |
|------|-------------|
| Generate a complete infographic (default) | `infographic-creator` |
| Generate just the DSL syntax for embedding | `infographic-syntax-creator` |
| Design a custom layout not covered by templates | `infographic-structure-creator` |
| Create a custom reusable component | `infographic-item-creator` |
| Add new templates to the library | `infographic-template-updater` |

After invoking the infographic skill, return here for post-processing and output routing.

### Post-Processing: Make HTML Self-Contained

The infographic skills emit HTML that loads `@antv/infographic` from a CDN. Obsidian's
iframe CSP blocks external CDN fetches, so the infographic won't render when embedded
via `<iframe>` in a note. Browsers open the HTML fine — only Obsidian has this issue.

**When to run this step:**
- Always, if the HTML will be embedded in an Obsidian note
- Skip if the HTML is only for browser preview or emailing

Run the inliner on the generated HTML file:

```bash
python <skill_path>/scripts/inline-deps.py <path-to-generated.html>
```

The script downloads the CDN JS once (cached in `~/.cache/inline-deps/`) and inlines it.
Result is ~870KB self-contained HTML that renders in Obsidian iframes.

### Output Routing

Place generated files based on context:

| Context | Location | Format | Post-process? |
|---------|----------|--------|---------------|
| Session summary / daily log | Obsidian vault (alongside the note) | HTML + SVG | Yes (for iframe embed) |
| Architecture / project docs | See [File Organization](#file-organization) | Mermaid or PlantUML source; SVG for an infographic | No |
| Ad-hoc / one-off request | Current working directory | HTML | No |
| Presentation material | `docs/` or user-specified path | HTML + SVG | Yes if embedded |

**Embedding in Obsidian:** use a native iframe with a `file://` URL. `![[file.html]]`
does NOT render HTML in Obsidian — it creates an attachment link. Example:

```markdown
<iframe src="file:///C:/path/to/infographic.html" width="100%" height="600" style="border:none;"></iframe>
```

SVG is the archival format (renders natively in Obsidian via `![[file.svg]]`, embeds in
Markdown, editable). HTML is the interactive format (browser preview, built-in WYSIWYG
editor, export button).

To extract SVG from a rendered infographic: open the HTML in a browser, click the
Export SVG button, or call `infographic.toDataURL({ type: 'svg' })` via DevTools.

---

## Workflow

```
CREATE → RENDER → ANALYZE → IMPROVE → RE-RENDER → (repeat until quality met)
```

Execute this loop autonomously. Do NOT stop after the first draft. Iterate at least
once after initial rendering to apply styling and emphasis.

### Step 1: Understand Purpose

Before writing any diagram code, determine:
- **What** is being diagrammed (system, flow, data model, etc.)
- **Who** will read it (developers, architects, stakeholders)
- **What** should be highlighted (failure paths, key services, decision points)
- **Tool choice** — see [styling-patterns.md](references/styling-patterns.md) for selection guide

### Step 2: Create Initial Diagram

Write diagram code to a file:
- Mermaid: `.mmd` or `.md` (fenced code block)
- PlantUML: `.puml`

Include from the start:
- Descriptive title
- Labeled nodes and edges
- Logical grouping of related elements

### Step 3: Render

#### Mermaid Rendering

Use the VS Code tools below when you have them. Otherwise run
`mmdc -i <page.md> -o <temp folder>/out.md` and look at the images. With
neither, say in your reply that the diagram was not rendered.

1. **Validate syntax** — use `mermaid-diagram-validator` tool
   - Fix any reported errors before proceeding
2. **Render diagram** — use `renderMermaidDiagram` or `mermaid-diagram-preview` tool
   - This displays the rendered diagram

If syntax docs are needed for a specific diagram type, use `get-syntax-docs-mermaid`.

#### PlantUML Rendering

1. Write diagram to a `.puml` file
2. Run the render script:
   ```
   python <skill_path>/scripts/render_plantuml.py <input.puml> [output.svg]
   ```
   The script uses the local `plantuml` CLI. If it reports a PlantUML error, fix
   the source and render again. If no CLI is installed, use Mermaid instead.
   `--allow-online` sends the source to kroki.io, a third party, when the CLI is
   missing or fails; pass it only when the user approved that for this diagram.
   It prints a JSON analysis summary with labels, colors, shapes, and error detection.
3. **Read the SVG output** to analyze the rendering:
   - Check the JSON summary for `has_error`, `text_labels`, and `colors_used`
   - If deeper analysis needed, read the SVG file directly — SVG is XML text containing
     all visual elements (`<text>`, `<rect>`, `<path>`, etc.)
4. Open the SVG for user viewing (use `open_simple_browser` with file URI or leave the
   file for the user to open)

### Step 4: Analyze & Self-Review

After rendering, review the diagram against this checklist. Check each item and
identify specific improvements:

**Structure**
- [ ] All key entities/components are present
- [ ] Relationships are complete and correctly directed
- [ ] Logical grouping separates concerns (subgraphs, packages)
- [ ] Layout direction is intuitive (top-down for hierarchies, left-right for flows)

**Labels**
- [ ] Every node has a clear, concise label
- [ ] Every edge/arrow has a label describing the relationship or data
- [ ] Title is present and descriptive
- [ ] Notes annotate non-obvious parts

**Visual Emphasis**
- [ ] Focus areas use bold borders or distinct colors (not just default gray)
- [ ] Primary flow path is visually heavier than secondary paths
- [ ] Optional or future elements use dashed lines
- [ ] Error/failure paths use red/warm colors
- [ ] Success paths use green/cool colors

**Colors & Styling**
- [ ] Colors are semantic, not decorative (each color means something)
- [ ] At most 4-5 distinct colors (avoid rainbow)
- [ ] Background colors are light, border/text colors are dark
- [ ] Consistent styling within logical groups
- [ ] Legend present if color coding isn't obvious

**Readability**
- [ ] Not too dense — sufficient whitespace between elements
- [ ] No overlapping labels or elements
- [ ] Font sizes are readable
- [ ] Diagram fits a reasonable viewport without excessive scrolling

### Step 5: Improve

Apply improvements identified in the review. Common improvements:

1. **Add colors** — Load [styling-patterns.md](references/styling-patterns.md) for
   semantic color palettes and styling syntax
2. **Add labels** to unlabeled edges
3. **Group** related elements into subgraphs/packages
4. **Emphasize** the focus area with bold/distinct styling
5. **Add notes** for complex or non-obvious elements
6. **Simplify** if too dense — split into multiple diagrams if needed

### Step 6: Re-Render & Iterate

Re-render and re-analyze. Repeat steps 3-5 until all checklist items pass.
Typical iteration count: 2-3 rounds.

**Stop iterating when:**
- All checklist items pass
- Colors are semantic and meaningful
- Labels are complete
- Focus area is visually prominent
- Diagram is readable at a glance

## PlantUML SVG Analysis Guide

When reading SVG output from PlantUML to verify rendering:

```
Key elements to check in SVG text:
- <text> elements     → verify all labels rendered correctly
- fill="#..."          → verify colors applied as intended
- "error"/"warning"   → PlantUML embeds errors in SVG output
- <rect>, <ellipse>   → verify shapes match expected components
- <line>, <path>      → verify connections are present
```

If the SVG contains error text or unexpected content, fix the PlantUML source and
re-render.

## File Organization

On a documentation page, keep Mermaid or PlantUML source inline in a fenced code
block, in a format the page's host renders. For an infographic, or when the host
renders neither, save the source and its `.svg` side by side next to the page
and embed the SVG.

## Fast Path: Automated Visual Generation

For visuals generated programmatically (by `visual-notes` or other automation), skip the
iterative refinement loop. This path is single-pass, no human review.

### When to use

- The visual is generated from structured data (JSON nodes/edges), not a user description
- The output is a session whiteboard or daily overview, not a presentation artifact
- The caller handles placement and embedding

### Workflow

```
DATA → GENERATE → DONE
```

1. Receive structured data (nodes, edges, positions, classes)
2. Generate the visual using the appropriate tool (Cytoscape.js for concept maps, Mermaid for inline)
3. Return the file path and embed markup to the caller

No analyze/improve loop. No rendering review. The data is already structured.

### Mermaid fast-path

For small inline diagrams (timelines, simple flowcharts) that live directly in the note
as fenced code blocks rather than iframe-embedded HTML:

1. Receive structured data
2. Generate Mermaid syntax
3. Return the fenced code block for the caller to insert

```markdown
```mermaid
timeline
    title Session Timeline
    section Morning
        NuGet fix : Fixed credential provider path
        Build : Verified clean build
    section Afternoon
        MCP debugging : Investigating tool timeout
```
```
