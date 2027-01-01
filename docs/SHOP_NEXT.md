# The shop: what to build next

Status: all three steps were built on 2026-12-29, and days on one topic in mathematics, for every class, on 2026-12-30. Kept for the rules and the map of the code. Written 2026-12-28 for the next Claude session, after the first version of the learner's shop was built. Read this together with [STATUS.md](STATUS.md) (section "The learner's own shop") and [DECISIONS.md](DECISIONS.md) (entry "The learner runs a shop in their world").

The founder's request, in their words: "if its beauty world i want to see a cosmetics store and the kid manages the customer sells, with problems relate to the kids world, more vibes animations that blow the mind, games that attract the child to open the app". The first version answers the core of this. The three steps below are what was recommended next, in order. Build them one at a time, and show the founder after each.

## Rules that hold for everything here

These come from [SAFETY.md](SAFETY.md), [LEARNING_NEEDS.md](LEARNING_NEEDS.md), and earlier decisions. Do not break them to make something more exciting.

- **Code checks all mathematics.** Every number and every answer comes from the question generators in `backend/src/ChildTreatment.Api/Learning/Questions.cs`, through `Curriculum.Make`, and is checked with `POST /api/practice/check`. A shop scene only tells a question's own numbers as a story. Never compute an answer on the client.
- **No model calls** without the founder's approval. The testing budget is $10 a month, $15 at most. Everything below is code only.
- **Nothing is marked wrong, nothing is timed, no points, no streaks.** The till is the story's money for one day: it starts at 0 each day and is never kept, totalled over days, or compared. A customer who gets a wrong number waits.
- **Hebrew that fits anyone.** Customers and staff speak in forms with no gender: "רוצה", "אפשר", "יש לי", past first person ("שילמתי"). Things from the world are "כאלה" with their emoji, because the model wrote their names and their gender is not known. `ShopTests.Customers_speak_in_forms_that_fit_anyone` checks this; extend its list when you add lines.
- **Name the help, never the label.** The supports in `mobile/lib/widgets/supports.dart` must keep working in every new screen: read-aloud (`Support.readAloud`), choosing instead of typing (`question.options`), tools, a calm screen (`MediaQuery.disableAnimations`), and short sets.
- **Motion respects a still screen.** Every animation must land at once when `MediaQuery.of(context).disableAnimations` is true, and repeating loops must stop when `Scene.animate` is false (tests set it to false).
- **The repository is public.** Never put anything from `private/` into a committed file.
- Update [STATUS.md](STATUS.md) and [DECISIONS.md](DECISIONS.md) after each step, as [CLAUDE.md](../CLAUDE.md) asks.

## What is asked, drawn

Since 2027-01-01 a question in the shop, the lab and the days of the nail studio and the team comes with a drawing: a bar in parts, jumps on a number line, groups, a till, a shape to scale. A "?" is on what is looked for, and it turns into the answer once it is found. Code makes it from the numbers of the request.

- The makers are in `Learning/Figures.Stories.cs`. Which request gets which is in `Learning/ShopFigures.cs`, and the lab's are next to each recipe in `LabRecipes.cs`. A new kind of request needs a row there
- None for stories that are acted out, gifts and shots, which have things of their own to look at, or for the code of two numbers, the lab's product of two brackets, and recipes in English
- `StoryFiguresTests.cs` checks them

## Where the shop lives now

| Piece | File |
| --- | --- |
| A day: products, customers, request kinds by grade | `backend/src/ChildTreatment.Api/Learning/Shop.cs` (`Shop.Make`, `Shop.ProductsFor`, the `Requests` table) |
| Endpoint | `GET /api/children/{id}/shop` in `Endpoints/AgentEndpoints.cs`; a finished day is `POST /episode/shop-day/done` (`Episodes.Known`) |
| A day on one topic | `Learning/ShopTopics.cs` (`TopicsFor`, `MakeTopic`, grade 7) and `Learning/ShopTopicsByClass.cs` (the other classes), `GET /shop/topics` and `GET /shop?topic=`, tests in `ShopTopicsTests.cs`. A topic is added as a row in its class |
| What letters stand for | `Learning/ShopMeanings.cs`. A new kind of request with a letter needs a row here, or the tests fail |
| A day with the team | `Learning/TeamDays.cs` (`TeamTopicsFor`, `MakeTeam`, grade 7), `GET /team` and `GET /team/topics`; in the app `ShopScreen(team: true)`, `games/team_stage.dart`, `games/shot_game.dart` |
| Backend tests | `backend/tests/ChildTreatment.Api.Tests/ShopTests.cs`: what a customer says gives exactly the checked answer, grades, till, wording |
| Drawing | `mobile/lib/games/shop_stage.dart`: `ShopStage` (shutter, awning, lights, shelves, door with queue, counter, till, walking people, flights) and `ShopDoorCard` (the card on home) |
| Screen | `mobile/lib/screens/shop_screen.dart`: the day, answers, hints, help conversation, end of day |
| Models and API | `ShopDay`, `ShopCustomer`, `ShopProduct` in `mobile/lib/api/models.dart`; `ApiClient.shop` |
| App tests | `mobile/test/widget_test.dart`: "a day in the shop…" and "choosing instead of typing works at the counter too"; the fake server's `shopDay` |
| Pictures to look at | `mobile/test/look/shop_look_test.dart` |

