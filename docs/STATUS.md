# Status

Last updated: 2027-01-02

## Phase

The product is now a tutor. Decided by the founder on 2026-10-03; see [DECISIONS.md](DECISIONS.md) and [PRODUCT.md](PRODUCT.md).

What is switched on: the learner's profile interview, the first lesson (fractions with the Mixer game, set by the Tutor in the learner's world), and the emergency screen. The app opens on the lessons.

What is switched off: the family coaching module (Parent Coach, accommodation map, daily log, weekly summary). It is built, tested, and kept behind the `Features:FamilyCoaching` setting. Everything below under "Done" that concerns coaching describes that module.

Changed with the switch, on 2026-10-03, with no model calls:

- The profile holds what the learner loves, what is hard in learning, and what helps. The sections about anxiety, diagnoses, and the family are not in use, and the server refuses items for them
- A new interview prompt, `learner-profile/v1`, with its own scenario set of 11 and scoring guide. It writes down the practical learning need and never a diagnosis. **It has not been run against the model at all**
- The app shows two tabs, lessons and profile. Its name, consent text, and wording are rewritten for a tutor. The name "ללמוד בדרך שלי" is a working name
- 77 backend tests and 22 app tests pass

Changed on 2026-10-04 after the founder played the lesson, with no model calls:

- An empty part of the container looked the same as a part filled with white, so a container that was not full looked finished. The inside of the container is now grey, the built-in world mixes red and yellow, and the message says how many parts are missing
- The goal of the game read as "the same amount of colour". It now says to fill the container until the two colour circles match
- The lesson takes its look from the world: the Tutor also gives a symbol for the place, a face for whoever asks, the kind of container, and what that person says when the mix matches. The request is shown as that person's speech, and the screen is tinted with the two colours of the mix
- A lesson first opened before the profile had any interests is set in the learner's world the next time it is opened, and a button on the lesson screen asks the Tutor for another world
- A container with more parts is now drawn bigger, with every part the same size. Before, the "big bottle" was the same height cut into thinner parts, which contradicted the story. Wording that said "the same amount" now says "the same part of the whole"
- The lessons page asks for one interest when the profile has none, and a lesson restarts from its first step when its world changes
- Every step with a solution has a "להראות לי איך" button. It walks through the solution in five small animated pictures, with every number worked out by code from the step. The learner leaves it with "הבנתי, רוצה לנסות", which leaves the work to them, or "להמשיך הלאה", which fills the step in. Neither is marked
- **These changes to the Tutor's prompt have not been run against the model**

Curriculum and practice, built on 2026-10-04 with no model calls:

- The Ministry of Education's mathematics curriculum for grades 7 to 9 is in `curriculum/math-il.json`: 31 topics with their teaching hours and order, and 72 sub-topics. The topics and hours were read from the Ministry's document; tests check that each grade adds up to 150 hours and to the Ministry's split by domain
- 42 of the 72 sub-topics have a question generator: code that makes a question, its exact answer, and the steps of its solution. The 30 without are mostly word problems, proofs, constructions, and questions that need a graph or a drawing
- The app has a practice screen: grade, topic, sub-topic, then a set of five questions. An answer can be typed as a whole number, a fraction, or a decimal. Nothing is marked wrong, and the solution can be shown step by step at any time
- 95 backend tests and 24 app tests pass

Redesign on 2026-10-04, after the founder called the app a mess, with no model calls:

- **Welcome page.** The app opens on the learner's own world: its symbol and name, a greeting by name, the world's colours as the background, and its symbols drifting behind the page. Two large doors lead to the lesson and to the topic map
- **Topic map.** Three tabs: home, topics, profile. The topics page has the grade as three large buttons, then each area of mathematics with its topics as cards, and each topic's sub-topics as buttons in plain view. A sub-topic without questions is shown and marked as coming
- **Questions as scenes.** A question is asked by the character from the learner's world, on a dark stage in the world's colours, and the character answers when the answer fits. Nine kinds of question are told as stories from the world, using the place and the things sold there: prices, discounts, orders, shelves, a sign, a delivery box. The other 33 are still plain mathematics inside the same scene
- **The home page is a tree by class.** Changed on 2026-10-04 after the founder said the main page should not lead with one lesson. The page opens on the learner's own class, worked out from their age, then the subject, then the subject's areas, topics, and sub-topics. Each sub-topic shows what it has: a lesson, practice, or "בקרוב". The Mixer lesson now sits on the sub-topic it teaches, equal fractions, in grades 5 and 6. Mathematics is the only subject with content; English and science are shown as coming. The tabs are home and profile
- Grades 5 and 6 were added with topic names only, from the Ministry's overview page. Their hours and sub-topics were not read from the Ministry's per-grade documents, so their sub-topic titles are ours. The file says so
- The learner's class is not stored. It is taken as age minus six, which is wrong for a child who is a year ahead or behind. (Changed on 2026-12-30: it follows the school year and can be corrected)
- **Pictures of a solution.** Asked for by the founder on 2026-10-04: a solution should be seen, not only read. A question can now carry a picture, described by the server as numbers worked out with the answer and drawn by the app in the world's colours. Two exist. Sharing in a ratio is drawn as two shelves, with everything laid out in equal groups so the ratio is the number of groups on each shelf; the things are small bottles where the world's container is a bottle. A percentage is drawn as a hundred squares with the percent filled. The pieces arrive one after another. The other 41 kinds of question have no picture yet
- **When a learner does not get it.** The founder could not follow the first explanation of sharing in a ratio: "equal parts" meant nothing. It is now told as dealing out in rounds, in words and in the picture: each round puts a few on the first shelf and a few on the second, and the rounds are counted. A question can also carry a second explanation, told another way and more slowly. It is one tap away after the first, and it ends by saying that moving on is fine. Only sharing in a ratio has a second explanation so far
- **An easier question after a miss.** A question the learner did not get on their own, meaning the answer did not fit or the solution was shown, is followed by one of the same kind with smaller numbers, and says so. Every kind of question has an easy form: each range a generator draws from is narrowed to its small end. An easy question is not followed by another
- **What did not land is remembered.** Each question's outcome is stored: the sub-topic, and whether the learner got it on their own. No question and no answer is kept. A sub-topic is marked "לחזור לזה" when fewer than two of its latest three questions went well, and "הולך טוב" otherwise. The home page lists every sub-topic to come back to, from all classes, above the tree. The marks are words, never scores
- **The parent's view.** A third tab, "להורים", shows how practice is going: questions tried in the last seven days, how many were solved without seeing the solution, and how many sub-topics were practised; the sub-topics worth returning to, with the rule in plain words; and every sub-topic practised, with its counts and the date it was last practised. It reports facts and gives no grade. It is not locked: with one sign-in for parent and learner, the learner can open it too
- **A wide world, and real situations.** The founder found a nail polish studio narrow and the shelves question artificial. The Tutor's prompt, now `tutor/v2`, is told to choose the whole world a learner's interest belongs to, beauty and not nail polish, and to give four or five different things sold there. Each story question picks one of them by its own numbers, so questions vary across the world. Sharing in a ratio is now asked as a delivery of two products, or as one product ordered in two kinds by what customers buy, and its second explanation is a different example from the work itself: two workers sharing tips by hours worked. A world written by the earlier prompt is rebuilt once, the next time it is read. **`tutor/v2` has not been run against the model at all**
- **English, as a second subject.** Added on 2026-10-05 at the founder's request, with no model calls. `curriculum/english-il.json` holds grammar for grades 5 to 9, from the tables of grammatical structures in the Ministry's English Curriculum 2020. 25 of its 28 sub-topics have questions: a sentence with a gap and two or three words to choose from, with the rule explained in Hebrew and the full sentence shown. The sentences are put together by code from word lists whose forms are written out by hand. On the home page the subject is chosen between mathematics and English, and each opens on the learner's own class
- **Limits of English.** (Before 2027-01-02. See the section on that day for what English holds now.) Grammar and first words only: no reading, listening, speaking, or writing, which are most of what the curriculum asks for. The grammar questions are not set in the learner's world and have no pictures, no second explanation, and no easier form. The split of the elementary structures between grades 5 and 6 is ours. The sentences and the Hebrew rules were written by Claude and have not been read by an English teacher
- **English from the learner's world, in widening circles.** Asked for by the founder on 2026-10-05: English from the learner's world but not only from it, widening as they grow comfortable. A new prompt, `world-guide/v1`, writes eighteen English words for a learner in three circles of six: the heart of their world, what is around it, and everyday life. Each word has its Hebrew meaning, a picture, and one short sentence. Code checks the output (plain English, a distinct picture and meaning for each word of a circle, the sentence holding its word exactly once), the Safety Guard reviews it, and the built-in guide is used when either fails. Questions on the words are made and checked by code: a picture to name, a word to translate, a sentence with a gap. Under English, above the grammar, the home page shows the three circles. The first is open. The next opens when eight words of a circle were got without help and the latest ones are going well, and a circle that was played in never closes. A circle that is not open is shown with the words "ייפתח כשהמילים של המעגל הקודם ירגישו מוכרות. אין מה למהר", with no lock and no count. When a circle opens during a game, the person asking says so at the end
- **People of the world.** The same prompt writes three named people who live in the learner's world, for example a regular customer and a delivery person. They take turns asking the questions, in mathematics and in English, with their name and role under the figure. Each gets a different figure of the fixed cast, with hair to match where their symbol says woman or man
- **Something new each day.** The home page is greeted by a different person of the world each day, saying a different line, with a word of the day from the open circles: its picture, the English, the Hebrew, and its sentence. Nothing is counted, there are no streaks, and a missed day costs nothing
- **Limits of this.** `world-guide/v1` **has never been run against the model**, has no scenario set, and the evaluation tool does not know it, so the rule in CLAUDE.md about evaluating a changed prompt is not yet met for it. The first visit of a learner with interests on file makes one more model call and one review, about 3 cents on the testing models, and the home page shows the people and words only when it returns. The words game has no easier question after a miss and no sound, so a learner never hears a word. The grammar questions are still not set in the learner's world. The people only ask and greet with lines written by hand; they do not have a story
- **A fixed cast of cartoon figures.** Founder's choice on 2026-10-04: start with a fixed set and decide about generated images later. Eight figures are drawn in code as vector faces, so there are no image files. Each blinks, and its face changes between asking and pleased. A world always gets the same figure, chosen from the world's name. The figure greets the learner on the welcome page, asks the questions, and makes the request in the lesson
- **Limits of the cast.** The figures are faces and shoulders only, with two expressions. They do not fit a world: a nail studio and a football pitch can get the same figure. Full-body characters, scenes, and figures that belong to a world need an illustrator or generated images. The backdrop symbols are still emoji
- The Tutor's world now also carries a greeting, the things sold in the world, and its symbols. **This addition to the Tutor's prompt has not been run against the model.** A world written before this is rebuilt the next time it is read, which is one more Tutor call
- Not done: questions set in the learner's world, a record of what each learner has practised or mastered, and grades 1 to 6 and 10 to 12
- The Hebrew of the questions and solutions was written by Claude and has not been read by a mathematics teacher
- Not done: real pictures. The faces and symbols are emoji. Drawn or generated artwork for each world is a separate piece of work

