# PlantUML

Same questions and same colours. GitHub and Azure DevOps don't render PlantUML, so
embed an `.svg` on GitHub or a `.png` (`plantuml -tpng`) on Azure DevOps, and keep
the `.puml` beside it. `check_diagrams.py` reads only its caption, so check the
labels and the size by eye.

```text
@startuml
!include <C4/C4_Container>
title Containers: Orders
Person(buyer, "Buyer")
System_Boundary(orders, "Orders") {
  Container(api, "API", "ASP.NET Core", "takes and reads orders")
  Container(importer, "Importer", ".NET worker", "loads partner files")
  ContainerDb(db, "Orders database", "PostgreSQL")
}
Rel(buyer, api, "places an order", "HTTPS")
Rel(api, db, "reads orders", "SQL")
Rel(importer, db, "writes orders", "SQL")
SHOW_LEGEND()
@enduml
```

- **C4:** `<C4/C4_Context>`, `<C4/C4_Container>`, `<C4/C4_Component>` and
  `<C4/C4_Deployment>` ship with PlantUML and work offline.
- **Colours elsewhere:** put them on the element, for example
  `component "Mailer\n[NEW]" as mailer #e3f4e7;line:2e7d32;line.dashed`. Use the
  values in the skill.
- **Layout:** `top to bottom direction`, `left to right direction` and
  `together { }` steer it. Add `skinparam shadowing false`.

Render and check:

```sh
python <skill_path>/scripts/render_plantuml.py <input.puml> [output.svg]
```

It uses the local `plantuml` command and prints a summary with `has_error`. Fix
the source and render again until that is false, then open the picture and look at
it. `--allow-online` sends the source to kroki.io, a third party: pass it only when
the user approved that for this diagram.
