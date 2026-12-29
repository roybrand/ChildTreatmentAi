# Teach-back and social practice

Status: design only. Nothing here is built. Written on 2026-12-27 after the decision recorded in [DECISIONS.md](DECISIONS.md).

## Why

A learner who has failed at school for years is almost always the one being corrected. Two things change that without a conversation about feelings:

- **Being the one who knows.** Explaining a thing to someone else is among the strongest ways to learn it, and it puts a learner who feels weak in the role of the expert.
- **Doing something with another person**, in a structure that cannot go wrong socially: no free text, no strangers, nothing to be laughed at.

Both fit the rules in [SAFETY.md](SAFETY.md): fixed structure, no open conversation, code checks every answer.

## 1. Find the slip (teach-back, first version)

A person of the learner's world, one of the three the world guide already writes, shows a worked solution to a question. One step has a mistake that the person made. The learner's job is to tap the step where it went wrong, and then say what it should be.

**How it is made, with no model in the loop.**

- Each generator that has steps also has a small list of the mistakes learners really make on that kind of question, written by hand: adding the denominators of two fractions, dropping the sign in a subtraction, multiplying the tens and forgetting the ones.
- Code builds the question as it does today, then builds the person's solution from the same numbers with one mistake applied, and records which step it is in.
- The learner taps a step. Code says whether it is the one with the slip. Then the learner is offered the right line as a choice among three, built by code, or types the value for that step.
- The person reacts in a short line chosen from a fixed set: grateful when the slip was found, curious when it was not ("I'm not sure about this one, can we look again?"). It never says the learner was wrong.

**Why a person of the world and not a bot.** The people already exist, have a name and a figure, and ask the questions in practice. The same person making a mistake that the learner fixes turns the usual order round.

**What it needs.**

| Piece | Where |
| --- | --- |
| A list of typical mistakes for each generator, with the step each one changes | `Learning/Slips.cs`, with tests that the mistaken solution reaches a different answer from the right one |
| An endpoint that returns the question and the solution with the slip, and one that checks the tapped step | `Endpoints/AgentEndpoints.cs` |
| A screen that shows the person's solution as tappable lines | `mobile/lib/screens/` |
| The person's reaction lines, in Hebrew, with no gendered form | `Strings` |

**Safety.** No model writes anything the learner reads in this feature. The hand-written mistakes and reaction lines still need a mathematics teacher's review, and the Hebrew a reader's.

## 2. Practice with a parent or sibling

One screen, two people. The learner is the one who answers, and the other person plays the part of the customer in the learner's world, and holds the phone's other role: asking, not coaching. The app gives them a card with the question and the one line they may say when the learner is stuck.

No account for the second person, no data about them, and nothing sent anywhere. It is the lightest social feature and needs no new safety design.

## 3. Games between children

Out of scope until the design in [PRODUCT.md](PRODUCT.md) exists: who can meet whom, what a parent sees and approves, how a message is checked, and what Israeli law requires for minors. A version with no free text, only choices and set reactions, and only between children whose parents have both approved each other by name, is the least that could be considered.

## Open questions

- Which mistakes to start with. The most useful first set is probably the ones in fractions and signed numbers, where grade 5 to 8 learners most often go wrong.
- Whether tapping the wrong step should show the right one at once, or offer one more try first.
- Whether a mathematics teacher or a parent can add a slip they see their child make.
