# Diagram Styling Patterns

Quick reference for presentation-quality diagram styling.

## PlantUML Styling

### Color Themes

```plantuml
' Professional blue theme
skinparam backgroundColor #FEFEFE
skinparam defaultFontName "Segoe UI"
skinparam defaultFontSize 12
skinparam shadowing false
skinparam roundCorner 8

skinparam rectangle {
  BackgroundColor #E3F2FD
  BorderColor #1565C0
  FontColor #0D47A1
}
skinparam arrow {
  Color #455A64
  FontColor #455A64
}
skinparam note {
  BackgroundColor #FFF9C4
  BorderColor #F9A825
}
```

### Semantic Colors

```
' Success/positive flow
#C8E6C9 (light green bg) / #2E7D32 (green border)

' Warning/caution
#FFF9C4 (light yellow bg) / #F9A825 (yellow border)

' Error/failure
#FFCDD2 (light red bg) / #C62828 (red border)

' Primary/focus
#E3F2FD (light blue bg) / #1565C0 (blue border)

' Secondary/context
#F5F5F5 (light gray bg) / #757575 (gray border)

' Highlight/emphasis
#E1BEE7 (light purple bg) / #6A1B9A (purple border)
```

### Emphasis Techniques

```plantuml
' Bold border for focus area
rectangle "Core Service" <<focus>> #E3F2FD;line:bold;line.color:#1565C0

' Dashed border for optional/future
rectangle "Planned Feature" <<future>> #F5F5F5;line.style:dashed

' Thick arrow for main flow
A -[#1565C0,bold]-> B : main path

' Thin dashed arrow for secondary flow
A -[#9E9E9E,dashed]-> C : fallback
```

### Grouping

```plantuml
' Use packages/rectangles for logical groups
package "Frontend" <<UI>> #F3E5F5 {
  [React App]
  [Admin Panel]
}

package "Backend" <<API>> #E8F5E9 {
  [REST API]
  [GraphQL]
}

' Use together keyword for layout control
together {
  [Service A]
  [Service B]
}
```

### Sequence Diagram Styling

```plantuml
skinparam sequence {
  ArrowColor #455A64
  LifeLineBorderColor #1565C0
  LifeLineBackgroundColor #E3F2FD
  ParticipantBorderColor #1565C0
  ParticipantBackgroundColor #E3F2FD
  ParticipantFontColor #0D47A1
  ActorBorderColor #2E7D32
  ActorBackgroundColor #C8E6C9
  GroupBackgroundColor #F5F5F5
  GroupBorderColor #9E9E9E
  DividerBackgroundColor #ECEFF1
}
```

---

## Mermaid Styling

### Theme Configuration

```mermaid
%%{init: {
  'theme': 'base',
  'themeVariables': {
    'primaryColor': '#E3F2FD',
    'primaryBorderColor': '#1565C0',
    'primaryTextColor': '#0D47A1',
    'secondaryColor': '#F5F5F5',
    'tertiaryColor': '#E8F5E9',
    'lineColor': '#455A64',
    'textColor': '#212121',
    'fontSize': '14px',
    'fontFamily': 'Segoe UI'
  }
}}%%
```

### Node Styling with Classes

```mermaid
flowchart LR
    A[Input]:::primary --> B{Decision}:::secondary
    B -->|Yes| C[Success]:::success
    B -->|No| D[Failure]:::error

    classDef primary fill:#E3F2FD,stroke:#1565C0,color:#0D47A1
    classDef secondary fill:#F5F5F5,stroke:#757575,color:#424242
    classDef success fill:#C8E6C9,stroke:#2E7D32,color:#1B5E20
    classDef error fill:#FFCDD2,stroke:#C62828,color:#B71C1C
    classDef warning fill:#FFF9C4,stroke:#F9A825,color:#E65100
    classDef highlight fill:#E1BEE7,stroke:#6A1B9A,color:#4A148C
```

### Edge Styling

```mermaid
flowchart LR
    A -->|main flow| B
    A -.->|optional| C
    A ==>|critical path| D

    linkStyle 0 stroke:#1565C0,stroke-width:2px
    linkStyle 1 stroke:#9E9E9E,stroke-width:1px,stroke-dasharray:5
    linkStyle 2 stroke:#C62828,stroke-width:3px
```

### Subgraph Styling

```mermaid
flowchart TB
    subgraph frontend["Frontend Layer"]
        direction LR
        A[React] --> B[Next.js]
    end
    subgraph backend["Backend Layer"]
        direction LR
        C[API] --> D[DB]
    end
    frontend --> backend

    style frontend fill:#F3E5F5,stroke:#6A1B9A
    style backend fill:#E8F5E9,stroke:#2E7D32
```

---

## Diagram Type Selection

| Diagram Need | Best Tool | Type |
|---|---|---|
| System architecture | PlantUML | component/deployment |
| API request flow | PlantUML or Mermaid | sequence |
| Decision logic | Mermaid | flowchart |
| Class relationships | PlantUML | class |
| State machines | Mermaid | stateDiagram-v2 |
| Data flow | Mermaid | flowchart |
| Database schema | PlantUML or Mermaid | ER/class |
| Timeline/Gantt | Mermaid | gantt |
| Git branching | Mermaid | gitGraph |
| Mind maps | PlantUML or Mermaid | mindmap |
| C4 architecture | PlantUML | C4 stdlib |

### PlantUML Strengths
- Complex architecture diagrams with many components
- Sequence diagrams with advanced features (alt/loop/opt)
- C4 model diagrams via stdlib
- Auto-layout for large diagrams
- Rich theming via skinparam

### Mermaid Strengths
- Native VS Code rendering tools (validator + preview)
- Embeddable in Markdown (GitHub, docs)
- Quick flowcharts and decision trees
- State diagrams
- Git graphs and Gantt charts
- Simpler syntax for basic diagrams