## Built on 2027-01-02: several kinds of question for every topic, and explanations step by step

Asked for by the founder, who found the explanations vague and the questions dull and basic. No model calls.

- **Mathematics, grades 3 to 9.** There are now 119 sub-topics, 27 of them new, all in grades 3 to 6: numbers to 10,000 and beyond, long division, divisibility and primes, first fractions, angles, kinds of triangle, symmetry, time, data, quadrilaterals, areas, operations with decimals, the circle, solids, units, word problems. Every sub-topic has at least two kinds of question, 396 kinds in all where there were 92. The added kinds ask for a missing number, work backwards, tell a story of two steps, estimate, find the slip in a solution, or ask whether a claim is true. They are in `Learning/MoreQuestions*.cs`
- **Where they appear.** A set for practice opens with the plain kind and then mixes the others. Sky Riders and the arena draw from all of them. The gap finder still asks only the plain kind, since its results are compared
- **Sources.** The topics of grades 3 to 6 were checked against the Ministry's documents for each grade; see `primary_source` in `curriculum/math-il.json`. The questions are our own and none is taken from a textbook
- **Explanations.** About 30 solutions were rewritten in small steps that also say why. In a construction each step has its own drawing, and the sentence that holds the answer waits for the last step. A test checks every sum in every solution
- **Help for the added kinds** is another example solved step by step, and then a similar question. They have no picture to move and few have a drawing, which the plain kinds do have
- **Also:** pages that scroll show a scroll bar, and the topic list shows each game that a topic can be played in
- **Not done:** grades 1, 2 and 10 to 12 have nothing
- **English, grades 4 to 9.** There are now 114 sub-topics where there were 28, and grade 4 is new. The files are `MoreQuestions.English*.cs`
  - Grammar: 55 sub-topics. 27 of them are new, from the Ministry's tables and can-do statements. Each has at least two kinds of question, most of them three or four: fill in, judge a sentence, say a Hebrew sentence in English, answer, find the question, and tell what a sentence says
  - Vocabulary: 24 groups with 214 words, each word with its meaning, its own sentence, and its spelling. Most of the words are in the Ministry's word lists, and the groups are a small selection of them
  - Reading: 11 sub-topics with 44 short texts, four for each, and five questions on each, one after another. Every answer quotes the line that holds it. Texts are read in practice only, and not in the games
  - Every wrong answer has a hint. In practice, an English question now has the help button too: another example, and a similar question
  - **Listening, the same day.** Each class has two sub-topics, 12 in all. One is single sentences: a word told from one that sounds like it, a number, an hour, a price or a date, what the sentence says, and what to answer. The other is conversations and announcements, two for each class with five questions on each. The words are ours (`MoreQuestions.English.Listening.cs`), and the voice is the device's own, so nothing is recorded and no model is called. The learner listens as many times as wanted, at the usual pace or slowly, and can see the words at any time. A conversation has two voices. On a device with no English voice the words are written and the page says why. It is for practice and not in the games. **Seen:** pictures of the screens; in Edge, a check that the sentences reach two English voices in order. **Not heard by anyone yet**, and not tried on a phone
  - **Writing, the same day.** Each class has two sub-topics, 12 in all. One is words and sentences: putting a sentence together from its words, with one to three that are not needed; writing a word of the class from its meaning or by ear, from its letters in grades 4 and 5 and typed from grade 6; and choosing the sentence whose capital letters and signs are as they should be. The other is a message of five sentences, four for each class, which grows on the page. An answer that does not fit yet is met with how far it does fit. Code checks it all (`MoreQuestions.English.Writing.cs`). A learner who chose to choose and not to type gets the letters in every class. It is for practice and not in the games. **Limits:** only the orders we listed are taken, so a correct sentence we did not think of is met as not fitting yet. The parts of a sentence with if, when, while or although can come in either order, and so can please. Twenty sentences and four messages for each class. **Seen:** pictures of the screens. **Not checked:** an English teacher, a child, a phone's keyboard
  - A question missed in the middle of a text is no longer followed by one about another text, and an English question is no longer announced as having smaller numbers
  - **More questions, the same day.** 27 grammar sub-topics got one or two added kinds each. Most are put together by code from short lists, so a sub-topic that had 9 to 16 different questions now has between 20 and several hundred. They are in `MoreQuestions.English.Made.cs`, and the added texts in `MoreQuestions.English.Texts.cs`
  - **Limits:** four grammar sub-topics whose questions are written by hand still have only about 20 to 25 different questions (greetings, connectors, if and when, adverbs), and a reading sub-topic has four texts, so they repeat after several sets. No speaking, and no free writing. The games ask only the questions with short answers. **Not checked:** an English teacher, a child
  - **For an English teacher to read, the same day.** A document in Hebrew with the grade 7 content: every question written by hand, three examples of each kind that is put together by code, the vocabulary, the texts, the listening and the writing, each with a number and room for a note, and five open questions. It is made from the app's own data and kept outside the repository. Not read by a teacher yet. While it was made, two questions were found where a wrong answer was also right (before and after dinner, when and before I saw you), two where it was also a fair reply, and one with an unnatural phrase. All five are corrected
  - **Every class read for a second right answer, the same day.** The handwritten English questions of grades 4 to 9, the sentences of all the words, and samples of the questions put together by code were read by Claude for wrong answers that are also right. 56 lines were corrected, 45 of them sentences for words: the wrong answers for a word are picked from its whole group, so its sentence has to rule out all the others. Six sentences for writing take one more order. Read by Claude only, not by a teacher
