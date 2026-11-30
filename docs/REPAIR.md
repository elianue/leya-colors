# Minimum-change contrast repair

Run `moon run cmd/repair` from the GitHub checkout. The reference handoff has
two independently managed caption tokens and a shared surface token. Both
captions are initially #777777 on white, at 4.478:1. Each token can retain its
current value or use its supplied alternative. Here the surface owner allows
black as an alternative, and the two declared uses require AA normal text.

| Approach | Changed tokens | Contrast at both uses |
| --- | --- | --- |
| Keep the surface white and repair each caption | Both captions to black (2) | 21:1 |
| Plan across all declared uses | Shared surface to black (1) | 4.689:1 |

Zero changes violate both uses. The one-change plan is therefore optimal for
these inputs. For a locked surface, provide no alternatives for that token.
Include every use affected by a change, even uses that already pass. The
planner guarantees contrast only for supplied constraints and colors.

## API and algorithm

`plan_token_repair(tokens, uses, budget)` returns an assignment, changed token
indices and ratios in input order when optimal. Each usage constrains two
token indices, with its own level and text size. Empty alternatives lock a token.
The objective is the number of edited tokens, with ties resolved by token
order then candidate order, current color first.

The planner precomputes compatibility matrices. It tries assignments in
candidate order and prunes branches that exceed the best known objective or
leave a remaining token without a compatible candidate. Exhaustion returns
`SearchLimit` instead of an unproven recommendation. `Infeasible` means no
assignment meets all supplied constraints, and `InvalidInput` identifies inputs
outside the contract. Limits are 12 tokens, 8 alternatives per token, 64 uses
and a candidate-attempt budget from 1 to 1,000,000.

## Contribution and verification

Contrast measurement reuses the existing WCAG implementation. The added
solver makes a joint decision across editable foreground and background
tokens. An application could combine Palette Forge measurements with its
own solver to implement the same objective. The earlier
[Palette Forge comparison](POSITIONING.md) covers the separate shared-text
selection task. The table above compares against local foreground-only repair
under the same reference inputs and does not benchmark Palette Forge.

`repair_test.mbt` compares the solver with exhaustive enumeration across
small constraint graphs and checks locked colors, invalid input and budget
exhaustion. The example is also run by CI. The fixture is illustrative.
The current Mooncakes 0.2.0 release predates this planner.
