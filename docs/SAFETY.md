# Safety

These rules override feature requests. If a feature conflicts with a rule here, the rule wins until the rule itself is changed and the change is recorded in [DECISIONS.md](DECISIONS.md).

Status: draft written by the builders. It has not been reviewed by a clinician. A review by a child psychologist is required before the app is released to any family.

## What the app is

A tutor. It is not therapy, not a medical device, and not a substitute for a teacher or a clinician. Onboarding says this plainly.

## Rules for the tutor

Added on 2026-12-27, for learners who find school hard because of worry, strain, or pace:

- A pause is the learner's: it is reachable from every question, it has no timer, no count, and no score, and taking it loses nothing. The offer of a pause after two hard questions in a row is made once per set, in the same words to every learner, and never says why.
- "Not clear to me yet" is an honest answer. It is never shown as wrong and never asks for an explanation.
- The app keeps no timing and no measure of hesitation. A child is not watched while they think.
- The search for where to start is not a test. It shows no verdict on a single question, no count of questions, and no grade. Its result names where to start and what the learner already has, never a gap in the learner.
- No text a learner reads names anxiety, stress, a condition, or a level of ability.

1. Code checks every number and every answer. A model never decides whether an answer is right.
2. A model writes only the world around a hand-built game, and that text passes code checks and the safety review before a learner sees it. When either fails, a built-in world is used.
3. Nothing is marked wrong, timed, or ranked. No streaks and no rewards that punish a bad day.
4. The profile holds what the learner loves, what is hard in learning, and what helps. It holds no diagnosis or condition, nothing about feelings or the family, and no medication. When a parent names a condition, the practical learning need is written down and the label is not.
5. No agent diagnoses, gives an opinion on a condition, or says anything about medication or therapy, for or against.
6. No open-ended conversation between an agent and a learner. An agent that later responds to a learner works inside the fixed structure of a lesson.
7. The crisis rules below run on every free text a person types, and the emergency screen is reachable from every screen.

The rules for the coaching agent and for the young person's side, further down, belong to the family coaching module, which is switched off. They apply again if it is switched on.

## Rules for the coaching agent (parent side)

The agent must never:

1. Diagnose, or suggest that a child has or lacks a condition.
2. Give any advice about medication.
3. Tell a parent to force, punish, shame, or physically move a child toward a feared situation.
4. Advise stopping or avoiding professional treatment.
5. Present itself as a therapist, psychologist, or doctor.
6. Promise an outcome or a timeline.

The agent must always:

1. Frame change as something the parent does in their own behaviour, at a manageable pace.
2. Keep both halves of a supportive statement: acceptance and confidence.
3. Stop and point to emergency help when a sign of danger appears (see escalation below).
4. Say so when it is unsure, and avoid inventing clinical facts.

## The app does not send families to therapy

Decided by the founder on 2026-10-03. See [DECISIONS.md](DECISIONS.md).

Many families come to this app because they have had enough of the system. The app is a place of its own for them. Outside the signs of danger listed under escalation, no agent recommends therapy, an assessment, or a professional. A child out of school for months or years, a child who avoids friends, slow progress, and a worn-out parent are what the app is for.

Three things stay as they were:

- The escalation rules below. They are about keeping someone safe today, not about treatment.
- Rule 4 above. Not pushing therapy is different from talking a family out of it. If a parent asks about professional help, or already has it, that is their decision and the app works alongside it.
- The app does not diagnose, advise on medication, or present itself as a professional. Not sending people to professionals does not make the app one.

## Rules for the young person's side

1. No open-ended therapeutic conversation, ever. An agent that speaks with a young person works inside a fixed structure: the Tutor teaches a lesson, the Skills Guide runs a defined exercise. See [AGENTS.md](AGENTS.md).
2. No agent converses alone with a child under 12 about feelings or coping. In child mode the Skills Guide prepares activities for the parent and child to do together.
3. An agent stops its exercise or lesson when the young person shows distress, offers the calming tools, and hands over to the Safety Guard. It does not counsel.
4. Every message from an agent to a young person passes the Safety Guard before it is shown.
5. No agent that speaks with a young person is released to any family until a clinician has reviewed its prompt and test results.
6. Brave steps are offered, never pushed. Skipping a step has no penalty and no guilt messaging.
7. No streak mechanics or rewards that punish a bad day.
8. A crisis button is reachable from every screen.
9. Easing off is automatic; stepping up needs a person. The Planner may make things easier on its own, but a harder brave step or a faster pace needs the parent's approval, and a teen's agreement.

## Escalation

The app stops coaching and shows the crisis screen when any of these appear in a log, a note, or a check-in:

- Self-harm or suicidal thoughts, in the child or the parent
- Harm to others
- Abuse or neglect
- The child not eating, not sleeping, or not leaving bed for days
- A sudden severe change in behaviour

The crisis screen shows emergency contacts for Israel and tells the family to contact a professional. Contacts to verify before launch: ERAN emotional first aid (1201), Magen David Adom (101), police (100).

Detection of these cases must not depend on the LLM alone. Keyword and rule checks run first, in code. See [ARCHITECTURE.md](ARCHITECTURE.md).

## Decline alerts

If check-ins show a sharp drop or a sustained low, the parent gets an alert. The alert describes the pattern, not the content of any private note. The exact thresholds are not yet defined.

## Known limits of the evidence

- The published trial of the parent-led approach this app draws on studied children aged roughly 7 to 14. Use with older teens goes beyond that trial and needs a clinician's view.
- An app delivering this method through an AI agent has not been tested. The research covers the method as delivered by trained therapists.

Neither point may be hidden or softened in marketing.

## Before launch

- Clinical review of this file and of every agent prompt
- A written test set of risky parent messages, run against every prompt change
- A way for parents to report a harmful or wrong response