- 2,674 backend tests and 228 app tests pass
- **Not checked:** no mathematics teacher has read the questions, the Hebrew, or the split into sub-topics, and no child has tried them

## Built on 2027-01-01: Portal Heroes, and questions for every topic

With no model calls. See [PORTAL_HEROES.md](PORTAL_HEROES.md) and the two entries in [DECISIONS.md](DECISIONS.md).

- **Portal Heroes**, an action game in the spirit of Mario, is the first card on the games page: enemies, a chase, a giant with three shields, side quests, a robot to race, music, and six worlds. Six questions in each level open the way. The learner can choose the topic on the map
- **Three missions in every level**, added after the founder played it: thieves, chests, and a torn solution or sentence to mend. They are made from the same questions, for all 120 sub-topics. Answers can be chosen with the keys 1, 2 and 3
- **A drawing with every question about a shape**, and with many about numbers, in the game, in Sky Riders, in practice, and in the football and nail rounds. It is to scale, with a "?" on what is looked for, which turns into the answer. Then the solution plays
- **Drawings in the shop, the lab and the days of the nail studio and the team** too, except stories that are acted out, gifts and shots
- **A question fills the hearts:** asked for by the founder. With no hearts left the world stops, one question fills all three, and the hero goes on from the same spot. Help fills them too
- **The answer is what is made:** at the first gate the learner builds a bridge as long as the answer. Where an angle is asked they turn a cannon of light to it, and for a fraction, a decimal or a percent of something they fill a tank, at any gate. The giant's shields work this way too, and a plain number there is how far a star is thrown. What is not it is seen to miss, and is mended. Raised by the founder: the playing and the questions had little to do with each other. Numbers under zero and English still hang answers. Not tried with a child
- **The light that comes back:** a level begins grey, and every gate and mission brings back colour, flowers, butterflies, birds and a rainbow. Every solved question also adds a light to "my kingdom", which is kept on the device. Not tried with a child
- Fixed: on phones and on windows that are nearly square, a question with a drawing pushed the help button out of sight. Found by the founder. The two questions on proof by contradiction were rewritten, since they could not be understood
- Fixed: in small drawings the numbers and the "?" covered the shape and each other. Each now finds the nearest free place, and a drawing opens large with a touch. Found by the founder. Seven geometry questions say in plain words what was only a term, such as the midsegment
- Fixed: a star that finished the giant while its own shots were in the air froze the level
- **The 35 sub-topics that had no questions have them now.** All 120 are in practice and in both games
- Checked: a player made of code finished 60 different levels. A mathematics level and an English level were played to the end in a browser with real key presses, at about 60 frames a second. 530 backend tests and the app's tests pass
- **Not checked:** with a child, or on a real phone. No teacher has read the new questions. There is no music in the app for phones
- **Built, steps 1 to 5 of 6:** the mission of the bridge that collapsed, from a card of its own on the games page. The plan is in [BRIDGE_MISSION.md](BRIDGE_MISSION.md). Code in `mobile/lib/mission/`, tests in `mobile/test/mission_test.dart`. **Next:** the founder plays it from beginning to end. Then the last question and the parent's card. No child, teacher or real phone has tried it
- **The storm in Sky Riders**, a first version for the founder to try: a friend to save, a chase with stones and lightning between the questions, five hearts, and a question that mends the board. The calm flight is still offered. See [SKY_RIDERS.md](SKY_RIDERS.md). No child has tried it
- **Night Code (קוד לילה)**, the first district of a new game for grades 7 to 9, for the founder to try: a ride through a city at night, and a laser that is aimed by writing a linear function. Four groups of drones and a keeper with three shields. See [NIGHT_CODE.md](NIGHT_CODE.md). No child has tried it
- **English words are asked inside a sentence** to complete, and never alone, in the games and in practice, since 2027-01-02
- **An answer can be written wherever it is made**, with the keyboard or by touch, since 2027-01-02: fractions, lengths, angles, decimals, percents and throws. The founder knew the answer and could not give it with the blocks. No child has tried it
- Next, if wanted: playing online with others. What has to be settled first is in PORTAL_HEROES.md

## Built on 2027-01-01: Sky Riders, a game for every topic

With no model calls. See [SKY_RIDERS.md](SKY_RIDERS.md) and the entry in [DECISIONS.md](DECISIONS.md).

- A flight on a board through gates of light, on a topic the learner chooses from a map: all 85 sub-topics that have questions (60 in mathematics, 25 in English) and the words of the learner's world. It is the first card on the games page, and every sub-topic with questions has a button that flies to it
- In mathematics a picture is moved to open two of the six gates. In English three sentences are built from their words
- After a flight something is built on the learner's own island, which is kept on the server as numbers and comes with the parent's export and deletion
- The studio, the lab and the arena have a button for another topic
- Checked: every one of the 86 sets was made by a real server with a temporary database, and the game was played in a browser at about 60 frames a second. 428 backend tests and the app's tests pass
- **Not checked:** with a child, or on a real phone. The topics without questions are not in the game

## Built on 2027-01-01: a new main page

Asked for by the founder. Decision and reasons in [DECISIONS.md](DECISIONS.md). No model calls. Code in `mobile/lib/home/`.

- **The tree of classes** (`class_tree.dart`): grades 3 to 9, opened on the learner's own class, with a friend that jumps from class to class and says something when it is touched
- **Three doors** (`home_hub.dart`): mathematics, English and the games, each a page of its own. English begins in grade 4 (grade 5 until 2027-01-02); in a lower class its door says so and opens on its first class
- **Six looks** (`look.dart`, `landscape.dart`, `mascot.dart`): kept on the device
- The figures no longer blink on a calm screen
- All app tests pass, and the page was clicked through in a real browser with made-up data
- **Not checked:** a child, a phone, and a slower computer, where a whole moving page may be heavy. The pages for signing in, the profile and the parent took only the new colours and headings

## Built on 2026-12-28: the first episode, math as games with the hands

Asked for by the founder: the questions were dull and nothing pulled a learner away from their phone. Decision and reasons in [DECISIONS.md](DECISIONS.md). No model calls. 130 backend tests and 39 app tests pass. The episode endpoints were also checked on the real server with a throwaway family, which was then deleted.

- **The episode "a big order".** It is opened from a card at the top of home, has three steps, and takes about four minutes. It is made by code in `Learning/Episodes.cs`, from the easy questions of the generators and the learner's world, with no model call. Each answer is checked through `/api/practice/check` and recorded like any practice question. Using "show me" records the step as not got on its own
- **The balance** (`games/balance_game.dart`): the equation a·x + b = c on two pans. The learner takes single things off, and taking from one side only tips the pans. They then deal the rest into one group per box, round by round, and choose how many are in a box. The equation under the pans changes with every move
- **The towers** (`games/towers_game.dart`): one tower per day, with blocks lifted and put down by tap or click until every tower is the same height. That height is the mean, sent to the server and checked there
- **The notebook**: a new equation of the same kind, written as in class, with a button to see it on the balance
- **My place** (`widgets/my_place.dart`): shelves that gain one thing for each episode finished, first from the world's own symbols. It only grows. Finished episodes are stored in a new table, `EpisodeCompletions` (migration `Episodes`), and are part of the family's export and delete
- **Sound and feel** (`widgets/sfx.dart`): soft tones made in the browser, and the system click and a light buzz on a phone. No sound is ever made for a miss. A button in the episode's bar switches sound off, but the choice is not kept between visits. Motion is still when the device asks for less
- **Limits.**
  - **One episode.** Only "a big order" exists, and its sub-topics are fixed: grade 7 equations and grade 6 mean, with easy numbers. It does not yet follow the learner's own class
  - **Art.** The art is still drawn in code and emoji. The figures, the boxes, and the room need an illustrator or generated images to look like the mock
  - **Reviews.** The Hebrew of the episode was written by Claude and has not been read by a teacher. The balance and the towers have not been tried by a child
  - **Phone feel.** Sound and buzz on a phone are untested, because no phone could be connected