Animation building blocks are in `mobile/lib/games/motion.dart` (`Flight`, `FlightLayer`, `ArriveAfter`, `Flash`, `WriteOnText`, `CheerBanner`) and `mobile/lib/widgets/scene.dart` (`Scene`, `Bob`, `Character`, `Burst`). Figures are drawn in `mobile/lib/widgets/cartoon.dart` (`Cartoon`, `figureOf`). Sounds are `Sfx` in `mobile/lib/widgets/sfx.dart`.

## Step 1: surprises in the day

**Built on 2026-12-29.** What was built is in [STATUS.md](STATUS.md). In code: `ShopSurprise` and `SurpriseFor` in `Shop.cs`, `surprise`, `part` and `companions` in `ShopStage`, and `_Opening` in `shop_screen.dart`. It differs from the plan below in two ways: the special guest uses `fraction-of-amount` in grades 4 and 5, and does not come in grade 3. The founder asked for step 2 after it was reported.

Each day should feel different. Add one surprise to some days, chosen by code on the server, so a child wants to see what today brings.

- **A VIP customer.** A special guest (a figure with a crown or sunglasses drawn in `cartoon.dart`, a red carpet that rolls out over the floor of the stage, a spotlight) whose request is a two-step question. Use generators with two steps that fit a shop: `percent-change`, `linear-equation`, `ratio-share`.
- **A party order.** A big order told over two or three customers in a row who come together: the first asks how many are needed, the next what it costs, the last how to pack it. Each is its own question and record. The bag on the counter grows into a big box.
- **A delivery.** A courier brings a carton. Unpacking it onto the shelves is a division question (`division-facts`, `fraction-of-amount`). Products fly from the box onto the shelves with `Flight`.

How to build it:

