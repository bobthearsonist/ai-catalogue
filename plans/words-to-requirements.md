# Turn what a user says into requirements

**Goal:** a skill that turns what a user says, in their own words, into functional
requirements that other agents can work from.

This is a rough idea, not a design.

## Shape

- **In:** goals, corrections and half-formed ideas from a conversation.
- **Out:** a short list of functional requirements that the user can confirm or
  correct.
- Skills that run or hand out work take those requirements as input. They don't
  write them.

## Open questions

- What does a good requirement look like here, and where is it kept?
- When should an agent ask, and when may it infer?
- Does an existing skill already cover enough of this?

## Steps

1. Settle the open questions.
2. Write test cases, then the skill.