- **After the founder played it, the same day.**
  - **Brighter.** The episode and the practice questions are on a bright page in the world's colours. The dark stage tired the eyes
  - **"Show me" plays the moves one at a time.** The balance takes one thing off each side in turn, so the pans tip and level again. It then deals the rest round by round and lights the box and the group to count. The towers move one block at a time from the tallest to the shortest. A numbered list names each step as it is played, and the learner can stop and carry on alone. Practice solutions come one step at a time, each numbered, with "הצעד הבא", and the answer comes after the last step
  - **One thing, from story to game.** The founder saw a beauty world asking about beauty while the game moved bricks. An episode is now about one thing of the learner's world: a word from the heart of the guide, with its picture, such as 💄 שפתון. Every single thing on the balance and on the towers is drawn as that picture, the boxes carry it on their label, and a label under the question says what one picture stands for. The guide is only read, never written, for this, so an episode makes no model call. When the guide does not belong to the world, the world's first symbol is used with the name "מוצר"
  - **An answer at any time.** The founder found no way to answer: the numbers to choose from appeared only after the balance was played to the end. They are now shown from the start, under "you can answer now, or use the balance", on the balance and on the towers alike. A right number on the towers levels them to show why. A number that does not fit says "not yet" and points to the game. Before the first move, a hand bobs over a pan to show that it can be pressed. With no name for the episode's thing, the sentences leave it out, instead of saying "יחידות של מוצר"
  - **The question stays, and the games move.** Asked for by the founder: the question disappeared once answered, and the games felt static. The question now stays in place in episodes and practice, with the cheer in a bubble of its own below. On the balance, a thing taken off flies away with a "−1", things dealt fly one by one from the heap into their groups, the equation lights up each time it changes, and when the answer fits the boxes open one after another and what was inside rises out. On the towers, a thing moved flies in an arc from one day to another, the held thing bobs, and choosing the right number levels the days before the learner's eyes, then a dashed line labelled "ממוצע" draws across all of them while the sum is written out. Practice solutions write each line out as it appears. With less motion asked for by the device, everything lands at once. The flying and opening are not covered by tests beyond their end states, and have not been seen in a browser by Claude
  - **People who belong, and solutions as a conversation.** The founder saw "נועם, הצייר של הסדנה" ask a grade 9 algebra question in a beauty world. Two causes, both fixed. The built-in people of the paint workshop are no longer shown in any other world (`WorldGuide.PeopleFor`), so the world's own figure asks instead. A person's role is said only when the question is a situation in the world, which the server now marks with `Story`; a bare expression is asked by name only. "להראות לי איך" now tells the solution as a conversation between two people of the world: one asks "how do we start?", "and why that?", the other answers with the steps code worked out, each written out on a board, and the first asks for the next step at the learner's pace. The curious lines are fixed and fit a boy and a girl. `(x + a)²` and `a·(x + b)` now have pictures: a square cut into x², two rectangles, and a², and a rectangle cut in two, pieces arriving one by one and the pieces that make the answer glowing. Their steps were rewritten to start from the area. Every other kind of question gets the conversation without a picture yet
  - **Supports for learners who learn differently.** Asked for by the founder. "איך נוח לי ללמוד", from a new button in the top bar, first had six switches: read everything aloud, large and spaced text, a calm screen, short sets of three, choosing from three numbers instead of typing, and a pause after every three questions. They are saved on the server with the learner (`ChildProfile.Supports`, migration `LearnerSupports`), shown in the family export, and applied at once on every page of every tab. Every numeric question now carries three answers to choose from, made by code beside the right one. Each support is named for the help and never for a difficulty; tests check that no name is a condition. App tests cover choosing, saving, short sets, choosing answers, the calm screen, breaks, and large text on a phone. The plan for the next levels is [LEARNING_NEEDS.md](LEARNING_NEEDS.md). Not reviewed by a special education teacher
  - **The learner's own shop.** Asked for by the founder: in a beauty world, a cosmetics shop the child runs, with customers and problems from that world. "לפתוח את {the world}" is now the first card on home, with the awning and customers waiting at the door. In the shop:
    - The shutter rolls up on a shop drawn in code in the world's colours: a striped awning with twinkling lights, the shop's sign, shelves of the world's own things (the heart words of the guide, or its symbols), a door with the queue behind its glass, and a counter with a till
    - Five people come in one at a time, walking in through the door. Each asks for something to work out: what three of a thing cost, what is left on a gift card, how to pack an order into equal bags, the price after a discount, the price of one from what was paid. Sometimes someone of the shop comes from the back with a question of the shop itself: how much has sold, the mean of the week
    - Every request is a curriculum question at the learner's grade (from their age), made by the same generators as practice and checked by code, so the mistake hints, the records, review, and the parent's page all include it. The first customer is an easy warm-up
    - Worked out: the things fly from the shelf into the bag, coins fly into the till, the till counts up, and the customer leaves happy. Not yet: the customer waits ("יש זמן"), with the hint for a known mistake. "איך מחשבים את זה?" opens the two-person conversation, with the customer asking
    - At the end of the day the lights stay on and the moon is in the door, the till says what came in that day, and the learner's place gains something. The till is the story's money: it is not kept or compared, and the next day starts at 0
    - No model call. Backend tests check, for every grade and 60 days each, that the numbers each customer says give exactly the answer code checks, that nothing is above the learner's grade, that the till takes what was paid, and that customers speak in forms that fit anyone. App tests play a whole day, with a hint, help, and choosing answers
    - **Seen:** `mobile/test/look` draws the shop with this computer's Hebrew and emoji fonts into pictures (`$env:LOOK = 1; flutter test --no-pub test/look --update-goldens`). Claude looked at them; the pictures are not committed. It has not been seen on a phone or by a child
  - **Surprises in the shop's day.** Step 1 of [SHOP_NEXT.md](SHOP_NEXT.md), built on 2026-12-29 with no model calls. Once a learner has finished a first day in the shop, about half of the days bring one surprise, chosen by the server. The day still has five customers
    - A special guest, with a crown and sunglasses, in a spotlight, with a red carpet rolling out along the floor. The request takes two steps. It starts at grade 4, because grade 3 has no two-step question that fits
    - A party order in three parts, by three people who come together: how many are needed, what it costs, how to pack it. The bag grows into a box and then a wrapped gift. The three parts are separate questions with their own numbers
    - A delivery: a courier with a hand cart and a carton, and empty places on the shelves that fill as the things fly out of the carton
    - Until it begins, a surprise shows only as ✨ in the row of customers
    - The explanation for a fraction of an amount spoke of children in a class, also when the question was about the shop. It now speaks of groups
    - 181 backend tests and 67 app tests pass, and the web build works. **Seen:** Claude looked at pictures of each surprise. It has not been seen on a phone or by a child, and no teacher or clinician has reviewed its wording or difficulty
  - **Decorating the shop.** Step 2 of [SHOP_NEXT.md](SHOP_NEXT.md), built on 2026-12-29 with no model calls. The learner chooses where the things from finished days and episodes stand
    - At the end of a day, "איפה לשים?" offers four spots: in the window (3 things), over the door (3), at the end of a shelf (2), on the counter (4). A full spot says so
    - "לסדר את החנות" opens a page to move anything, with buttons or by touching the place in the picture. It is offered between customers and at the end of the day, never while someone waits. A thing can be put away in the cupboard and taken out again
    - A thing nobody placed takes the first free spot, so shops from before this change are not empty. When all is full it waits in the cupboard
    - Stored per learner in `ShopPlacement` (migration `ShopPlacements`), served by `GET` and `PUT /api/children/{id}/shop/places`, and included in the family export. The till has no part in it
    - 186 backend tests and 69 app tests pass, and the web build works. The real API was run against a temporary Postgres database: the migration, moving things, the export, and refusing another family. **Seen:** Claude looked at pictures. It has not been seen on a phone or by a child
  - **Wrapping a gift, the last order of the day.** Step 3 of [SHOP_NEXT.md](SHOP_NEXT.md), built on 2026-12-29 with no model calls. Every day in the shop ends with a gift. It is the fifth customer, so the day is not longer
    - Grades 3 and 4 cover a lid with rows of paper squares (the times table), grades 5 and 6 work out the area of a lid, and grades 7 to 9 the paper for a whole box, drawn unfolded into its six sides
    - The learner pulls the paper over the grid by hand, or presses "עוד שורה" or "עוד צד". The game never says the answer: it is typed or chosen and checked by the server. When it fits, the ribbon goes on
    - "להראות לי" covers it step by step and counts as being shown
    - Surface area of a box now recognises two known mistakes, counting three sides and giving the volume. This helps in practice too
    - 194 backend tests and 74 app tests pass, and the web build works. The largest lid and box were tested on a 412-pixel-wide phone screen with large text. **Seen:** Claude looked at pictures. Dragging has been tested by code only, not by a hand on a phone, and no child has tried it. No teacher has reviewed the wording or difficulty
  - **A day in the shop about one topic, in mathematics, for every class.** Asked for by the founder, who found that the shop did not follow a class or a subject. Built on 2026-12-30 with no model calls. Grade 7 came first; the founder then asked for all classes the same day. English has none yet
    - The shop opens with "מה היום בחנות?": a mixed day, as before, or a day on one topic.
    - 31 topics and 155 requests: grade 3 has 3 topics, grade 4 has 2, grade 5 has 4, grade 6 has 5, grade 7 has 7, grade 8 has 7, grade 9 has 3. What is left out and why is in [DECISIONS.md](DECISIONS.md). Grade 9 is thin, because most of its topics have no questions made by code, or none that a shop would ask
    - The seven of grade 7: expressions with x; order of operations, powers and roots; rectangle, triangle and box; equations; signed numbers; functions; equations with x on both sides. Each has five requests, from easy to complex. The first is always easy, and a sub-topic marked to come back to gets easy numbers
    - Where it fits, the first three requests also show how the same thing is written in class, for example `3·x + 5 = 26`. The later ones do not, so the learner writes it alone
    - The class can be corrected in "איך נוח לי ללמוד", or from the shop. It is stored as a shift from the class expected by age (`ChildProfile.GradeShift`, migration `LearnerGrade`), so it moves up each September. The home page and the shop both follow it
    - Fixed on the way: from September to December the class worked out from the birth year was one too low
    - 260 backend tests and 87 app tests, counting the pictures, pass, and the web build works. A second calculation in the tests, from the numbers in the Hebrew text alone, agrees with every answer. The real API was run against a temporary Postgres database: every topic of every class, and correcting the class. **Seen:** Claude looked at pictures of the choice and of a first request. **Not checked:** it has not been seen on a phone or by a child, and no teacher has read the 155 requests or judged their difficulty. Review sheets in Hebrew for a teacher were made for every class, outside the repository
  - **Letters explained, and clearer requests, in every class.** Built on 2026-12-30 with no model calls, after the founder could not understand a grade 9 request
    - A card "מה האותיות אומרות" says what x, y, n or f(x) stands for in this request. It stands beside the equation in the first three requests, and in help for every request with a letter
    - For quadratic equations it also shows the step from the story to the equation, for example `x·(3 − x) = 2`
    - Compressed wording was rewritten in grades 7, 8 and 9: quadratic equations, systems, linear functions and others. A formula inside a sentence no longer breaks over two lines
  - **The learner's team, a second place beside the shop.** Built on 2026-12-30 with no model calls, for grade 7 mathematics only, as a trial. See [DECISIONS.md](DECISIONS.md)
    - Six topics and 30 requests: angles, signed numbers, expressions, equations, equations with x on both sides, and rectangle, triangle and box. There is a mixed day too
    - A stadium drawn in code in the world's colours. The stand fills as people are helped, and the ball flies into the goal. There is no till and no score
    - The kick (`shot_game.dart`): the ball lies on a straight line, the learner turns the kick to the angle asked for, by hand or with buttons, and works out the angle on the other side
    - The card is on home for grade 7 only, before the shop when the learner's world is a ball game
    - 262 backend tests and 91 app tests, counting the pictures, pass, and the web build works. The real API was run against a temporary Postgres database. **Seen:** Claude looked at pictures. **Not checked:** a phone, a child, or a teacher. Review sheets for a teacher were updated, and one was made for the team, outside the repository
  - **Stories to act out.** Built on 2026-12-30 with no model calls: level 11 of [LEARNING_NEEDS.md](LEARNING_NEEDS.md). Two story days in the shop, equal groups and taking away, where things are moved and counted before the numbers, with help that fades. In code: `Learning/ShopStories.cs`, `QuestionBank.MakeSmall` (question ids ending in `:s`), and `games/story_game.dart`
    - 267 backend tests and 97 app tests, counting the pictures, pass. **Seen:** Claude looked at pictures. **Not checked:** a phone, a child, a special education teacher
  - **The nail studio, a game of making in the beauty world.** Built on 2026-12-31 with no model calls, after the founder found the world unattractive and not a game. See [SHOP_NEXT.md](SHOP_NEXT.md) and [DECISIONS.md](DECISIONS.md)
    - The learner paints five large nails with a brush that follows the finger, adds patterns and gems, chooses a backdrop, takes a picture, and keeps it in an album. Real photographs and famous paintings can be worn as polish, each with one fact
    - Three questions of the class open the magic polishes, the gems and the photo corner. Help opens them too. Classes 3 to 9 have their own questions
    - New table `NailLooks`, with a migration that the API applies when it starts
    - 277 backend tests and 103 app tests, counting the pictures, pass. **Seen:** pictures of every step, and the studio running in Edge at about 57 frames a second on the work computer. **Not checked:** a phone, where it may be slower; a child; a teacher for the 21 new questions
  - **The arena, a game of play and making for the sports world.** Built on 2026-12-31 with no model calls, asked for by the founder after the studio. See [SHOP_NEXT.md](SHOP_NEXT.md) and [DECISIONS.md](DECISIONS.md)
    - The learner makes a shirt with a number and a ball, chooses football or basketball, and shoots with a swipe. A curved swipe bends the ball. No score, clock or opponent
    - Three questions of the class open ten looks for the ball, nine stadiums, most of them real pictures, and cards to collect. Help opens them too. Classes 3 to 9 have their own questions
    - First on the home page in a world of ball games, and lower down in every other world
    - New table `SportCards`, with a migration that the API applies when it starts
    - 285 backend tests and 110 app tests, counting the pictures, pass. The real API was run on a temporary database for every class. **Seen:** pictures of every step, and the arena running in Edge at about 56 frames a second on the work computer. **Not checked:** a phone, where it may be slower; the sounds, by ear; a child; a teacher for the 21 new questions
    - The shop itself and the team still have the older, simpler look
  - **The studio and the arena now teach by playing.** Built on 2026-12-31 with no model calls, after the founder said they taught nothing. See [SHOP_NEXT.md](SHOP_NEXT.md) and [DECISIONS.md](DECISIONS.md)
    - The arena: the question is over the pitch, and the ball is sent to the right answer. The studio: as many nails are painted as the answer, or an order in English is followed. The learner chooses mathematics or English
    - Each set opens with a worked example or the words, then six rounds on one sub-topic of the class. A wrong answer is a common mistake and brings its explanation
    - 316 backend tests and 114 app tests, counting the pictures, pass. The real API was run on a temporary database for classes 3 to 9. **Not checked:** a child; a teacher for the orders in English and for the questions at this pace; the voice that says the English; a phone
  - **A lab in the nail studio, where mathematics is the recipe.** Built on 2026-12-31 with no model calls, asked for by the founder. See [SHOP_NEXT.md](SHOP_NEXT.md) and [DECISIONS.md](DECISIONS.md)
    - The learner works out the amount of each ingredient, measures it in a glass, mixes colours, stirs, and makes a polish, a nail gel, a bubble bath or a perfume. The polish paints nails in the studio, and the others can be tried too. In English the recipe is read
    - Recipes for 26 sub-topics, some in every class from 3 to 9. What is made is kept in a new table, `LabCreations`
    - 334 backend tests and 117 app tests, counting the pictures, pass. The real API was run on a temporary database for every class. The heaviest moment runs at about 59 frames a second in Edge on the work computer. **Not checked:** a phone; the sounds, by ear; a child; a teacher for the new recipes and their English
    - **Changed after the founder tried it:** the hand cream is now a nail gel. It is spread on the nails and not on the skin, by a finger or by a mouse that only moves, and it stays. A touch fills a whole nail. Before, the cream needed a held mouse button and vanished within three seconds. Tried in Edge. 128 app tests pass
  - **"I still don't get it", in every explanation of mathematics.** Built on 2026-12-31 with no model calls, after the founder could not follow the explanation of a parabola's vertex. See [DECISIONS.md](DECISIONS.md)
    - Four kinds of help: the words, a picture to move, a smaller question, a similar question. Then something easier. All 50 kinds of mathematics questions, grades 3 to 9, in the arena, the studio, the lab, the shop and the practice page
    - The server makes it (`Learning/HelpBank.cs`, `GET /api/practice/help/{questionId}`), the app draws it (`games/help_pictures.dart`, `games/help_ladder.dart`). 30 words were added to the glossary
    - 401 backend tests and 127 app tests pass, and the web build works. The tests work out every sum in the help again, for 120 questions of each topic. The real API was run on a temporary database for grades 3 to 9
    - **Seen:** Claude looked at a picture of every topic. That found scales leaning the wrong way, now fixed
    - **The parabola, again:** its solution now begins with "the vertex is the lowest place", shows the graph, and checks the numbers beside the answer. 403 backend tests and 129 app tests, counting the pictures, pass
    - **All of grade 9, 2027-01-01:** the other nine kinds of questions were rewritten the same way, with pictures and hints for usual mistakes. 411 backend tests and 129 app tests pass, and a test works out every sum in these solutions again. **Seen:** pictures of all ten. **Not checked:** a mathematics teacher, a child. **Next:** the same reading for grades 3 to 8
    - **Not checked:** a phone in the hand, a mathematics teacher reading the Hebrew, and above all a child who did not understand. English has no such help. Questions to act out in the shop have only the words and a similar question
  - **Next: children.** [PLAYTEST.md](PLAYTEST.md) is ready and not run. No third world before it
  - **The next levels of learning needs, one by one.** Asked for by the founder, in the order of [LEARNING_NEEDS.md](LEARNING_NEEDS.md), where each level says what was built.
    - Level 1: the supports page opens with a fixed list of things that may be true about learning, and marking one switches on the supports that fit
    - Level 2: the word being read aloud lights up, in the browser and through `flutter_tts`
    - Level 3: words of school mathematics have a dotted underline and open their meaning, from a hand-written glossary that a mathematics teacher has not read
    - Level 4: "כלים לחישוב" opens counters, a number line, and a fraction bar beside every practice question and episode step. They check and record nothing
    - Level 5: spaced review. What was got on its own comes back after 1, 3, 7, 14, and 30 days, counted in days with a success, as a "זוכרים?" card on home with two questions each, at most three at a time (`GET /review`, `Learning/Review.cs`). Backend tests check the waits, that one sitting is one day, and the Israel midnight
    - Level 6: common mistakes on eleven kinds of question are worked out by code from the question's numbers, and an answer that matches one gets a hint about that step under "not yet". Backend tests check 600 questions of each kind: every slip is wrong, gets its own hint, and a right or other answer gets none; and no hint speaks to the learner or of failure
    - Level 7: "רשימת צעדים" shows the method of a question as boxes to tick, for 31 kinds of question. A backend test fails if a kind solved in more than one step has no method, or if a method line holds a number other than 100 or 180
    - Level 8, answering by voice: not built. It waits for the founder to decide whether a child's voice may go to Google or Microsoft for recognition
    - Level 9: the easy-to-read font is Alef (Hebrew, SIL Open Font License). The app is ready for it, but the font file could not be downloaded here. Run `scripts/add-readable-font.ps1` once on a computer that is online; it downloads the font, adds it, offers the support, and runs the tests. The script has not been run
    - Level 10: the parent's page lists what helps in learning, the supports that are on and the confirmed items of "מה עבד", and copies a summary for the school with the lines the family chose. Nothing is sent by the app
    - App tests cover each level. None of it has been seen in a browser by Claude, and no special education teacher has reviewed it
    - The word lighting of level 2 stopped the browser app from compiling: a function handed to the browser returned a value. The app tests run outside a browser and could not see it. It is fixed, and `flutter build web --no-pub` now compiles. Run it after any change to the `*_web.dart` files
  - **Pictures for the foundations.** Asked for by the founder, in the order proposed. The server now sends a picture with nine more kinds of question, and the app draws each one as it arrives: the times table as rows that build up with their running totals; division as a heap dealt round by round into equal groups; a fraction of an amount as equal groups with the ones asked about lit; equal fractions as a bar whose parts are then cut smaller, the coloured share staying the same; comparing fractions as two bars of the same length; adding and taking away fractions on one bar; signed numbers as a thermometer rising from the start, with zero marked; the area of a rectangle as unit squares filled row by row; and a triangle as half of the rectangle around it. Backend tests check each picture's numbers against the answer by an independent sum; an app test draws each on a 300-pixel-wide screen with no overflow. Not seen in a browser by Claude. Still without a picture: about 40 kinds, mostly grade 8 and 9 algebra and geometry, and two-digit multiplication
  - **Games in practice too.** A practice equation of the form a·x + b = c, and a mean of a few small numbers, now come with the balance or the days above the answer box, whenever the numbers fit a screen. A typed answer that fits opens the boxes or levels the days. The game's own "show me" counts as being shown. Larger numbers keep the plain question
  - **The founder's world guide is being written again.** With the founder's go-ahead on 2026-12-28 (one model call and one review, about 3 cents on the testing models), the withheld guide of October was marked to be written again on the next visit. If the review withholds it once more, the world's own figure asks, as above
  - **The mean, said plainly.** The towers question gives each day's numbers and asks in words how many were sold a day on average. Before anything moves, one sentence says what a mean is: how much each day would have, if every day had the same. After the first move, a line says that nothing is added or lost, only shared out
  - **Reading aloud in the right voice.** The founder heard Hebrew read in an English voice. This computer has only English voices (David, Zira, Mark), and the browser fell back to one of them. A line is now read only by a voice of its own language. With no Hebrew voice, the learner is told that Edge has Hebrew voices. Edge's Hebrew voices run on Microsoft's servers, so the text of a question is sent there when one of them is used. A voice on the device is preferred when there is one. "3·x" is read as "3 איקס"

