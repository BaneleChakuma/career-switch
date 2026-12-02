# How matches are scored

The scoring engine turns someone's quiz answers into a ranked list of roles. It lives in `lib/features/matching/domain/match_scorer.dart`. It's pure Dart and a pure function: the same quiz and answers always give the same result, so it can be unit tested without Flutter and reused by the web app.

## Role tags and weights

Each answer option in `assets/quiz/questions.json` carries a list of **tags**: the roles it counts towards, and how strongly (see `docs/QUIZ_CONTENT.md` for the file's shape):

```jsonc
{ "id": "q19_e", "label": "Found a shortcut for a boring task",
  "tags": [{ "role": "dev", "weight": 2 }, { "role": "devops", "weight": 2 }] }
```

| Weight | Meaning | Used for |
|---|---|---|
| **3** | "I'd enjoy this work" | The "I'd enjoy it" answer of each role's own question in **Work you'd enjoy** (q06–q11, q33–q36). Saying you'd enjoy the actual work is the strongest sign in the quiz. |
| **2** | A clear sign | An answer's main role, such as "Sudoku" → Data Analyst. |
| **1** | A light sign | A role the answer also fits, such as "You notice everything" → AI Trainer, or the maths question's QA and dev answers. |

- Options such as "Not sure" have no tags and add nothing. No answer counts *against* a role.
- An option tags each role at most once, with a weight from 1 to 3. The parser rejects anything else, and refuses the old single `role`/`weight` fields so a half-migrated file can't load.

### Why multi-role tags (#150)

Adding 4 core roles (Systems Administrator, Business Analyst, Junior DevOps / Cloud, AI Trainer / Data Annotator) with 6 new questions each would have taken the quiz from 32 to 56 questions. Instead, existing answers that genuinely fit a new role also count towards it. For example, "Found a shortcut for a boring task" now counts for Junior Developer *and* DevOps. Only 4 new questions were added, one "Would you enjoy this?" question per new role, plus one new answer on q05 ("The company's systems stayed online all year"). The quiz is capped at **36 questions**, and a test fails if it grows past that.

**Migration** (content version 3 → 4): every old tag kept its role. Old weight 1 became 2 (a clear sign) and old weight 2 became 3 ("I'd enjoy it"), so the ratio between the two moved from 2:1 to 3:2: enjoying the work still counts most, but less overwhelmingly. Three answers were light signs before and stay at 1: the maths question's QA and dev answers, and q12's "Not for me" → IT Support. The maths question's Data Analyst answer stays at 2.

## The score

For each role:

1. **Points earned**: add up that role's weight on every picked option. One option can add points to several roles.
2. **Most possible points**: for each question, take the most that role could earn from it, then add them all up.
   - Single and rating questions allow one pick, so they count the role's best option.
   - Multi questions count the role's best `max` options added together, because that's how many can be picked. For example, q19 allows 3 picks and has two `support` options, so support can earn 2 there.
3. **Score** = points earned ÷ most possible points, as a whole number from 0 to 100. A role that no option tags scores 0.

Dividing by each role's own maximum keeps the quiz fair to roles that fewer questions point to. AI Trainer can earn at most 8 points and QA 25, so comparing raw points would bury AI Trainer. The flip side: for a role with a small maximum, a few light signs add up quickly. Careful, detail-minded people (Thandi, Precious) score high for AI Trainer even if they're unsure about the AI work itself. Watch for this in tester feedback.

Worked example: picking "I'd enjoy it" on q06 (`qa` 3, `ai_trainer` 1) and "Find exactly where it went wrong" on q13 (`qa` 2) earns QA 5 points and AI Trainer 1. QA's most possible from the whole quiz is 25, so its score is 5 ÷ 25 = 20. AI Trainer's most possible is 8, so 1 point already scores 13.

## Ranking and labels

- Every role is returned, highest score first.
- Roles with the same score keep the order they have in the `roles` list of the content file. Dart's `List.sort` isn't guaranteed to be stable, so the engine breaks ties on that position explicitly.
- The top three are labelled **Best fit**, **Strong fit** and **Worth exploring** (`MatchFit`).

## Keeping it honest

- `test/features/quiz/data/quiz_asset_test.dart` fails CI if any role can be reached from fewer than 6 questions.
- `test/features/matching/domain/persona_scenarios_test.dart` answers every real question as ten realistic people (Thandi in admin, Sipho in retail, Bongani the office "IT person", Precious the call-centre quality checker, and others). Each must have their expected role in their top 3, and every role must be in someone's top 3. If a wording or weight change moves someone out, the test fails, so the change has to be made on purpose: update the persona or rethink the change.
- Answers to the "What matters to you" and "Your reality" sections (time, device, budget, how soon) don't affect the score yet. They're for the learning plan and later filters. The learning-budget question (q32) is deliberately untagged: money says nothing about which role fits someone.
- The maths question (q31) points mainly to Data Analyst (weight 2), and lightly to QA, Business Analyst ("everyday sums") and Junior Developer ("logic puzzles"), 1 each. No answer counts against anyone: "I prefer work with very few numbers" simply adds nothing.

## The role catalogue

`assets/roles/roles.json` lists every role the app knows about. It's read by `parseRoleCatalogue` (`lib/features/roles/domain/role_catalogue.dart`) for the roles, and by `parseRoleSalaries` for pay. Each role has:

| Field | Core | Explore | Meaning |
|---|---|---|---|
| `tier` | `core` | `explore` | Core roles are scored by the quiz and must match its `roles` exactly (same ids, same names). Explore roles aren't in the quiz, which keeps it short. |
| `name`, `family`, `description` | required | required | `family` is one of the `families` ids. The description is plain language, for the role page. |
| `howToGetIn` | optional | required | One line on how people usually get in. |
| `relatedCore` | not allowed | 1–2 ids | The core roles it's closest to. |
| `salaryZar` | required | optional | See `docs/salary-data.md`. An explore role without it shows "Pay range coming soon", so explore roles never block validation. |

`everyRoleNotes` holds notes shown on every role page. The translation route lives there: speaking another language is a way into any role, not a role of its own.

## Also worth a look

`alsoWorthALook` (`lib/features/matching/domain/also_worth_a_look.dart`) picks up to 3 explore roles to show under the top matches:

1. Only explore roles whose `relatedCore` includes one of the **top 3** core matches count.
2. A role related to a better match comes first: related to the 1st match beats related to the 2nd.
3. Then, a role related to more of the top 3 comes first.
4. Then, the order in `roles.json`.

For example, someone whose top 3 is Junior Developer, UX Designer, Data Analyst sees Front-end / Web Developer first (related to dev and ux, two of the top 3), then Mobile App Developer and Community Manager / DevRel (each related to dev only, in file order).

`test/features/roles/data/role_catalogue_asset_test.dart` checks that every core role has at least one related explore role, so nobody gets an empty list.

## "Because you chose" (#17)

Each top match quotes up to 2 of the person's own answers that pointed to it (`reasonsFor` in `lib/features/matching/domain/why_you_fit.dart`):

- Only clear signs count: a tag of weight 2 or 3. A weight-1 tag nudges the score but is too weak to give as the reason.
- Strongest first, then in question order.
- For a "How would you feel doing this?" question, it quotes the activity (the text up to the first comma or full stop), because "I'd enjoy it" means nothing on its own. Otherwise it quotes the answer.
- It never quotes an answer that wasn't picked, or the free "Something else" text.
- If no answer clearly pointed to the role, the card says "Few of your answers pointed here yet" instead of inventing a reason.

The wording is `becauseYouChose` and `fewAnswers` in `assets/results/results_copy.json`.
