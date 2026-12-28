# Change: what a plan or a pull request alters

Draw the path that was chosen. Leave the others out until someone asks, or until
the choice itself is the question.

## Change map

Start from the structure drawing the reader knows, keep its layout, and mark what
is different. Leave out the parts that neither change nor help to place the
change. With no drawing to start from, run it top to bottom: side by side, a
change of five or more boxes is too small to read.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  buyer(["Buyer"]):::outside
  api["API<br/>[CHANGED]<br/>saves an outbox row too"]:::changed
  db[("Orders database<br/>[CHANGED]<br/>adds an outbox table")]:::changed
  mailer["Mailer<br/>[NEW]<br/>sends from the outbox"]:::new
  mail["Email provider"]:::outside
  buyer -->|"places an order"| api
  api -->|"order and outbox row,<br/>one transaction"| db
  mailer -->|"reads unsent rows"| db
  mailer -->|"sends the email"| mail
  api -.->|"[REMOVED] sends inside<br/>the request"| mail
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
  classDef new fill:#e3f4e7,stroke:#2e7d32,stroke-width:3px,stroke-dasharray:7 4,color:#12361a
  classDef changed fill:#fff0d9,stroke:#c77700,stroke-width:3px,color:#3d2600
  linkStyle 1,2,3 stroke:#2e7d32,stroke-width:3px
  linkStyle 4 stroke:#c62828,stroke-width:3px,stroke-dasharray:2 4
```

*D1. What changes. Green is new, amber is changed, grey stays, and the red dotted
line goes away.*

`linkStyle` counts lines from 0 in the order they appear, so check the numbers
after adding a line.

Settle open questions before drawing. When nobody can answer one, put its number
on the part it affects: `[UNCONFIRMED Q1]` and the `unconfirmed` class in a change
map, a note in a sequence, only the words in a step graph.

## Today and after

One sequence with both, so the reader compares them without scrolling between two
drawings. Use the same participants in the same order and the same words for the
same step.

When both start with the same steps, draw those once, in a grey band above the
other two: `rect rgb(243, 245, 247)`, `Note over B,E: The same in both`. Then each
coloured band holds only what differs.

```mermaid
%%{init: {"theme": "neutral"}}%%
sequenceDiagram
  autonumber
  participant B as Buyer
  participant A as API
  participant D as Orders database
  participant M as Mailer
  participant E as Email provider
  rect rgb(255, 240, 217)
    Note over B,E: Today
    B->>A: place order
    A->>D: save order
    A->>E: send email
    E-->>A: sent, sometimes slowly
    A-->>B: accepted
  end
  rect rgb(227, 244, 231)
    Note over B,E: After
    B->>A: place order
    A->>D: save order and<br/>outbox row together
    A-->>B: accepted
    M->>D: read unsent rows
    M->>E: send email
    opt the provider fails
      Note over D,M: the row stays unsent<br/>and is sent later
    end
  end
```

*D2. Placing an order, today in amber and after in green. The buyer no longer
waits for the email.*

## Step graph

The order of work. Each box is one change that can land alone, with what someone
can see once it does. Steps with no line between them can run side by side. Every
line means the same thing here, so the caption says it once and the lines carry no
words. When the work has a status board, link to it and leave the states out.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph LR
  s1["1. Outbox table and write<br/>[DONE]<br/>every order has an unsent row"]:::done
  s2["2. Mailer<br/>[NEXT]<br/>emails arrive from the outbox"]:::next
  s3["3. Alert on old rows<br/>[TO DO]<br/>a stuck row pages someone"]:::todo
  s4["4. Remove the direct call<br/>[TO DO]<br/>checkout no longer waits"]:::todo
  s1 --> s2
  s1 --> s3
  s2 --> s4
  classDef done fill:#e3f4e7,stroke:#2e7d32,color:#12361a
  classDef next fill:#dcebfb,stroke:#1f5fa8,stroke-width:4px,color:#0d2743
  classDef todo fill:#fff0d9,stroke:#c77700,color:#3d2600
```

*D3. The steps, and what you can see when each lands. A line means "must land
first". Green is done, blue is next, amber is to do.*

## Options

Draw the chosen option first, then each other one in its own drawing. Keep the
same parts in the same places, and mark in red the one thing that made it lose.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph LR
  api["API"]:::ours -->|"saves the order"| db[("Orders database")]:::ours
  api -->|"publishes in a<br/>second write"| queue[["Queue"]]:::fails
  queue -->|"delivers"| mailer["Mailer"]:::ours
  mailer -->|"sends"| mail["Email provider"]:::outside
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
  classDef fails fill:#fde4e2,stroke:#c62828,stroke-width:3px,color:#4a0f0b
```

*D4. Not chosen: a queue. Red is why: a crash between the two writes loses the
email. Blue is ours, grey is outside.*

## Timeline

For real dates, past or planned. The axis is a calendar, so gaps show. This type
has no `init` line, because its dates sit straight on the page.

```mermaid
gantt
  dateFormat YYYY-MM-DD
  axisFormat %d %b
  section Built
  Outbox table and write :done, a, 2030-03-04, 3d
  Mailer :active, b, 2030-03-07, 5d
  section Still to come
  Remove the direct call :c, 2030-03-14, 2d
  Release :milestone, d, 2030-03-18, 0d
```

*D5. When each step lands.*