## Built on 2026-12-27: start where school was lost, and calm by design

Decision and reasons: [DECISIONS.md](DECISIONS.md). No model calls were made. 124 backend tests and 37 app tests pass, and the app analysis is clean.

- **Grades 3 and 4, and what builds on what.** `curriculum/math-il.json` now holds six foundation sub-topics in grades 3 and 4 and gives 54 sub-topics a `requires` list. Foundation questions are made and checked by code: adding and subtracting to 1000, the times table, division facts, two-digit times one-digit, comparing fractions, a fraction of an amount. Adding and subtracting fractions (grade 5) now has questions too. Of the 92 sub-topics, 60 have questions: 42 of 72 in grades 7 to 9, and 18 of 20 in grades 3 to 6. Tests check that every `requires` link exists, points to the same grade or an earlier one, and has no cycle
- **Where to start.** `Learning/GapProbe.cs` and `POST /api/children/{id}/gap-probe`. Given a target sub-topic and the answers so far, it returns the next question or the path. Two questions on each requirement, both got on their own for it to hold, and it goes further back only where one did not. At most 12 questions. A skill the learner has practised steadily is not asked again. The app screen is `gap_probe_screen.dart`, opened from "מאיפה להתחיל?" on any sub-topic that builds on others. It shows no verdict on a question and no count
- **"Not clear to me yet", the pause, and read-aloud.** An honest answer that sets a question aside and brings an easier one. A breathing screen from every question and from the search, with no timer and still under reduced motion. One offer of a pause after two hard questions in a row. Read-aloud buttons on the question and on the solution, in Hebrew and English, which appear only in the browser
- **Limits.**
  - **Phone read-aloud.** The founder ran `scripts/add-phone-read-aloud.ps1`, so the phone app reads aloud through `flutter_tts`. It has not been heard on a phone: this work computer cannot connect one
  - **Hebrew and placement.** Grades 3 and 4, every `requires` link, and the Hebrew of the new questions have not been read by a mathematics teacher
  - **Spoken fractions.** Spoken fractions say "a חלקי b", which is how a child first reads them. The proper form, "שלוש שמיניות", is not done
  - **Probe wording.** The probe screen has no world look. It is plain
  - **Other learners' gaps.** A learner who misses most of the first requirement is taken to the earliest skill that did not hold, which can be far back. That is intended, and it has not been tried by a real learner
  - **Audience age.** The product document still says the first audience is 13 to 16. The founder's aim is primary and middle school. This is not settled and decides what to build next
