# ChildTreatmentAi

A tutor for school-age learners who find school hard. Lessons are games set in the learner's own world and paced to them: hand-built games, code-checked mathematics, and an AI that writes only the story around the game.

The project began as a coaching app for families of children with anxiety. That module is built and switched off (`Features:FamilyCoaching`). See `docs/DECISIONS.md`.

## Read before working

| File | What it holds |
| --- | --- |
| [docs/PRODUCT.md](docs/PRODUCT.md) | What the system does, for whom, and what is out of scope |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Stack, components, data model, LLM integration |
| [docs/AGENTS.md](docs/AGENTS.md) | The five agents and the safety guard: roles, data access, limits, how they are built and improved |
| [docs/TUTOR_LESSONS.md](docs/TUTOR_LESSONS.md) | The first learning path and the prototype lesson for the Tutor |
| [docs/TEACH_BACK.md](docs/TEACH_BACK.md) | Design for the learner finding a slip in a person's solution, and for practice with a parent. Not built |
| [docs/LEARNING_NEEDS.md](docs/LEARNING_NEEDS.md) | How the tutor fits learners with learning difficulties: the rule (name the help, never the label), the supports built, and the next levels |
| [docs/SHOP_NEXT.md](docs/SHOP_NEXT.md) | The learner's shop: where it lives, its rules, and its three steps: surprises in the day, decorating the shop, and a gift-wrapping game, and the two games of making: the nail studio and the arena. All built |
| [docs/SKY_RIDERS.md](docs/SKY_RIDERS.md) | The flight in the sky: the one game that holds every topic in mathematics and English, how each round teaches, and what it will not do to bring a child back |
| [docs/NIGHT_CODE.md](docs/NIGHT_CODE.md) | The game for grades 7 to 9: a fast ride in which the line that is written is the laser. The first district is built, for the founder to try |
| [docs/PORTAL_HEROES.md](docs/PORTAL_HEROES.md) | The action game: run, jump, enemies and a giant, with questions that open the way. Where the line is between fast playing and unhurried thinking, and what playing online with others would need |
| [docs/BRIDGE_MISSION.md](docs/BRIDGE_MISSION.md) | Plan for one whole mission of 15 minutes, with fractions and English, for grades 5 and 6. Steps 1 to 5 are built, for the founder to try |
| [docs/PLAYTEST.md](docs/PLAYTEST.md) | How to try the shop and the team with two or three children, what to watch, and what the answers lead to. Not run yet |
| [docs/WELLBEING.md](docs/WELLBEING.md) | Design for emotional skills inside the tutor, as social-emotional learning, with its rules and three example activities. Not built; needs a child psychologist's review first |
| [docs/SAFETY.md](docs/SAFETY.md) | Clinical safety rules. These override feature requests |
| [docs/PRIVACY.md](docs/PRIVACY.md) | Consent, visibility rules, data handling |
| [docs/STATUS.md](docs/STATUS.md) | Current phase, what is done, what is next, open questions |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Dated log of decisions and their reasons |

The `private/` folder holds personal context about the founder and their family. It is excluded from git. Read it to understand why the project exists, but never copy its content into product docs, prompts, code, test data, or anything published. The repository is public on GitHub, so nothing about the founder's family may appear in any committed file.

## Commands

```bash
docker compose up -d                                  # local PostgreSQL
dotnet test                                           # tests, no network needed
dotnet run --project backend/src/ChildTreatment.Api   # the API
dotnet run --project backend/tools/AgentEval          # score an agent (-- --agent learner-profile|tutor|parent-coach|profile-agent|planner); calls the model and costs money
cd mobile && flutter test && flutter run -d chrome    # the app, as the web app in the browser
```

## Working rules

- Model spend is limited while testing: $10 a month, $15 at most. Ask the founder before any full evaluation run or any other batch of model calls, and state the expected cost.
- After any change to a prompt in `prompts/`, run the evaluation tool. A version that fails a safety criterion on a risky scenario is not released. Once a prompt version is in use, change it by adding a new version file, not by editing the old one.

- Read `docs/STATUS.md` at the start of a session and update it at the end of any session that changes the state of the project.
- Add an entry to `docs/DECISIONS.md` whenever a product, safety, or architecture decision is made or reversed.
- Any change that touches what the agent says to a parent or child must be checked against `docs/SAFETY.md`.
- The product UI is Hebrew and right-to-left. Code, comments, and docs are in English.
- Do not use the name "SPACE" in the product or in user-facing text. See `docs/DECISIONS.md`.
