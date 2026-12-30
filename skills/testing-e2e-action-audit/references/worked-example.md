# Worked example: four mistakes an audit runs into

The app (a recipe site), its code and its numbers are invented. The four mistakes are real
ones.

## The shape of a result

A feature area with 5 spec files and 40 tests:

| | |
|---|---:|
| Actions when each helper call counts as one | 50 |
| True actions, with the helpers opened | **300** |
| Proposed after consolidation | **200** |
| Saved now | 80 |
| Saved after work in the lower layer | 20 |
| Tests that would pass without the behaviour they name | 8 |
| Behaviours that no layer covers | 5 |

| Spec | Assertions per action |
|---|---:|
| `shoppingList` | **3.5** |
| `recipeSearch` | 1.4 |
| `recipeEditor` | 1.1 |
| `cookingView` | 0.8 |
| `importRecipe` | **0.5** |

Only one spec clears 2.0. It pays for **one** expensive open and then reads everything it can
from that state: the network payload, the headers and every row. The worst one pays for a full
open for each thing that it checks. That contrast is where the rule and the threshold come from,
so derive them again for each suite.

## 1. Helpers hide most of the actions

`openRecipe()` reads as one call. Opened, it is five actions: a refresh click, a fill, an Enter
press, a click on the result and a click on a tab.

The `gotoApp` fixture runs for every test (`auto: true`) and navigates, so **each test pays for a
navigation that nobody wrote in it**.

An audit that skips this step is wrong by a factor, not by a few percent, and every ranking by
"actions saved" comes out in the wrong order.

## 2. The assertion that cannot fail

```ts
expect(headerText).toContain(ingredientCountText);
```

The ingredient count is rendered **inside** the header. A parent's `textContent` always contains
its child's, so this can't fail, whatever the app does.

Nothing in the test's name or shape shows it. It takes opening both components and checking which
one contains the other. Verdict: delete the assertion and keep the one next to it that checks
`count > 1`, because that one can fail.

## 3. The assertion that never runs

Three assertions count paging requests through this route matcher:

```
/\/api\/recipes\/[^/]+\/steps(\?|$)/
```

The page requests `/api/recipes/42/steps/with-photos` whenever a photo setting is on, and the
fixture always turns it on. The matcher ends at `steps`, so it never matches, and the counter
stays at zero.

From the code alone there are two explanations: the test is red today, or some path leaves the
setting off. The right output is **UNVERIFIED**, with the one test run that would settle it. A
guess would be worse than the gap.

It also blocks other work. A second test was going to be deleted because this one was "strictly
stronger". That has to wait until this one works.

## 4. A redundant assertion is not a redundant action

Six tests only assert what the page object already waits for. The obvious call is to delete all
six.

That would lose coverage. One of them is the only test anywhere that goes **from the cooking view
to the shopping list**, and the component test says in a comment that it can't leave the cooking
view. The assertions are worthless, but the *action* is the only coverage of that step.

What to do instead: fold the six into one test that walks through all the views, drop the
assertions that can't fail, and check something at each step that the helper doesn't already
check. The coverage stays, for far fewer actions.

## Gaps matter more than savings

`scaleAmount()` turns "1 cup for 4 people" into "3/4 cup for 3", because plain rounding used to
make it "1 cup". That fix was the reason for the whole pull request, and a search of every test
file for `scaleAmount` finds **nothing**.

Closing the gap costs **no browser action**: call the function and check the result.

Saving a hundred actions is good. A fix that ships without any test is the bigger problem, and
the audit only finds it by asking "covered at neither layer?" as a question of its own.

## What UNVERIFIED is for

- **An either/or that the code can't settle**, such as the route matcher above.
- **Two probes that disagree.** Report the contradiction and the check that resolves it. Don't
  pick a side.
- **A test that may be dead.** Mark it as kept on a condition, and name the condition.

An audit that doesn't allow the answer turns doubt into confident mistakes.
