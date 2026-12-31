# Learning needs: one tutor for learners who learn differently

Status: the supports and levels 1 to 7 and 10 are built (2026-12-28), and level 11 on 2026-12-30. Level 8, answering by voice, waits for a privacy decision by the founder. Level 9, the font, waits for the font file, which a script downloads. Written at the founder's request to teach children with every kind of learning difficulty. See [DECISIONS.md](DECISIONS.md).

## The rule behind everything

**Name the help, never the label.** The app does not ask why a learner finds something hard and never names a difficulty, on screen or in data. It asks what helps: "read the questions to me", not "dyslexia". This keeps to [SAFETY.md](SAFETY.md) (no diagnosis, nothing about conditions in the profile) and [PRIVACY.md](PRIVACY.md) (a list of helps is not health data). It also fits how these needs really are: they overlap, they change, and two learners with the same label need different things.

## Principles, and where they are in the app

These are the teaching practices with the best evidence for learners who struggle, especially in mathematics. They hold for every learner, which is why they are the default and not a setting.

| Principle | What it means | In the app |
| --- | --- | --- |
| Concrete, then pictures, then symbols | Hold it, see it, then write it | Balance, towers, mixer, and pictures of every foundation topic, each ending in the notation of class |
| Explicit, step-by-step teaching | Show each step, one at a time, and say why | The two-person conversation, one step per tap, each line written out |
| Worked examples before practice | See it solved before trying alone | "Show me" plays the moves; the answer stays the learner's to give |
| Low load on memory | Keep what is needed in view | The question stays on screen; the equation changes with each move |
| More than one way in | When an explanation does not land, change the kind of help, not the volume | "עדיין לא הבנתי" in every explanation of mathematics: words, a picture to move, a smaller question, a similar one |
| Errors as information | No red marks, no score | "Not yet", an easier question after a miss, "not clear to me yet" |
| Rebuild from the gap | Go back to the first skill that did not hold | "Where do I start?" |
| No time pressure | Thinking is not a race | No timers, nothing measured in seconds |
| Choice and control | The learner decides how it goes | Supports, pause, skip, stop for today |

## Supports: built

A learner, or a parent, opens "איך נוח לי ללמוד" from the top bar. Each support is a switch, saved on the server with the learner (`ChildProfile.Supports`), and applied at once on every page.

| Support | What it does | Helps most where |
| --- | --- | --- |
| להקריא לי | Every question, step, and story line is read aloud by itself, in the right voice | Reading is the barrier, not the mathematics |
| טקסט גדול ומרווח | Text 25% larger, more space between lines and letters. Games and pictures keep their own sizes so they still line up | Reading, visual crowding |
| מסך רגוע | Nothing moves in the background; things appear without flying, bursting, or bouncing | Attention, sensory sensitivity, anxiety |
| סטים קצרים | Three questions a set instead of five | Attention, tiring quickly |
| לבחור במקום להקליד | Three numbers to choose from as large buttons, no typing | Writing and fine motor, slow typing |
| הפסקות קטנות | A pause offered after every three questions | Attention, stamina, stress |
| כלים לחישוב | Counters, a number line, and a fraction bar beside every question (level 4) | Working memory, number sense |
| רשימת צעדים | The steps of the method as boxes to tick (level 7) | Planning, attention, losing track |
| לראות את הסיפור | Days in the shop that act out one kind of story with small numbers, in any class (level 11) | Seeing what happens in a question, learning at a slower pace |
| גופן קל לקריאה | A clearer Hebrew font, offered only once the app carries one (level 9) | A preference for some readers |

The three numbers to choose from are made by code next to the right answer (`AnswerOptions`), the same every time for the same question, and checked like a typed answer.

**Not checked yet:** read-aloud on a phone, which has not been tried on a device (see [STATUS.md](STATUS.md)).

## Next levels, in order

Each is code only, with no model calls, unless it says otherwise.

