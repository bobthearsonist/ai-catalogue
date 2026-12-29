# Structure: what a system is made of

These follow the [C4 model](https://c4model.com/) by Simon Brown, which describes
software at four levels of zoom. Stay on one level per drawing: anything outside
the scope is one box, never opened up.

| Element | Is | Is not |
|---|---|---|
| Person | A user, role or persona | |
| System | Something that delivers value to its users, usually owned by one team | A product domain, capability or team |
| Container | An application or data store that has to be running for the system to work | A Docker container, library, package or assembly |
| Component | Related functionality behind a well-defined interface, inside one container | Something deployed on its own, or simply a folder |

The fourth level, code, isn't drawn: an IDE shows it on demand, and a drawing of
it goes stale.

## System context

The first drawing of any system. One box for the system, and nothing inside it.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph LR
  buyer(["Buyer"]):::outside
  partner["Partner<br/>sends orders in bulk"]:::outside
  orders["Orders<br/>takes, stores and reports orders"]:::ours
  mail["Email provider"]:::outside
  buyer -->|"places an order"| orders
  partner -->|"drops order files"| orders
  orders -->|"sends confirmations"| mail
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
```

*D1. Who uses Orders and what it talks to. Blue is ours, grey is outside.*

## Containers

What has to run, in layers, with the technology in the box and the protocol on
the line. Put callers and whatever else feeds the system at the top, and stores at
the bottom. Make the one line that matters most thick, such as the only writer of
a store.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  buyer(["Buyer"]):::outside
  partner["Partner"]:::outside
  subgraph orders["Orders"]
    subgraph edge["Takes orders in"]
      api["API<br/>ASP.NET Core"]:::ours
      importer["Importer<br/>.NET worker"]:::ours
    end
    subgraph data["Stores them"]
      db[("Orders database<br/>PostgreSQL")]:::ours
      bucket[("File bucket")]:::ours
    end
  end
  buyer -->|"places an order,<br/>HTTPS"| api
  partner -->|"drops order files,<br/>SFTP"| bucket
  importer -->|"reads new files"| bucket
  importer ==>|"writes orders"| db
  api -->|"reads orders"| db
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
  classDef group fill:#ffffff,stroke:#b8c0c8,color:#22272c
  class orders,edge,data group
```

*D2. What runs in Orders. Blue is ours, grey is outside, a cylinder stores data.
The thick line is the only writer of orders.*

## Components

The parts of one container, each named for its job, with what it does under the
name. Number a rule on the line it governs, and list the rules by number under the
drawing.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  bucket[("File bucket")]:::outside
  subgraph importer["Importer"]
    reader["File reader<br/>one job per file"]:::ours
    checks["Row checks<br/>fields and products"]:::ours
    writer["Order writer<br/>replaces old orders"]:::ours
  end
  db[("Orders database")]:::outside
  reader -->|"reads each file once ①"| bucket
  reader -->|"rows"| checks
  checks -->|"valid rows"| writer
  checks -->|"rejected rows ②"| db
  writer ==>|"writes orders ③"| db
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
  classDef group fill:#ffffff,stroke:#b8c0c8,color:#22272c
  class importer group
```

*D3. Inside the importer. Blue is in the importer, grey is outside it. The
numbers are the rules below.*

1. A file imported twice changes nothing.
2. A rejected row is kept with its reason.
3. Nothing else writes orders.

## Deployment

One drawing for each environment that differs. The outer boxes are nodes: a
machine, a cluster or a managed service. Leave out host names, addresses and
sizes.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  balancer["Load balancer"]:::outside
  subgraph cluster["Kubernetes cluster"]
    api["API<br/>two or more copies"]:::ours
    importer["Importer<br/>one copy only"]:::ours
  end
  subgraph managed["Managed services"]
    db[("Orders database")]:::ours
    bucket[("File bucket")]:::ours
  end
  balancer -->|"HTTPS"| api
  api -->|"SQL"| db
  importer -->|"SQL"| db
  importer -->|"reads files"| bucket
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
  classDef group fill:#ffffff,stroke:#b8c0c8,color:#22272c
  class cluster,managed group
```

*D4. Production. Blue is ours, grey is outside.*

## When the model is code

If the repository keeps its model as code, such as Structurizr DSL, that file is
the source. Change the model and render the views from it; never edit a picture.
