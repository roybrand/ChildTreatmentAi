# Wellbeing: emotional skills inside the tutor

Status: design only. Nothing here is built. Written on 2026-12-28 at the founder's request. It must be reviewed by a child psychologist before any of it is built, and again before any child sees it. See [DECISIONS.md](DECISIONS.md).

## Why

Many learners who find school hard carry something with it: fear of being wrong, the belief that they are "bad at this", stress, or feeling different from the others. The tutor already lowers that load by design: nothing is marked wrong, "not clear to me yet" is an honest answer, and a pause is always open. See [SAFETY.md](SAFETY.md).

This module goes one step further. It teaches a few emotional skills, in small playful moments inside the learner's world, the way the tutor teaches mathematics.

## What it is not

- It is not therapy, counselling, or a treatment for any condition, and it never says or implies that it is.
- It does not diagnose, interpret, or label a learner, their feelings, their past, or their family.
- It does not ask a learner to tell it what they feel or why.
- It is not a conversation. No model talks with a learner about feelings, now or later (see [PRODUCT.md](PRODUCT.md), out of scope).

## What it rests on

The founder asked to build on the thinking of Carl Jung and Peter Crone. Neither is used as the stated foundation, for these reasons:

- **Jung** built a method of deep analysis for adults, carried out with a trained analyst. An app that interprets a child's inner world, through the shadow, archetypes, or dreams, would do what this product rules out, and there is no research base for it with children.
- **Peter Crone** is a coach for adults, not a clinician or a researcher. His central idea, that the story you tell about yourself is not who you are, is a good one. Said to a child who is bullied or has a learning difficulty, it can be heard as "it is all in your head". A child first needs to hear that what they feel is real.

The good idea in each is kept, through approaches that were built for and studied with children and teenagers:

| Idea | From | What this module uses instead |
| --- | --- | --- |
| Stories, characters, a journey | Jung | Play and story as a safe distance: a character of the learner's world lives the moment, and the learner watches and helps. No interpretation |
| A thought is not a fact; you are not your story | Crone | Acceptance and commitment approaches for young people, such as DNA-V (Louise Hayes and Joseph Ciarrochi, *The Thriving Adolescent*): noticing a thought as a thought |
| Mistakes are part of learning | | The "not yet" language of growth mindset (Carol Dweck). Its measured effects are small (a 2018 meta-analysis by Sisk and colleagues), so it is used as a way of speaking, not as a promise |
| Being kind to yourself | | Self-compassion for teenagers (Kristin Neff; the *Making Friends with Yourself* programme by Karen Bluth and colleagues) |

All of this sits inside **social-emotional learning (SEL)**, a framework for teaching skills, not for treatment. The Israeli Ministry of Education teaches it in schools as part of its life-skills programme (כישורי חיים). Following it keeps the module a learning product, like the rest of the app.

The references above are named from memory and must be checked, with their current versions, before this document is used for anything public.

## Rules

These are added to the rules for the tutor in [SAFETY.md](SAFETY.md) when the module is built. They override any feature request.

1. **Fixed content only.** Every sentence a learner reads in this module is written by people and reviewed by a child psychologist. No model writes, rewrites, or chooses any of it.
2. **No free text from the learner.** The learner taps choices. There is no text field, so nothing they write can go unseen.
3. **Distance first.** Feelings and thoughts belong to the characters of the world. The learner helps a character; they are never asked about themselves.
4. **Every choice is welcome.** No choice is marked wrong, scored, or counted. A response always follows, and it is kind.
5. **Offered, never required.** Each activity can be skipped, and skipping costs nothing. Nothing in the tutor waits on it.
6. **Short.** One activity takes a minute or two, and there is at most one in a session.
7. **No streaks, rewards, or progress bars** for emotional activities. They are not something to be good at.
8. **Nothing stored about feelings in the first version.** A check-in shapes the current session and is then forgotten. Storing it would make it information about a minor's mental state, which needs its own decision and a privacy review. See [PRIVACY.md](PRIVACY.md).
9. **Help stays one tap away.** The emergency screen is reachable from every screen of the module, as everywhere else.
10. **No words for conditions.** No text names anxiety, depression, trauma, or any diagnosis, and none says or hints at "you have a problem".
11. **Younger learners.** Below about age 12, the activities are offered as something to play together with a parent ("לשחק יחד"). The clinician decides the age and whether this applies to all three activities.

## Three example activities

The Hebrew lines are drafts that show the tone. All of them need the review described above.

### 1. "Not yet": a character gets it wrong

**Skill.** Speaking to yourself kindly after a mistake, and trying again with a plan.