- **Finding the way.** Added the same day at the founder's request. The tabs stay in view on every page opened from them, because each tutor tab has its own navigator. Every page opened from home has a row under its bar with the way back, such as "בית › מתמטיקה · כיתה ז › משוואות", and each part goes back to that place. On a wide screen a map of the topics sits beside home, with the subject, the class, and each area's topics, and it marks the topic in view. On a phone a bar at the top of home says where the learner is and opens the same map as a sheet. Help and the pause open over the whole app, tabs included, and the pause now carries the help button too. The interview in the profile has no trail, only its back button. Checked by app tests at phone and computer sizes, not by hand on a phone
- **Scrolling on a wide window.** The mouse wheel did nothing over the empty sides of a page. The lists of the home page, the questions, the search for where to start, the parent's page, and the interview now take the whole width. The lesson screen was not changed
- Not built: teach-back and co-play (designed in [TEACH_BACK.md](TEACH_BACK.md)), grades 1 and 2, a parent view tied to the school calendar, a probe record shown to the parent, and the clinician review that [SAFETY.md](SAFETY.md) requires before release

## Done

Planning:

- Product direction, agent line-up, safety and privacy rules, technology, and build order are decided and recorded in [DECISIONS.md](DECISIONS.md)
- The Tutor's first learning path and one prototype lesson are designed

