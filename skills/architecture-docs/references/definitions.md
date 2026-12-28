# Artifact definitions

What each artifact holds and leaves out. The numbers are
[arc42](https://docs.arc42.org/) sections. The drawn views follow the
[C4 model](https://c4model.com/).

## Core requirements (arc42 1)

- **Holds:** two or three sentences on the problem it solves and for whom. Then
  a numbered list of fewer than ten things it must do, each one sentence that a
  user could check. Then what it does not do, where a reader would assume
  otherwise.
- **Leaves out:** how it does any of it, priorities and status.

## Context view (arc42 3, C4 system context)

- **Holds:** a diagram with the system as one box, the people and systems it
  talks to directly, and what crosses each line. A table then says what each
  neighbour is used for, when the lines don't already.
- **Leaves out:** anything inside the box, and neighbours of neighbours.

## Container view (arc42 5 level 1, C4 container)

- **Holds:** a diagram of every application and data store that has to run, the
  technology of each, and the protocol between them. Beside it, the one job of
  each and which application alone writes each store.
- **Leaves out:** libraries, packages, replicas and hosts.

## Building block (arc42 5 level 2 and below, C4 component)

The page that links the blocks lists each one with what it owns. When how they
call each other isn't obvious from that, it adds a component diagram of them.

Each block has these headings, in this order. Drop one that would be empty, and
put anything special to the block, such as the states it moves through, after
Responsibility.

- **Responsibility:** what it owns, and what it leaves to which other block.
- **Interfaces:** a table of what others call, send or receive: in or out, the
  contract, its purpose. Leave out how it is polled, called or retried.
- **Inner blocks:** a component diagram, when the page is hard to follow
  without one.
- **Data:** a table of what is stored, where, who writes it ("only the importer"
  when nothing else may) and how long it lives.
- **Invariants:** what must always be true, each one sentence that a test could
  prove, with the module that holds it and its reason when one is stated. A rule
  the code breaks somewhere is a defect to report, not an invariant. Number them
  when plans, tests or reviews need to cite one, and never reuse a number.
- **Where it runs:** its container and what starts it.
- **Code map:** folder or module to responsibility, not classes.

## Runtime view (arc42 6, C4 dynamic)

- **Holds:** one scenario: what starts it, the steps between building blocks, and
  what happens when a step fails. A sequence diagram, or a table when the logic
  is a set of cases.
- **Leaves out:** steps inside one block, and scenarios that work the same way as
  one already shown. A few are enough: the main use, a critical outside
  interface, recovery.

## Deployment view (arc42 7, C4 deployment)

- **Holds:** for each kind of environment, a diagram of which node runs each
  container and what sits between them, such as a load balancer.
- **Leaves out:** host names, addresses and sizes. Name the configuration that
  holds them.

## Concept (arc42 8)

- **Holds:** one rule or pattern that several building blocks follow, stated once
  and linked from each of them, such as how errors are reported or who may call
  what.
- **Leaves out:** a rule that only one block follows, which is its invariant.

## Decision record (arc42 9)

One numbered file per decision, with a title that states the choice.

- **Holds:** status (proposed, accepted, or superseded with a link to its
  replacement); context, the forces that made it a real choice; the decision;
  its consequences, good and bad; and each alternative with why it lost.
- **Leaves out:** a choice that is easy to reverse or had no real alternative. Its
  reason goes beside the rule it explains. When a costly choice has no stated
  reason, write no record and name the choice in your reply.
- An accepted record is not rewritten. When the choice changes, write a new one
  and mark the old one superseded.

## Risk (arc42 11)

- **Holds:** what can go wrong, under which conditions and what it costs, linked
  from the rule it weakens. It may link the ticket that tracks it; nothing else
  in the docs links to a ticket.
- **Leaves out:** a defect nobody has accepted, which belongs in the tracker. A
  limit the repository's own docs state openly counts as accepted.

## Glossary (arc42 12)

- **Holds:** a table of terms and what each means here, one meaning per term.
- **Leaves out:** ordinary words, and how anything is implemented.
