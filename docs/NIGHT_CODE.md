# Night Code (קוד לילה)

A game for grades 7 to 9, where Sky Riders is too young. The first district, linear functions, is built for the founder to try. No child has tried it yet.

## The idea

A hoverbike in a neon city, and drones that hunt it. Every equation that the learner writes is a laser. The mathematics is not a gate on the way to the game: it is the weapon.

- The field of the game is the plane itself. The bike is always at x = 0, so its height is b, and the tilt of its gun is m
- A step to the right is as long on the screen as a step up, so a slope of 1 looks like one
- The bike also shoots by itself, weakly. A group of drones can be beaten without a line, slowly. One line takes them all at once. The shields of the keeper open only to a line

## Fast riding, unhurried thinking

- A hack brings the world almost to a stop: the rain hangs in the air. It has no clock, and nothing can touch the learner in it. A test waits in it for five minutes
- The shield is lost only by a crash, never by an answer
- A line that misses is fired and seen. Then there is a hint that first says what is already right in it, and the steps between the drones are drawn. The drones stay, and the learner tries again
- The way to the line is explained step by step with the numbers of that line, whenever it is asked for
- When the shield is used up, one short question starts the bike again from the same spot, with a full shield
- "Only the hacks" leaves out the riding. So does a device that asks for less movement

## The first district

| Turn | What is looked for | What helps |
| --- | --- | --- |
| 1 | The height, with the slope given | The line is seen while it is set |
| 2 | The slope, with the height given | The line is seen while it is set |
| 3 | Both, through two drones | Only where the line leaves the bike is seen, from here on |
| 4 | Both, through three drones, going down, past a friend | |
| 5, keeper | A slope with a half | |
| 6, keeper | A line parallel to a given one, through a point | |
| 7, keeper | Going down, past a friend | |

The lasers of the keeper are shown with their equations before they fire. Whoever reads them knows where to go.

## Power

- Three lines that were found without a miss and without help start the turbo: seven seconds in which nothing stops the bike. Close passes fill it too
- Setting the district free adds a part to the bike, a double cannon. It is kept on the device and never taken back

## Code

`mobile/lib/night/`: `hack.dart` (the lines, hints and steps, all made by code), `night.dart` (the rules of the ride), `night_painter.dart`, `night_screen.dart`, `night_book.dart`, `night_door.dart`. Every puzzle has exactly one line that can be set for it, and the tests check it on 400 districts. No server call makes a puzzle, and no model is called. Each line that is found is recorded as practice of `g8-linear-value` or `g8-linear-slope`.

## Next, only after a few learners aged 13 to 15 tried it

Watch whether they hack by choice or only when they must, whether the third turn is too big a step, and whether they ask for another ride.

- More districts, each with a topic that is itself the weapon: signed numbers and equations for grade 7, parabolas as the path of a throw for grade 9, and English as the words that control the drones
- A part of the bike for every district
