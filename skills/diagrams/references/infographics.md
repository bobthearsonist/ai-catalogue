# Infographics

For presenting to people outside the work: a summary, a comparison, a SWOT, a
radar of scores, a data layout. Look and density matter more than notation.

| Task | Skill |
|---|---|
| A complete infographic (default) | `infographic-creator` |
| Only the syntax, to embed | `infographic-syntax-creator` |
| A layout no template covers | `infographic-structure-creator` |
| A new reusable component | `infographic-item-creator` |
| A new template for the library | `infographic-template-updater` |

If none of these is installed, draw it with the types in this skill.

They produce HTML that loads its library from a CDN. A host that blocks outside
scripts shows it blank. For such a host, or for reading offline, make it
self-contained:

```sh
python <skill_path>/scripts/inline-deps.py <generated.html>
```

A caller or the user's own instructions may name where it goes; follow that first.
Otherwise put presentation material in `docs/` as HTML with an SVG beside it, and a
one-off in the current folder. To get the SVG, open the HTML and use its Export SVG
button.