1. Server: add an optional `Surprise` record to `ShopDay` (`Kind`: vip, party, delivery; `Says`: the opening line; the customers that belong to it, marked by index). In `Shop.Make`, pick at most one surprise per day by `random`, never on a learner's first day, and keep the grade rules. Write each line in forms that fit anyone.
2. Tests in `ShopTests`: for every grade and many seeds, a surprise's questions are at or below the grade, what is said gives the checked answer (extend `FromSays` for any new kind), and the wording test covers the new lines.
3. App: a short entrance when the surprise begins (the red carpet, the courier's cart), drawn in `ShopStage`. Land it at once on a still screen. Add the new strings to `mobile/lib/strings.dart`.
4. App test: a fake day with each surprise, played to the end.

## Step 2: decorate the shop with what it builds

**Built on 2026-12-29.** What was built is in [STATUS.md](STATUS.md). In code: `ShopPlaces.cs`, `ShopPlacement`, `placed`, `arranging` and `onSpot` in `ShopStage`, `arrange_shop_screen.dart`, and `shop_spots.dart`. The door spot is over the door, not beside it. The founder asked for step 3 after it was reported.

Today each finished day or episode adds a thing to the learner's place (`EpisodeCompletions`; `MyPlace` in `mobile/lib/widgets/my_place.dart`), and up to six stand on the counter. Let the learner choose where things go, so the shop becomes theirs.

- After a day, the new thing appears with a choice of where to put it: the window, a shelf, the counter, beside the door. Things can be moved later, from a "לסדר את החנות" mode.
- **No money is spent.** Things come only from finished days and episodes, as now. Never let the till buy anything: that would turn it into a score.
- Store the arrangement on the server, per learner: a new entity (for example `ShopPlacement`: `ChildId`, `Thing` index, `Spot`), `IFamilyOwned`, with a migration (`dotnet ef migrations add ShopPlacements -o Data/Migrations --project backend/src/ChildTreatment.Api --no-build` after a build), and include it in the family export in `FamilyEndpoints.cs`.
- Draw the placed things in `ShopStage` at their spots. The shelves keep room for the products the customers ask for.
- Tests: the endpoint keeps only spots that exist and things the learner has; another family cannot read or write it (follow the family isolation tests that already exist).

## Step 3: a mini-game for the last order of the day

**Built on 2026-12-29.** What was built is in [STATUS.md](STATUS.md). In code: `Gifts` in `Shop.cs`, the `wrap` game on the question, and `mobile/lib/games/gift_game.dart`. Grades 3 and 4 use `times-table`, because `rectangle-area` starts in grade 5.

The day ends with a hands-on game, like the balance and towers in episodes (`mobile/lib/games/balance_game.dart`, `towers_game.dart`).

- **Wrapping a gift box.** The learner measures a box on a grid and works out how much paper it needs: the rectangle area (`rectangle-area`) for young learners, the box's surface (`box-surface`) for grade 7. Dragging the paper to cover the faces shows the area being covered; the answer is still typed or chosen, and checked by the server.
- Use the question's own numbers from `Question.Visual` or `Question.Ask.Math`, as `Shop.cs` does now, and add the game's numbers to the request like `Game` on balance questions.
- Keep "show me" in the game, and count using it as being shown (`gotIt: false`), as the balance does.
- App test: the game draws on a 412-pixel-wide phone with no overflow, with large text on (`Support.bigText`).

## The nail studio: a game of making, in a beauty world

Built on 2026-12-31. The first card on the home page when the world is about beauty (`NailStudioScreen.fits`).

- **Drawn in code** in `mobile/lib/games/nail_art.dart`: the hand, 16 colours, 14 magic finishes, 8 patterns, 9 gems, 11 backdrops. An album points into these lists by number, so add to their ends only. The server accepts numbers below 64
- **Pictures** in `mobile/assets/studio/`, with their sources in `CREDITS.md`. Only public domain or CC0, and no recognisable people
- **The questions** are in `Learning/StudioDays.cs`, three for each class from 3 to 9: magic polish, gems, photo corner. Each has its own sum in `StudioTests.cs`
- **The album** is `Learning/NailAlbum.cs`
- **Every nail can be painted with one tap**, not only with the brush, and by a screen reader. With calm on, nothing moves and nothing waits
- **To do the same for another world**, start from what the learner makes with their hands there, not from the questions

## The arena: a game of play and making, for ball games

Built on 2026-12-31. The first card on the home page in a world of ball games (`TeamDoorCard.sporty`), and lower down in every other world.

- **How it plays:** `mobile/lib/screens/arena_screen.dart`. A swipe gives the direction, and a curved swipe bends the ball. A touch on a star or on the hoop shoots too, also through a screen reader. A still screen resolves a shot at once
- **How it is drawn:** `mobile/lib/games/sport_art.dart`. The field is laid out in metres, and the ball turns in three dimensions. The lists of patterns, magics, stadiums and frames may only grow at their ends, because the cards store places in them
- **Pictures** in `mobile/assets/arena/`, with their sources in `CREDITS.md`, and those of the nail studio. The same rules: public domain or CC0, and no recognisable people
- **The questions** are in `Learning/ArenaDays.cs`, three for each class from 3 to 9, each with its own sum in `ArenaTests.cs`
- **The cards** are in `Learning/SportAlbum.cs`: numbers only, the latest 60, part of the family's export and deletion
- **Shared with the studio:** `widgets/studio_parts.dart` and `games/studio_question.dart`

## What is learned in the two games of making

Built on 2026-12-31, after the founder said that the games taught nothing. The answer is given by the playing. See [DECISIONS.md](DECISIONS.md) for the rule that every next game is held to.

- **The sets** are made in `Learning/PlaySets.cs` and served at `/api/children/{id}/play/{arena|studio}?subject=math|english`. A set has an explanation, six rounds on one sub-topic, and three easier rounds. No model is called
- **Mathematics** uses the questions of the class. The arena takes any sub-topic whose text and answers are short enough. The studio takes those whose answer is a whole number from 1 to 5, since that many nails are painted
- **The wrong answers are the known mistakes** (`Slip`), each with its own hint. A number near the answer fills in where there are not enough, with the first step of the solution as its hint
- **English in the arena** is the words of the learner's world, for every class, and grammar from grade 5. **English in the studio** is orders about fingers and colours, longer and harder by class: "except", "between", "Don't paint"
- **Come back:** a sub-topic that did not go well lately is chosen more often, with smaller numbers. Rounds are recorded like any practice question, and one that took help is recorded as such. Orders in English belong to no sub-topic and are not recorded
- **In the app:** `games/play_learning.dart` holds the state, the banner and the explanation for both games
- **Limits:** grades 3 and 4 have one mathematics sub-topic each in the studio. The words are those of the built-in guide until a learner has their own

## The lab of the nail studio

Built on 2026-12-31. See [DECISIONS.md](DECISIONS.md) for why.

- **The way in:** a card on the home page of a beauty world, and from the studio: a button above the hand and the first item on the polish shelf
- **The flow:** what to make, then three times: work out an amount, measure it, choose. Then stir, and see what came out. A set of six rounds makes two things
- **The recipes** are in `Learning/LabRecipes.cs`, by sub-topic, and served as the game `lab` of `/play/{game}`. A round has `pours` (what has to be in the glass), `most` (what the glass holds) and `hint` (for an amount that no known mistake explains). The glass always has room for the mistakes too, so its size gives nothing away
- **English** is recipes to read: "Add two drops of honey, and twice as many drops of mint." They get harder by class, with "Don't add", "half as many" and "the same number". They belong to no sub-topic and are not recorded
- **What was made** is kept in `LabCreations` as four numbers, 60 at most, and is part of the family's export
- **In the app:** `games/lab_art.dart` draws everything, `screens/lab_screen.dart` holds the lab, trying what was made, the shelf, and the door. Colours of the lab stand after the first 16 in `nailColors`, so an album keeps its look
- **Without a finger or without motion:** the glass has buttons and answers to a screen reader, stirring has a button, and with calm on nothing moves by itself
- **Limits:** grade 4 has two sub-topics here. The Hebrew of the recipes and the English were not read by a teacher

## More worlds: only after the trial

The team is the second world, for grade 7 only. The next ones wait for [PLAYTEST.md](PLAYTEST.md). A world is worth building when it asks questions the shop cannot ask honestly, so these are candidates and not a plan:

| World | What it could ask that the shop cannot |
| --- | --- |
| Kitchen | Fractions and ratio in recipes, temperature, time |
| Music and stage | Rhythm as fractions, patterns, seats |
| Animals | Averages and data, food by weight, growth |
| Building and space | Scale, volume, speed and distance |

Each needs its own situations, a closing game of its own, a teacher's reading, and one class first.

## How to check each step

```powershell
# Backend: stop the API first, or the build cannot replace its file.
Get-Process ChildTreatment.Api -ErrorAction SilentlyContinue | Stop-Process -Force
dotnet test --nologo -v q

# App: pub.dev may be unreachable from the work computer, so never fetch packages.
cd mobile
dart analyze lib test
flutter test --no-pub
flutter build web --no-pub          # catches errors only the web compiler sees, in *_web.dart files
```

Look at the result. `mobile/test/look/shop_look_test.dart` draws the shop with the computer's Hebrew and emoji fonts. Add a picture for each new state, then run:

```powershell
$env:LOOK = 1; flutter test --no-pub test/look --update-goldens
```

Open the pictures in `mobile/test/look/goldens/` (not committed) and check them before saying a step is done. Material icons show as squares in these pictures; that is the test font, not the app.

Then run the app for the founder: the API with `dotnet run --project backend/src/ChildTreatment.Api` (the database container is `childtreatmentai-db-1`; start it with `docker start childtreatmentai-db-1` if the API cannot connect), and the app with `flutter run -d edge --no-pub`. Edge has Hebrew voices for read-aloud.

## Line endings

The edit tool sometimes writes CRLF into Dart files. Before replacing text with PowerShell, normalise:

```powershell
Get-ChildItem lib, test -Recurse -Filter *.dart | ForEach-Object { $c=[IO.File]::ReadAllText($_.FullName); if ($c.Contains("`r`n")) { [IO.File]::WriteAllText($_.FullName, $c.Replace("`r`n","`n"), [Text.UTF8Encoding]::new($false)) } }
```

## Report honestly

Say what was seen (the pictures) and what was not (a phone, a child). No teacher or clinician has reviewed the shop's wording or difficulty yet; say so.
