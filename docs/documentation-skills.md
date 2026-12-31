# Documentation skills

People and agents need to see how a system works, and what a change will do to it,
without reading the code or the conversation behind it. These seven skills make an
agent draw it, the same way every time, whether someone is watching or not.

1. Three drawings are enough to see what a system is.
2. A change is drawn before it is built, and the docs show it as built afterwards.
3. Every drawing uses the same colours, shapes and words.
4. A script fails a page with a drawing that can't be read, such as one that
   doesn't render, vanishes on a dark page or leaves a line unexplained. A pipeline
   can stop on it without a person.
5. Each skill decides one thing and names the others instead of copying them.
6. They assume no company, note app or documentation host.

They don't track the status of work, and they don't invent reasons nobody stated.

```mermaid
%%{init: {"theme": "neutral"}}%%
graph LR
  writer(["Person or agent<br/>with something to explain"]):::outside
  pipeline["Unattended pipeline"]:::outside
  skills["Documentation skills<br/>choose, draw, check"]:::ours
  repo[("Repository<br/>docs, plans, README")]:::outside
  host["GitHub, Azure DevOps<br/>or an editor"]:::outside
  writer -->|"asks for docs or a plan"| skills
  pipeline -->|"asks, and runs the check"| skills
  skills -->|"writes pages with<br/>drawings inline"| repo
  host -->|"shows the drawings"| repo
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef outside fill:#f3f5f7,stroke:#8a949e,color:#22272c
```

*D1. Who uses the documentation skills, and where their work ends up. Blue is this
repository, grey is outside it.*

## The skills

```mermaid
%%{init: {"theme": "neutral"}}%%
graph TB
  subgraph what["What to write"]
    readme["repo-readme<br/>the front page"]:::ours
    arch["architecture-docs<br/>how a system works"]:::ours
    plan["plan-docs (optional)<br/>what a change will do"]:::ours
  end
  decisions["decision-records (optional)<br/>why a choice was made"]:::ours
  subgraph how["How it looks"]
    diagrams["diagrams<br/>which drawing, one look"]:::ours
    prose["doc-style<br/>how the text reads"]:::ours
  end
  belongs["persistent-docs<br/>what belongs in docs"]:::ours
  checker["check_diagrams.py<br/>passes or fails a page"]:::ours
  arch -->|"links each reason to<br/>its record, if there is one"| decisions
  plan ==>|"hands over the design<br/>as each step lands"| arch
  what -->|"load before drawing<br/>and writing"| how
  what -->|"ask where a fact goes"| belongs
  diagrams -->|"checks each page with"| checker
  classDef ours fill:#dcebfb,stroke:#1f5fa8,stroke-width:2px,color:#0d2743
  classDef group fill:#ffffff,stroke:#b8c0c8,color:#22272c
  class what,how group
```

*D2. What each skill decides. Everything blue is in this repository. A line from a
group means every skill in it does that, and the thick line is how a plan becomes
documentation.*

The other skills work without the two optional ones:

- **Without `plan-docs`,** `architecture-docs` draws a planned change itself, and the
  design lives wherever the team keeps its plans.
- **Without `decision-records`,** `architecture-docs` still gives each stated reason in
  a sentence, and links to the decision wherever the team or its pipeline keeps it.

## From plan to documentation

```mermaid
%%{init: {"theme": "neutral"}}%%
sequenceDiagram
  autonumber
  participant A as Agent
  participant P as Plan
  participant C as Checker
  participant D as Docs
  rect rgb(243, 245, 247)
    A->>P: draw what changes, and<br/>how it behaves today and after
    A->>C: check the drawings
    C-->>A: what to fix
    loop each step that lands
      A->>D: update the drawings<br/>that step makes wrong
      A->>C: check them
      A->>P: mark the step done
    end
    A->>P: delete it with the last step
  end
```

*D3. The life of one change. Solid is an action, dashed is an answer. The plan ends
when the docs show everything it described.*

## Checking a page

```sh
python skills/diagrams/scripts/check_diagrams.py docs/architecture.md --require-diagram --render out
```

It exits with 1 when there is an error, so a pipeline can stop on it. `--render`
also draws each picture into `out` for a person or an agent to look at, which is
the only way to notice overlapping text or a confusing layout. Drawing needs
`mmdc`, the Mermaid command line. Without it the script warns that nothing was
drawn, and still finds most faults from the source.

A cloud picture is drawn from a spec that lies beside it, so a pipeline can also stop
when somebody changed one and not the other:

```sh
python skills/diagrams/scripts/draw_cloud.py docs/images/production.json --check
```

## Rules

1. A plan is deleted by the change that finishes its goal, so any plan you find is
   live work.
2. Colour answers a drawing's own question, and the label always says it in words
   too.
3. Every example in `skills/diagrams/references/` passes the checker on every host
   it knows, and the cloud picture matches the spec on its page.
   `evals/tests/check-diagrams.test.mjs` and `evals/tests/draw-cloud.test.mjs` hold this.
4. An eval prompt never tells the story the examples tell, or an answer could pass
   by copying one. `evals/tests/documentation-skills.test.mjs` holds this.

## Links

- **Draw something:** [diagrams](../skills/diagrams/SKILL.md)
- **Document a system:** [architecture-docs](../skills/architecture-docs/SKILL.md)
- **Plan a change:** [plan-docs](../skills/plan-docs/SKILL.md)
- **Record a decision:** [decision-records](../skills/decision-records/SKILL.md)
- **See what each skill changes in practice:** [evals](../evals/cases/)