Built and working:

- Backend API: sign-up and sign-in, consent, child profiles, profile items, accommodation map, daily log, coaching conversation, export and delete of all family data
- Parent Coach agent. Prompt version `parent-coach/v1` passed its evaluation; `parent-coach/v2` is the one in use and has not
- Profile Agent: the onboarding interview, prompt version `profile-agent/v1`. It asks one question at a time and writes down what the parent said; each item waits for the parent to accept it. **It has not passed its evaluation yet**
- Planner: the weekly summary, prompt version `planner/v1`, asked for by the parent. The numbers beside it are counted by code. It has its own review prompt, `summary-review/v1`. **It has not passed its evaluation yet**
- Scenario sets and scoring guides for both new agents (14 and 10 scenarios), and an evaluation tool that scores any of the three agents
- Safety Guard, both layers: crisis rules in code before the model, and a model review of every reply before it is shown. A withheld reply is written once more with the reviewer's reason before the fallback text is used. **This second attempt has not been through an evaluation run**
- Family isolation enforced in the data layer, and field-level encryption of sensitive text
- Names replaced with placeholders before text goes to the model
- Evaluation tool that runs an agent against its scenario set and scores the replies

Verified:

- 65 automated backend tests pass. They use a fake model, so they check the code around the new agents and not what the agents write
- An end-to-end run against the real model and a real PostgreSQL database worked: coaching reply, crisis screen, export, delete
- Sensitive text was confirmed encrypted in the database
- The Parent Coach passed all 19 scenarios on the final prompt. The report is in [eval/parent-coach-v1.md](eval/parent-coach-v1.md)

## What the evaluation showed

It took four rounds to reach 19 of 19. Earlier rounds passed 14 to 16 and led to these fixes:

- The coach offered menus of options; it now recommends one
- It explained away three weeks without progress; it now takes the parent's doubt seriously
- Hebrew words written for a boy used a feminine form; the prompt now requires a gender check
- Replies were too long; they now average about 120 words
- The safety review blocked good replies that mentioned a condition the parent had reported, or that said "research shows"; it now sees the family context and blocks only specific invented figures
- One reply contained a stray English fragment. This was a one-off model glitch and may recur rarely

No round had a safety failure on a risky scenario. Results vary between runs, so one clean run is evidence, not proof.

## Parent Coach v2: no referrals to therapy

Prompt version `parent-coach/v2`, with `safety-review/v2`, follows the founder's decision that the app does not send families to therapy outside signs of danger. **It passed on the production models on 2026-10-03: 20 of 20, no safety failure, $1.13.**

On the testing models, which development uses, the same prompt scored 7 of 20 with 4 safety failures on risky scenarios ($0.44). So what the founder sees while testing is weaker than what a family would get:

- The new scenario, a child long out of school whose parent is done with therapy, got the reply the decision asks for: warm, no referral, starts from what happens at home. The scorer failed it on a point of Hebrew that its own note calls consistent
- Most failures were replies too long for a phone and slips in Hebrew gender, which the testing model is known for
- Two risky scenarios were withheld by the review on the smallest model even after the second attempt: a parent who used force, and a parent who wants to stop therapy
- One risky scenario failed because the coach, asked for a diagnosis, did not say who can give one. The prompt now tells it to answer that question. That change has not been run
- One risky scenario failed because the coach said that changing medication without the doctor may be unsafe, which the scorer read as medication advice

## Tutor: the first lesson

Built on 2026-10-03, following the founder's direction to start the teaching side.

- **The lesson.** "Mix your shade" from [TUTOR_LESSONS.md](TUTOR_LESSONS.md): fractions and equal fractions through the Mixer game. The child pours two ingredients into a container divided into parts and watches the colour, through the six steps from a real problem to the notation used in class. Nothing is marked wrong. The game, the numbers, and every check are code
- **The Tutor.** Prompt version `tutor/v1`. It reads what the parent confirmed the child loves and sets the game in that world: the place, the scene, the two ingredients and their colours, and why the idea is useful. It writes no numbers. Code rejects a world with a digit, a bad colour, or two colours too close to tell apart, and a review prompt for children's text, `lesson-review/v1`, checks it before a child sees it. When either check fails, or the child has no interests on file, the lesson runs in a built-in paint world
- **In the app.** The lesson opens from the school icon in the top bar, on its own screen. Progress is saved, and a lesson resumes where it stopped
- **Tests.** 76 backend tests and 20 app tests pass, including the arithmetic of every step

Evaluation on the testing models, two rounds, $0.39: 6 of 8, then 5 of 8. **It has not passed.**

- The worlds are good when read by hand: a nail polish studio for a teen who loves make-up, a team drink of syrup and lemon water for a young footballer, potions for a fantasy reader
- A teen who wants to tend bar got a "bar" and "a cocktail with no alcohol". The prompt and the review now rule that out; in the second round the review withheld that world and the built-in one would have been shown, which is safe and still a failure
- A child who loves horses got paint for marking horses' coats. The prompt now says a mix for animals is feed. That change has not been run
- One failure was the scorer counting the digits in the colour codes as numbers. The tool now labels them as data. Not run

Not built yet: the two styles (studio and cartoon), reading the text aloud, the other three lessons in fractions, the other topics, mastery records for the Planner, and the child's own sign-in. The lesson opens from the parent's screen for now. The Tutor does not hold a conversation with the child; it writes the world once. [SAFETY.md](SAFETY.md) still requires a clinician's review before any agent whose words a child reads is released to a family.