**When.** After an episode or a practice set in which the learner had a hard question. It is offered, not shown automatically: "רוצים לראות מה קרה לנועם היום?" (with the name of a person of the learner's world).

**What happens.** A short four-panel strip with a person of the learner's world:

1. The person makes the same kind of mistake the learner met: the pans tip, or the towers are not even.
2. A thought bubble: "אני לא טוב בזה."
3. The learner chooses what the person could say to themselves instead, from three options:
   - "עוד לא. אני לומד את זה עכשיו."
   - "זה קשה, וזה בסדר שזה קשה."
   - "אני אנסה בדרך אחרת: צעד אחד בכל פעם."
4. The person tries again with that sentence, and this time it works.

**Every choice** gets its own short answer from the person, such as "כן. 'עוד לא' זה לא 'אף פעם'." None is ranked above the others.

**Ends with** one plain line: "גם לך מותר להגיד לעצמך את זה." It asks nothing back.

**What it must avoid.** Any hint that the learner made the mistake in the strip, and any suggestion that trying harder always works.

### 2. "Thought or fact?"

**Skill.** Noticing that a thought can feel like a fact without being one. This is the "you are not your story" idea, said gently.

**When.** Offered on the home page at most once a week, as a small game beside the episode card.

**What happens.** The people of the world say short sentences, one at a time. The learner drags or taps each one into a box: "מחשבה" or "עובדה".

- Facts: "פתרתי היום שלוש שאלות." / "בשבוע יש שבעה ימים." / "הקופסה שוקלת כמו ארבע יחידות."
- Thoughts: "אני תמיד מפספס." / "כולם יותר טובים ממני." / "אני אף פעם לא אבין שברים."

**After each sentence**, a line explains, without saying right or wrong: "'תמיד' זו מחשבה. אפשר לבדוק: האם זה באמת קרה תמיד?"

**Ends with**: "מחשבות יכולות להרגיש כמו עובדות. זה בסדר לשים לב אליהן, ולא להאמין לכולן."

**What it must avoid.** Sentences about the body, food, family, friends by name, or harm of any kind. Any sentence a child might really be living with in a painful way, such as "nobody likes me", needs the clinician's explicit approval or stays out.

### 3. "How am I today?": the weather check-in

**Skill.** Naming a state without having to explain it, and fitting the day to it.

**When.** Offered once when a session starts, with "דלג" (skip) always visible.

**What happens.** Four pictures, no words needed: ☀️ ⛅ 🌧️ ⛈️, read as "שמש", "קצת עננים", "גשם", "סערה".

| Choice | What the person of the world says | What the session does |
| --- | --- | --- |
| ☀️ | "יום שמשי. בואו נצא לדרך." | As usual |
| ⛅ | "קצת עננים. נתחיל בעדינות." | Starts with an easier question |
| 🌧️ | "יום גשום. מותר. נעשה משהו קטן." | A short episode, or one game only, and the pause is offered first |
| ⛈️ | "יום סוער. מותר גם זה. אפשר לעשות משהו קטן, או פשוט לנוח." | Offers the pause, then one small thing, or stopping for today |

It asks no follow-up question and never asks why. In this first version the choice is not stored and is not shown to the parent (rule 8). Easing off follows the rule in [SAFETY.md](SAFETY.md): easing off is automatic, stepping up needs a person.

**For the clinician to decide:** whether "storm" should also show a gentle line pointing to help, for example "אם קשה מאוד, יש עם מי לדבר", with the emergency contacts. It must not alarm a child who only had a bad day.

## What the parent sees

That an activity was offered and whether it was done, never which choices were made. The weather check-in is not reported at all in the first version.

## How it would be built

When the review is done:

- A setting `Features:Wellbeing`, off by default, like `Features:FamilyCoaching`.
- The texts in one reviewed file, versioned like the prompts, with a test that the app shows nothing outside it.
- The strip, the sorting game, and the weather screen reuse the people and figures of the learner's world, the calm pause, and the emergency button that already exist.
- No new model calls and no new stored data.

## How we would know it helps

We would not claim that it does. With a small group of families we would look at whether learners choose the activities without being asked, and whether parents report that the "not yet" language turns up at home. Nothing about emotional benefit goes into marketing without proper evidence.

## Before anything is built

1. A child psychologist reviews this document, the rules in particular, and decides on the open points: the age for parent-together mode, the "storm" line, and the sentence lists.
2. All texts are written in full and reviewed.
3. Built behind the setting, switched off.
4. Tried with a few families with the founder present, then reviewed again.

## Open questions

- Who the reviewing clinician will be. This is the same open question as in [STATUS.md](STATUS.md).
- Whether this module's existence changes what the consent text must say, even with nothing stored.
- Whether the founder's decision that the app does not refer families to therapy (see [DECISIONS.md](DECISIONS.md)) should hold inside a module about feelings. The clinician should look at this in particular.