1. **Suggest supports from the profile.** *Built.* The supports page opens with a short fixed list of things that may be true ("לקרוא שאלה ארוכה לוקח הרבה כוח", "לחשב בראש קשה"). Marking one switches on the supports that fit and says which. No wording from the interview is mapped, and nothing marked is stored apart from the supports it turns on. The profile page links to the supports page.
2. **Word-by-word highlighting while reading aloud**, so the learner follows the text with their eyes. *Built.* The browser reports each word as it is spoken (`onboundary`), and the phone app does the same through `flutter_tts`; that word lights up in the question, the step, or the story line. Where the voice reports nothing, the line is read without lighting.
3. **Tap a word for its meaning.** *Built.* A hand-written glossary (`lib/learning/glossary.dart`) of the Hebrew words of school mathematics, each with a plain meaning and an example. A word of the glossary in a question or step has a dotted underline, also with ה, ו, ב, ל, מ, ש joined to its front, and a tap opens its meaning with an emoji and an example.
4. **Manipulatives at hand.** *Built,* as the support "כלים לחישוב". A "כלים" button beside every practice question and episode step opens five ten-frames of counters (the count read as tens and ones), a number line from −20 to 20 that hops by 1, 2, 5, or 10 and keeps each hop drawn, and a fraction bar of 1 to 12 parts to colour. The tools check nothing and record nothing.
5. **Spaced review.** A skill learned comes back a day, then three days, then a week later, a question or two at a time ("זוכרים?"). Retrieval spread over time is one of the most reliable findings in learning research, and it matters most for weak working memory. *Built,* for everyone, not as a support. `Learning/Review.cs` counts the days in Israel on which a sub-topic was got without being shown the solution. One day waits 1 day, two days wait 3, then 7, 14, and 30. The wait counts from the last practice of any kind, so a review that did not go well keeps its stage and comes back after the same wait. Ten right answers in one sitting count as one day. At most three come back at once, most overdue first, as a "זוכרים?" card on home with two questions each. A sub-topic already under "כדאי לחזור אליהם" is not listed twice. No model is called and nothing new is stored; it reads the practice records.
6. **Mistake patterns.** Recognise the common wrong answers by code: adding the denominators, dropping a minus sign, multiplying the tens and forgetting the ones. Answer them with a hint about that exact mistake, never a mark. This also feeds teach-back ([TEACH_BACK.md](TEACH_BACK.md)). *Built* for eleven kinds of question: adding and taking away fractions, adding signed numbers, two-digit times one-digit, the times table, a·x + b = c, the mean, a percent of an amount, the areas of a rectangle and a triangle, (x + a)², and equal fractions. Each question works out its slips (`Slip` in `Questions.cs`) from its own numbers, the way the mistake would. When an answer is one of them, "not yet" comes with a 💡 line about that step, read aloud when chosen. The hint names the step, not the learner, and does not give the answer. Two slips that land on the same number are both dropped, so a hint is never a guess. Not used for teach-back yet, and nothing about slips is stored. A mathematics teacher has not read the hints.
7. **A checklist for multi-step work.** For a learner who loses track, the steps of the method as boxes to tick while working. Helps planning and attention. *Built,* as the support "רשימת צעדים". Thirty-one kinds of question, including every kind solved in more than one step, carry their method (`Learning/Methods.cs`): two to four short lines with no numbers of the question, so the list shows the way and solves nothing. The list sits above the answer box, the next step to do is marked, and it goes once the answer fits. Ticks are not sent or kept. A mathematics teacher has not read the methods.
8. **Answer by voice.** Saying "seven" instead of typing it. Browser speech recognition sends audio to a service, so this needs a privacy decision first. *Not built: waiting for the founder's decision.* In Chrome the recording goes to Google, and in Edge to Microsoft; it is a child's voice, which [PRIVACY.md](PRIVACY.md) treats with care. On a phone, Android and iOS can recognise speech on the device for some languages, and whether Hebrew is among them differs by phone. Choosing from three numbers (level "לבחור במקום להקליד") already removes typing.
9. **A font chosen for readability.** Atkinson Hyperlegible or similar, as a choice. Research on special "dyslexia fonts" shows little effect, so spacing and size come first and a font is a preference, not a treatment. *Ready, waiting for the font file.* Atkinson Hyperlegible has no Hebrew letters, so the font is Alef, a Hebrew font drawn for reading on screens, free under the SIL Open Font License. This computer cannot download it. `scripts/add-readable-font.ps1`, run once on a computer that is online, downloads it, adds it to the app, and turns on the offer. Until then the support is not shown. When it is on, every text style is drawn in it at the same size (`readingTheme`), together with the spacing of large text when that is on too. The font has not been seen in the app.
10. **Supports seen by the parent**, and a printable summary for the school: "what helps in learning", in plain words, chosen by the family. Nothing else is shared. *Built.* The parent's page opens with "מה עוזר בלמידה": each support that is on, said the way a teacher would do it in class ("להקריא בקול שאלות והוראות"), and each item of "מה עבד" that the family confirmed in the profile. Every line has a box. The supports start chosen; lines from the profile start not chosen, because the family wrote them for the app. "להעתיק סיכום לבית הספר" copies a short text: a title with the learner's name, the chosen lines, and "נכתב על ידי המשפחה". The app sends nothing; the family pastes it into a message, an email, or a page to print. Nothing about practice, scores, or the app is in it, and other profile sections are never offered.
11. **Stories to act out.** For a learner who cannot picture what happens in a question, which stops them before the mathematics starts. *Built on 2026-12-30, for two kinds of story only:* equal groups ("כמה ביחד?") and taking away ("כמה נשארו?").
    - A day is five short requests with the same story, word for word, and other small numbers. Each is three sentences: what there is, what happens, what is asked. They are told one at a time, and the learner says when to go on
    - The learner moves the things by touch or by hand, then counts them by touch. Only then does the mathematics appear, `3·4`, written from what was moved
    - The help fades: first it is shown, then done together, then the things are only there to look at, then nothing. After a hard request the next is done together again. "להראות לי את הסיפור" brings the scene back at any time
    - With the support "לראות את הסיפור" on, these days come first in the shop in every class, so an older learner still runs a real shop. In grades 3 and 4 they are offered to everyone, last on the page. Ordinary times-table requests of up to 24 things have the scene too
    - The numbers are below grade 3, so a story day writes nothing in the practice record. This also means that the parent does not see progress on it yet
    - Not built: comparing, putting together, sharing into equal groups, money and clocks. They wait until this has been tried
    - A special education teacher has not read it, and no child has tried it

## What this needs from outside

- A special education teacher (מורה לחינוך מיוחד) or an educational psychologist to review the supports, the next levels, and their wording, and to try them with a few learners.
- A mathematics teacher to read the pictures, the steps, and the conversation lines.

## How we would know it works

With a small group of families: whether learners turn supports on and keep them on, whether they finish sets they used to leave, and whether "got it on their own" rises over weeks for the skills they practised. No claim about any condition goes into marketing.
