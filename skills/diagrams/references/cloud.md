# Cloud picture

Shows where things sit in the cloud and who can reach them: a network around
resource groups or accounts, around the services in them. You write a spec of the
boxes and arrows, and a script draws it as one SVG file with the cloud's own icons.

Use the Mermaid deployment drawing instead when no boundary sits inside another, or
when you can't run a script or add a file. There, each boundary is a `subgraph`.

![Buyers reach the shop's API from the internet, and only the apps reach the orders and the files](cloud.svg)

*D1. The plan for production. Blue is ours, a dashed box is new, and a dashed arrow
isn't decided yet.*

```json
{
  "title": "Buyers reach the shop's API from the internet, and only the apps reach the orders and the files",
  "boxes": [
    {"id": "network", "at": [0, 0, 24, 9], "icon": "azure:networking/Virtual_Networks",
     "label": "Shop network", "note": "closed, except where an arrow crosses its border"},
    {"id": "desk", "at": [0.5, 4.5, 5, 1.5], "label": "Order desk", "note": "looks up orders"},
    {"id": "group", "at": [9, 1.5, 14.5, 7], "ours": true, "icon": "azure:general/Resource_Groups",
     "label": "rg-shop", "note": "one for each environment"},
    {"id": "apps", "at": [9.5, 3, 5.5, 4.5], "ours": true, "icon": "azure:other/Container_App_Environments",
     "label": "Container Apps", "items": [
       {"label": "API", "note": "takes and stores orders"},
       {"label": "Importer", "note": "loads partners' files"}]},
    {"id": "orders", "at": [18, 3, 5, 1.75], "ours": true, "icon": "azure:databases/SQL_Database",
     "label": "SQL Database", "note": "orders"},
    {"id": "files", "at": [18, 5.75, 5, 1.75], "ours": true, "new": true, "icon": "azure:storage/Storage_Accounts",
     "label": "Storage account", "note": "partners' order files"},
    {"id": "internet", "at": [0, 11, 24, 3.5], "label": "Internet"},
    {"id": "buyers", "at": [0.5, 12.25, 5, 1.75], "label": "Buyers", "note": "order in a browser"},
    {"id": "pipeline", "at": [9.5, 12.25, 5.5, 1.75], "icon": "azure:devops/Azure_DevOps",
     "label": "Deployment pipeline", "note": "after an approval"},
    {"id": "partners", "at": [18, 12.25, 5, 1.75], "label": "Partners", "note": "order in bulk"}
  ],
  "arrows": [
    {"from": "desk", "to": "apps", "label": "company sign-in"},
    {"from": "apps", "to": "orders", "label": "SQL"},
    {"from": "apps", "to": "files", "label": "reads files"},
    {"from": "buyers", "to": "apps", "label": "HTTPS"},
    {"from": "pipeline", "to": "group", "label": "deploys"},
    {"from": "partners", "to": "files", "label": "upload link", "undecided": true}
  ]
}
```

## Write the spec

| Key | What it does |
|---|---|
| `title` | One sentence on what the picture shows, for readers who can't see it. Use it as the alt text too |
| `at` | Left, top, width and height in grid units; 24 units fill a page's width. A box that lies inside another is drawn inside it |
| `label`, `note` | The name, and in a few words what it does or who may use it |
| `icon` | A name from `--find-icon`, or an `.svg` or `.png` file beside the spec. People, offices and other products need none |
| `items` | What runs in a box and needs no arrow of its own |
| `ours` | `true` makes a box blue: your team owns it, be it an app or a managed service |
| `new` | `true` gives a box a dashed border. A new arrow between old boxes says `[NEW]` in its label |
| `undecided` | `true` makes an arrow dashed: nobody has decided it yet. If even its end is open, point it at the outer box |

- **Outer boxes say who can reach it, inner ones who owns it,** so a resource group
  may sit inside a network. An office connected to that network belongs inside too,
  under a name that covers both, such as "Company network". What lies outside gets a
  box of its own, below it.
- **Every way in is an arrow across the border,** from the side that opens the
  connection to the box it really reaches. Its label says what crosses or how it
  signs in.
- **Marks for new and undecided parts are for a plan, a design or a pull request.** A
  docs page shows what exists: once a part is built, take its mark out of the spec
  and draw the picture again.
- **Leave three or four units** between boxes that an arrow joins, for its label, and
  keep the picture under 20 units high, so that it fits a screen.
- **Leave out** host names, addresses, sizes and subscription IDs. They go stale, and
  they help an attacker.

## Draw it

Save the spec where the picture goes, such as `docs/images/production.json`.

```sh
python <skill_path>/scripts/draw_cloud.py --find-icon container app
python <skill_path>/scripts/draw_cloud.py --find-icon simple queue    # AWS writes names out: not "sqs"
python <skill_path>/scripts/draw_cloud.py docs/images/production.json --png
```

1. The script finds the way of every arrow and the place of every label. When it
   can't, or an arrow takes a detour, it says which boxes need more space: move them
   and run it again.
2. Open the PNG and look at it, as the skill says.
3. Embed the SVG on GitHub and delete the PNG. Azure DevOps serves an SVG as plain
   text, so embed the PNG there and keep both. Add the alt text, and a caption under
   the picture. `check_diagrams.py` counts it as a diagram.
4. Keep the spec beside the picture under the same name, and change the spec, never
   the SVG. `--check` fails when the two no longer match, so a pipeline can watch it.

**Icons:** [Microsoft](https://learn.microsoft.com/azure/architecture/icons/#icon-terms)
and [AWS](https://aws.amazon.com/architecture/icons/) allow theirs in architecture
drawings. Name the product beside its icon, leave the icon as it is, and don't give
your own application a product's icon. The script fetches each icon by its name, from a
pinned copy, and keeps it inside the SVG.
