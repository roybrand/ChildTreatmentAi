# Sky Riders (רוכבי הרקיע)

## The storm

Built on 2027-01-02, as a first version for the founder to try. They found the flight boring: nothing was at risk, and it was not clear what it was for.

- **The mission is told first:** a storm flew off with a friend in a cage. The cage has a lock for every question. Each answer that is found breaks one, and after the last the friend goes to live on the learner's island
- **Between questions there is a chase** of 7 to 15 seconds. Stones are dodged or jumped over. A lane lights up for more than a second before lightning comes down on it. In every second chase the storm charges a big strike for 11 seconds, and the stars that were picked up are thrown to stop it
- **Five hearts.** Only a crash costs one. With none left the board breaks, and one question, usually with smaller numbers, mends it. It is not recorded, it always ends well, and the chase goes on from the same spot
- **A question freezes the storm.** Nothing moves and nothing counts down while something is asked, explained or read. The next chase begins only when the learner presses the button
- **An answer that is not it never costs a heart.** The storm pulls ahead, and the next chase is a little longer. It waits for the next chase, and does not come before the next try, so the hint stays in sight
- **The clock is only on the flying.** The chase can be paused, and it pauses by itself when a break, another page or another app is opened
- **Another friend each flight,** and never the learner's own. There are six
- **"טיסה רגועה, בלי סופה"** is offered beside it every time, and is the flight as it was before. On a calm screen, and with the calm support on, there is no storm at all
- A player made of code that only looks where to go comes through 360 chases without one crash, so every danger can be avoided. One that does nothing is hit, and still reaches the end

Not built: a danger of its own for every world, hidden roads, a star in a hard place, and mending with a sentence or a picture. What the founder finds in this version comes first.

The code is in `storm.dart`, which knows nothing of questions, and `storm_art.dart`.

The one game that holds every topic. Built on 2027-01-01. The studio, the lab and the arena each belong to one world and can ask only what fits a hand, a glass or a goal, and the topic in them comes by chance. In grade 9 that meant mostly powers. Here the learner chooses the topic.

## What happens

1. **The map.** Every sub-topic of a class that has questions is an island in the sky, in mathematics and in English. The English words of the learner's own world are there for every class. All classes are open. A flag stands where the learner has flown before; it does not say how it went
2. **One example, together.** The same explanation as in the other games, with "עדיין לא הבנתי"
3. **The flight.** The friend rides a board on a road of light. Answers are gates. The right one opens into another world: space, sweets, the sea, snow, a meadow. Another answer turns into a cloud, says what it is, and the rest stay
4. **The island.** After six rounds the learner picks one of three things to build on an island of their own, and places it where they like

## How each round teaches

| Round | In mathematics | In English |
| --- | --- | --- |
| 1 | A picture locks the gates. It is moved until the idea shows, and they open | Gates |
| 2 | Gates | A sentence is built from its words, and its gate lights |
| 3 | Gates | Gates |
| 4 | A picture locks the gates | A sentence |
| 5 | Gates | Gates |
| 6 | Gates | A sentence |

The rounds on the words of the learner's world have gates only. All 92 mathematics topics have a picture to move. It is the same picture as in "עדיין לא הבנתי", made by code from the very question.

A word that does not come next shakes its head, and the one that does is lit. In English the sentence is read aloud once it is whole.

**What is recorded:** the same as in practice: whether a round went well without help. Two kinds of rounds are not recorded at all: one whose picture was moved to its end, since it may have shown the answer, and a sentence that was built, since word order is not what the topic asks.

## What makes it a place to run to, and what it will not do

Games such as Fortnite bring children back with a world to move in, things that are theirs, and something new around the corner. They also do it with countdowns, chance, streaks and the fear of missing out. Only the first kind is used here.

- **Nothing hurries a thought.** The chase after the storm has a clock, and a question never does. While something is asked the friend glides and the gates wait, for as long as it takes. The road is free to play on between questions: stars that play a tune, rings, and turns in the air
- **Nothing is counted for keeps.** There are no points. The stars of a flight are there to be thrown in it
- **Nothing is earned.** All boards and trails are open from the first day
- **Nothing is luck.** The three things to build come in a fixed order, and the learner picks
- **Nothing is lost.** The island stays as it was left, for as long as it takes to come back. Nobody is told that they were missed
- **On a calm screen nothing moves.** A gate takes effect at once. Everything can be done by touch, by mouse, or with the arrow keys

## Where it is

- Server: `Learning/PlaySets.cs` (the `sky` game, and `topic`), `Learning/SkyIsland.cs`. `GET /api/children/{id}/play/sky?subject=&topic=`, and `GET` and `PUT /api/children/{id}/sky/island`
- App: `lib/sky/`: `ride.dart` (the flight and its drawing), `rider.dart` (the friend, boards, trails), `gates.dart`, `sky_screen.dart`, `missions_screen.dart`, `island_screen.dart`, `island_art.dart`, `garage.dart`
- The island is kept on the server as numbers: what stands on it, and where. It holds at most 60 things. The choice of a board is kept on the device

## Not yet

- Proofs are asked by choosing the reason, the next step or the right claim. The learner does not write a proof
- It has not been tried with a child. Whether the speed between questions pulls a learner away from the question, or back to it, is the first thing to watch
