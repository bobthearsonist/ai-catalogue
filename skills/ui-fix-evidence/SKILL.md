---
name: ui-fix-evidence
description: Capture and attach visual evidence when fixing a user-facing or UI defect. Use when fixing a UI bug, rendering issue, layout/styling defect, broken visual state, or any change a user would see on screen — before opening the pull/merge request or closing the issue. Triggers on "fix the UI", "screenshot the fix", "visual bug", "before/after", "attach evidence to the ticket".
---

# Visual evidence for UI / user-facing fixes

When the change alters something a **user sees on screen**, prove it works with a picture — and put that picture where reviewers and stakeholders will actually look.

## When this applies (judgment call)

This is guidance, not an automated gate. Apply it for:

- UI bugs: rendering, layout, styling, broken visual state, incorrect on-screen text/values
- User-facing behavior changes where the outcome is visible (an error banner now shows, a button enables, a chart renders)

Skip it for changes with no visible surface (internal refactors, backend-only logic, build/config, tests). When unsure whether a change is user-facing, lean toward capturing evidence — it is cheap insurance.

## What to capture

1. A screenshot of the **fixed** behavior showing the defect is gone.
2. Ideally **before/after**: the broken state next to the corrected state, so a reviewer sees the delta without reproducing it.
3. Frame the shot on the relevant area; annotate (arrow/box) if the change is subtle.

## Default browser highlighting method

For browser-based evidence, visually emphasize the exact proof before capture:

1. Use Chrome DevTools to apply temporary, presentation-only CSS to the relevant
   elements. Prefer a high-contrast background, dark text, bold weight, and a
   visible outline.
2. Collapse or hide unrelated sections and scroll the proof into the viewport,
   while retaining enough page, operation, record, and environment context to
   trust the screenshot.
3. Never change displayed values, application data, or application state.
   Highlighting may change emphasis only.
4. Capture at a readable desktop viewport and confirm every highlighted label
   and value is visible.
5. Reload or close the page after capture so the temporary styling is discarded.

Prefer DOM highlighting over image post-processing because it keeps the evidence
tied to the rendered page while making the verified result immediately scannable.

## Where to attach it

Attach the image in **both** places — they serve different audiences:

- **The issue tracker** (the bug/ticket) — for the reporter and stakeholders tracking the defect.
- **The code review / pull (or merge) request** — for the reviewer approving the change.

Post to either one only when the user has asked you to. Otherwise hand over the image and say where it goes. Check first that it shows no real customer data or credentials.

## When there's no programmatic upload

Some trackers and PR/MR platforms expose no API for attaching images. In that case:

1. Produce the image **file** (save it to disk with a clear name).
2. Hand the file path to the user and ask them to attach it manually to the ticket and the PR/MR.

Do not silently skip the evidence just because the upload can't be automated — the file plus a clear hand-off still satisfies the intent.