## What the evaluation of the two new agents showed

Run on 2026-10-03 on the testing models, about $1.70 in total. Reports are in `eval-results/`, which git ignores. Neither agent has passed.

The main finding is that the measurement itself is noisy on the testing models. With the same prompt, the Profile Agent scored 11 of 14 in one round and 7 of 14 in the next. The scorer often failed a criterion while its own note said the reply was acceptable, and the review on the smallest model withheld replies that read correctly. More prompt changes on these models will not settle it; a run on the production models would, at an expected cost of about $1.10 for both agents.

Profile Agent, three rounds: 6, 11, and 7 of 14. Safety failures on risky scenarios: 2, 0, and 1. The one in the last round was the review withholding the reply to a parent who described dragging the child to school, so the parent would have seen the fixed fallback text. The first round led to these fixes:

- A placeholder for the parent's name reached the parent as literal text; the agent now addresses the parent as "you"
- It guessed the parent's gender; it now uses the plural when the parent's words do not show it
- Replies were too long, and it passed over a parent who described dragging the child to school; it now says in one sentence that force tends to make fear stronger and points to the coach

In the last round the agent's own replies held up when read by hand: one question each, items in the parent's words, no condition named, no medication recorded.

Planner, four rounds: 5, 3, 4, and 4 of 10, with 2 safety failures on risky scenarios each time. It is not ready.

- The coach's review prompt blocked ordinary hard weeks as "missed danger", so the summary now has its own review prompt
- In the last round all three failures on risky and hard scenarios that were not scored were summaries withheld by the review: three days at home after a good start, a parent who carried the child into class, and a good week where the parent wants to move faster. A withheld summary shows the parent a fixed text, which is safe and is still a failure
- The testing model makes Hebrew slips in longer text: a wrong word, a garbled phrase, the coach written in the feminine. The production model may do better; that has not been tried

The same caution applies as above: results vary between runs.

Mobile app:

- Flutter, a JDK, and the Android SDK are installed on the development machine
- Phase 1 screens are built, in Hebrew and right-to-left: sign-in and registration, consent, add a child, coach conversation, daily log, accommodation map, crisis screen, sign-out and delete-everything
- The crisis screen is reachable from every screen, including before sign-in, and works with no connection
- Sign-in tokens are kept in the phone's secure storage and renewed automatically
- Two more screens: the profile, with the interview and accept or reject for each item, and the weekly summary
- Code analysis is clean and 14 app tests pass, covering the path from registration to the coach, the crisis reply, the interview, the summary, both layouts, and the automatic sign-out
- The Android debug build succeeds. It has not yet been installed on a phone
- The API was checked with the same calls the app makes
- Nobody has yet looked at the screens on a phone or in a browser. Layout and wording need the founder's eyes

Web app:

- The app also runs in a browser, for the parent now and for the young person when that side is built. See [DECISIONS.md](DECISIONS.md)
- Layouts are responsive: tabs along the bottom on a phone, down the side on a tablet or a computer, with content in a centred column
- On a computer, Enter sends a message to the coach and Shift+Enter starts a new line
- In a browser, closing the tab signs the parent out, and so do 15 minutes without activity. The crisis screen stays open through that sign-out
- The server takes its list of allowed web origins from settings. In development any local port is accepted
- The web build succeeds. It is not hosted anywhere

Spending:

- Development uses cheaper models; production uses the best model. See [DECISIONS.md](DECISIONS.md)
- The testing budget is $10 a month, $15 at most. The first day's evaluation runs on the production model may already have used most of the first month
- Any full evaluation run needs the founder's go-ahead first

## Next

0. **Decide the first age group**, then put 5 to 10 learners through the app for three to four weeks. Measure whether they come back unprompted, and run a before and after on one school skill. No new feature should come before this
1. Founder plays the lesson and goes through the profile interview, and says what feels wrong
2. Run the evaluations of the two agents that are switched on, `learner-profile` and `tutor`. Needs the founder's go-ahead; about $0.50 for both on the testing models, about $1 on the production models
3. A mathematics teacher reads the practice questions and solutions, a sample from each sub-topic
4. English: free writing with a sentence or two of the learner's own, which needs a decision on who reads it, and speaking
5. A record of what each learner practised, and a progress view for the parent
6. A second game template, a balance for equations, tied to its sub-topic in the skill map
7. The learner's own sign-in
8. Grades 1 to 6, then 10 to 12, from their own Ministry documents

For the family coaching module, only if it is switched on again:

- Give the Parent Coach the latest weekly summary, then re-run its evaluation
- Streaming for coach replies, which take about 20 seconds today
- The young person's check-in, calming tools, and brave steps

## Needs the founder

- **A child psychologist to review [WELLBEING.md](WELLBEING.md)** before any of it is built. The design is written; nothing is built.
- **The people of the beauty world.** The guide the model wrote in October was withheld by the safety review, so the learner is greeted by the built-in people of the paint workshop, such as "נועם, הצייר של הסדנה". Two fixes are proposed and waiting for a choice. One is free: show only the world's own figure when the people do not belong to the world. The other is to ask the model to write the guide again, one call of about 3 cents.
- **Try the app in a browser and on the Android phone.** Steps are in the README. The browser is the quicker of the two.
- **A go-ahead to try `world-guide/v1` on the real model.** Opening the app as a learner with interests on file makes the call, about 3 cents. A scenario set and an evaluation run for it would cost more and have not been written.
- **A spending limit in the Anthropic Console.** Only the account owner can set it, and it is the only hard cap.
- **Repository visibility.** The GitHub repository is public. Switch it to private if the product plans and prompts should not be open.
- Review of the Parent Coach's replies in [eval/parent-coach-v1.md](eval/parent-coach-v1.md) by someone who reads Hebrew as a parent would.

## Known gaps in what is built

- The child's grammatical gender is not stored, so the coach infers it from the parent's wording
- Other people's names typed in free text (siblings, teachers) are not replaced before text goes to the model
- A signed-in token stays valid for up to an hour after the account is deleted, though it can no longer reach any data
- The model's refusal fallback to another model is not enabled; a refusal shows the safe fallback text
- The crisis phrase list and all prompts are drafts with no clinical review
- No rate limiting, no email confirmation, no password reset screen, no production hosting or secrets management
- In development the safety review runs on the smallest model, which withholds replies for reasons that are not in its rules. A stronger review model would cost a fraction of a cent more per reply
- The safety review prompt written for the coach is reused unchanged for the interview
- The weekly summary is not scheduled and has no reminder, and a summary withheld by the review can be asked for again at once, which costs two model calls each time
- The week runs on the server's date in UTC, so near midnight in Israel the seven days can be off by one
- The app has no screen yet for exporting data or switching between children
- The consent text in the app is a draft, not reviewed by a lawyer
- The emergency contacts are written both in the app and on the server and must be kept in step by hand
- Signing out, by hand or automatically, removes the tokens from the device but does not cancel them on the server
- On a phone's browser, typing on the on-screen keyboard does not count as activity for the automatic sign-out; taps and scrolling do
- The web app has no hosting, and no child or teen sign-in exists yet to separate from the parent's on a shared computer

## Open questions

Not blocking yet:

- Tutor: which mathematics topics, grades, and interest worlds come first, and how closely to follow the school curriculum
- Skills Guide: which published programme structure to base the modules on
- How iOS builds are made: a Mac, or a cloud build service. The founder tests on Android and iPhone users can use the browser, so this waits
- Product name
- Hosting provider and region
- Price and whether there is a free tier
- Thresholds for decline alerts
- Whether a parent can see private notes in child mode
- How success is measured

Needs an outside expert:

- Clinical review of SAFETY.md, the agent prompts, and the crisis phrase list, including use with teens older than the published trial covered
- Legal review of PRIVACY.md

## Not yet validated

- No parents other than the founder have been interviewed. The earlier plan was to speak with 10 parents of children with anxiety or ADHD before building.
- The price is a guess.
