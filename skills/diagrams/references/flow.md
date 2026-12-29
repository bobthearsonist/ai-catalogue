# Flow: what happens and where things go

## Sequence

Who asks whom, in what order. The clearest way to show how code flows.

- Solid arrows are requests and dashed arrows are answers. `autonumber` lets the
  text cite a step.
- `alt` is one of several outcomes, `opt` may not happen, `loop` repeats, `par`
  runs at the same time, `break` ends the exchange.
- Show the main path and what a failure leaves behind. Skip steps inside one
  participant.
- Six participants and about ten messages. Break a long message with `<br/>`, and
  keep a block's condition to a few words, or it runs over the edge of the block.
- Put every message inside a grey `rect` band, and use `participant`, not `actor`.
  Outside the band, messages and an actor's name disappear on a dark page.

```mermaid
%%{init: {"theme": "neutral"}}%%
sequenceDiagram
  autonumber
  participant P as Partner
  participant I as Importer
  participant D as Orders database
  rect rgb(243, 245, 247)
    P->>I: drop order file
    I->>D: write valid rows
    opt a row fails its checks
      I->>D: keep the row<br/>with its reason
    end
    D-->>I: saved
    I-->>P: count of rejected rows
  end
```

*D1. Importing a file. Solid is a request, dashed is an answer.*

## Overlap

What may happen at the same time, and what takes turns. Use it when jobs, messages
or users can work on the same thing at once.

- It is a sequence with two runs of the same thing as two participants, and the lock
  or queue between them as a third.
- One band holds what runs side by side, and another what runs one at a time.
- Say what the lock covers, such as one partner or the whole table, and what the
  second run does: waits, is refused, or skips the work.
- With more than two locks or queues, draw the one people get wrong and list the
  others in a table: what it protects, who takes it, what the others do.

```mermaid
%%{init: {"theme": "neutral"}}%%
sequenceDiagram
  autonumber
  participant A as Import 1
  participant B as Import 2
  participant L as Partner lock
  participant D as Orders database
  rect rgb(227, 244, 231)
    Note over A,D: Side by side
    A->>D: read known orders
    B->>D: read known orders
  end
  rect rgb(255, 240, 217)
    Note over A,D: One at a time for each partner
    A->>L: take the lock
    B->>L: ask for the lock
    L-->>B: wait
    A->>D: write orders
    A->>L: release the lock
    L-->>B: your turn
    B->>D: write orders
  end
```

*D2. Two imports from the same partner. Green runs side by side, amber runs one at
a time.*

## Data flow

Where the data goes, not who decides what. Useful for privacy, security and
"where does this value come from".

- A circle is a process, numbered; a cylinder is a store; a box or rounded box is
  someone outside.
- Every line has a process at one end, and names the data, not the action.
- No decisions and no loops: those belong in a sequence or a flowchart.
- Every store has data going in and coming out.
- Draw a `subgraph` around what you trust when the question is about security.
- Run it top to bottom: data passes through more boxes than fit side by side.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  partner["Partner"]:::outside
  support(["Support"]):::outside
  buyer(["Buyer"]):::outside
  p1(("1<br/>Check rows")):::ours
  p2(("2<br/>Answer queries")):::ours
  p3(("3<br/>Report errors")):::ours
  orders[("Orders")]:::ours
  errors[("Rejected rows")]:::ours
  partner -->|"order file"| p1
  p1 -->|"valid rows"| orders
  p1 -->|"rejected rows<br/>and reasons"| errors
  orders -->|"order details"| p2
  p2 -->|"order status"| buyer
  errors -->|"reasons"| p3
  p3 -->|"error report"| support
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
```

*D3. Where an order file's data goes. Blue is ours, grey is outside.*

## State machine

What states one thing can be in, and what moves it between them. Every line names
the event; add a condition in brackets when the event alone doesn't decide. Put
all of it inside one outer state named for the thing, or the lines disappear on a
dark page.

```mermaid
%%{init: {"theme": "neutral"}}%%
stateDiagram-v2
  state "Order" as order {
    direction LR
    [*] --> Received
    Received --> Accepted: payment confirmed
    Received --> Rejected: payment refused
    Accepted --> Shipped: carrier collects it
    Accepted --> Cancelled: buyer cancels<br/>[not yet shipped]
    Shipped --> [*]
    Rejected --> [*]
    Cancelled --> [*]
  }
```

*D4. The life of an order. Each line is the event that moves it.*

## Flowchart

What decides the outcome, when the rules matter more than who applies them. A
diamond holds a question, and every line out of it carries an answer. When the
question is who asks whom, draw a sequence.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  row(["A row arrives"]) -->|"is read"| known{"Is the partner known?"}
  known -->|"no"| reject["Keep the row<br/>with its reason"]:::fails
  known -->|"yes"| seen{"Was this order<br/>imported before?"}
  seen -->|"yes"| update["Update the order"]
  seen -->|"no"| add["Add the order"]
  classDef fails fill:#fde4e2,stroke:#c62828,stroke-width:3px,color:#4a0f0b
```

*D5. What happens to one row. Red is a rejected row.*

## ER

What is stored and how it is related. Show keys and the fields that other parts
rely on, not every column.

| Ending | Means |
|---|---|
| `\|\|` | exactly one |
| `o\|` | none or one |
| `\|{` | one or more |
| `o{` | none or more |

```mermaid
%%{init: {"theme": "neutral"}}%%
erDiagram
  PARTNER ||--o{ ORDER : sends
  ORDER ||--|{ ORDER_LINE : contains
  ORDER {
    string partner_id UK "unique with external_ref"
    string external_ref UK
    string status "see the state machine"
  }
```

*D6. What Orders stores. Only the fields other parts rely on.*
