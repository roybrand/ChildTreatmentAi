# Sky Riders (רוכבי הרקיע)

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

The rounds on the words of the learner's world have gates only. All 60 mathematics topics that have questions have a picture to move. It is the same picture as in "עדיין לא הבנתי", made by code from the very question.

A word that does not come next shakes its head, and the one that does is lit. In English the sentence is read aloud once it is whole.

**What is recorded:** the same as in practice: whether a round went well without help. Two kinds of rounds are not recorded at all: one whose picture was moved to its end, since it may have shown the answer, and a sentence that was built, since word order is not what the topic asks.

## What makes it a place to run to, and what it will not do

Games such as Fortnite bring children back with a world to move in, things that are theirs, and something new around the corner. They also do it with countdowns, chance, streaks and the fear of missing out. Only the first kind is used here.

- **Nothing hurries.** While something is asked the friend glides and the gates wait, for as long as it takes. The road is free to play on between questions: stars that play a tune, rings, and turns in the air
- **Nothing is counted.** There are no points, and the stars are not added up
- **Nothing is earned.** All boards and trails are open from the first day
- **Nothing is luck.** The three things to build come in a fixed order, and the learner picks
- **Nothing is lost.** The island stays as it was left, for as long as it takes to come back. Nobody is told that they were missed
- **On a calm screen nothing moves.** A gate takes effect at once. Everything can be done by touch, by mouse, or with the arrow keys

## Where it is

- Server: `Learning/PlaySets.cs` (the `sky` game, and `topic`), `Learning/SkyIsland.cs`. `GET /api/children/{id}/play/sky?subject=&topic=`, and `GET` and `PUT /api/children/{id}/sky/island`
- App: `lib/sky/`: `ride.dart` (the flight and its drawing), `rider.dart` (the friend, boards, trails), `gates.dart`, `sky_screen.dart`, `missions_screen.dart`, `island_screen.dart`, `island_art.dart`, `garage.dart`
- The island is kept on the server as numbers: what stands on it, and where. It holds at most 60 things. The choice of a board is kept on the device

## Not yet

- Sub-topics that have no questions of their own are not on the map: mostly word problems, proofs, graphs, circles, prisms and cylinders. Each needs its questions written first
- It has not been tried with a child. Whether the speed between questions pulls a learner away from the question, or back to it, is the first thing to watch
