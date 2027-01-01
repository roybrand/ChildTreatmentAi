# Portal Heroes (גיבורי הפורטל)

An action game: run, jump and fight through a world of enemies, and solve mathematics or English to open the way. Built on 2027-01-01, after the founder found that Sky Riders had no real adventure in it. Sky Riders stays, as the quiet game.

## What happens in a level

1. **The road.** The hero, the learner's own friend from the main page, runs and double-jumps over pits, lands on blobs, throws stars at bats and at thorny things, and finds gems, springs, boxes and one well-hidden star
2. **Three places where the way is shut.** An answer builds a bridge, another frees the friend Nitzotz from a cage, and another gives a super power for a while. From then on Nitzotz flies along
3. **The chase.** The giant of this world runs after the hero over a long stretch
4. **The giant.** It has three shields. Each is broken by an answer, and then the giant is open to stars and jumps
5. **The end.** A clear one: the light is back, what was done, and a choice of another world, this one again, or going back

There are six worlds with six giants, one for each look of the app. Four side quests: 15 blobs, 60 gems, the hidden star, and reaching the giant before Zik, a small robot run by the computer. The topic is chosen from the same map as in Sky Riders, and every sub-topic with questions is on it.

## How it teaches

Six questions in a level, the same ones as in Sky Riders, made and checked by code. The answers hang over the road and are hit with a jump, a star or a touch. Under the question there is always "איך מחשבים את זה?", the same explanation as in the other games. A short example can be seen before the level.

An answer that is not the one turns out to be a blob in disguise. It says what it is, for example "זה 10 ועוד 1", and the others stay. Once the answer is found, the whole solution line is shown while the game goes on.

**What is recorded:** the same as in practice: whether a round went well without help. Nothing about the playing is sent.

## The line between playing and thinking

[SAFETY.md](SAFETY.md) says that nothing is marked wrong, timed or ranked. The rule holds, and the game is built around it:

| The playing | The thinking |
| --- | --- |
| Fast, with enemies, three hearts and a chase | While a question is open, the world moves only when the learner moves. Standing still stops everything: enemies, the race, the giant |
| Points for blobs, gems and the star | A wrong answer costs no heart and no point, and a fast answer gains none |
| A race with a robot, and a record of one's own | The race stops while a question is open. Nobody is told how long an answer took, and it is not measured |
| Hearts can run out | Then a bubble carries the hero back a little way with full hearts. No level is lost and nothing starts over |

- **No other children.** The record is compared only with the learner's own, is kept on the device, and is never sent
- **No streaks, no daily prizes, no chance prizes, nothing to buy, and nobody is called back.** This is the part of games like Fortnite that is left out on purpose. A learner who finds school hard is the one it would hurt most
- **The screen for a break and the one for an emergency** are in the bar all through the level, and opening a break pauses it
- **On a calm screen** there is no running. The questions and the story stay, and answers are buttons

## Controls

Arrows or A and D to run, space, up or W to jump, again in the air for a double jump, X, F or Ctrl to throw a star, Escape or P to pause, Enter to go on from a card. The letters go by their place, so a Hebrew keyboard works. On a phone there are four buttons for the thumbs.

## Where it is

App only, in `lib/quest/`. The server gives it the `sky` sets.

- `level.dart`: makes a level from a number. The same number always makes the same level
- `world.dart`: the rules, in fixed steps of a sixtieth of a second, apart from the screen and from the hands
- `bot.dart`: a player made of code. It tests that every level can be finished, and plays on the card that leads to the game
- `quest_painter.dart`, `quest_screen.dart`, `quest_door.dart`, `quest_book.dart`
- The music is made by code in `widgets/sfx.dart`, with no sound files. There is none yet in the app for phones

## Playing with others, online

Not built. The founder wants it at a later level. What is ready for it: the same number makes the same level for two players, and the rules do not depend on the screen. What has to be settled first:

- SAFETY.md forbids ranking. Playing **together** against a giant fits it as it is. Playing **against** each other needs a decision, and then only on the playing and never on the answers
- Who may meet whom: children must not meet strangers. A code between friends or within a family, approved by a parent, with no chat and no free names
- A server that keeps players in step. There is none

## Not checked

- With a child. The first thing to watch is whether the learner reads the question or tries the answers one by one, since trying costs nothing
- On a real phone: speed, and whether the buttons suit small hands
