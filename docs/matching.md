# How matches are scored

The scoring engine turns someone's quiz answers into a ranked list of roles. It lives in `lib/features/matching/domain/match_scorer.dart`. It's pure Dart and a pure function: the same quiz and answers always give the same result, so it can be unit tested without Flutter and reused by the web app.

## Role tags and weights

Each answer option in `assets/quiz/questions.json` can carry a role tag and a weight (see `docs/QUIZ_CONTENT.md` for the file's shape):

```jsonc
{ "id": "q06_a", "label": "I'd enjoy it", "role": "qa", "weight": 2 }
```

- `role` is the role the answer points towards. Options such as "Not sure" have no role and add nothing.
- `weight` is how strongly it points there. It's `1` unless the content says otherwise. The "Work you'd enjoy" questions use `2`, because saying you'd enjoy the actual work is the strongest signal in the quiz.

## The score

For each role:

1. **Points earned**: add up the weights of every picked option tagged with that role.
2. **Most possible points**: for each question, take the most that role could earn from it, then add them all up.
   - Single and rating questions allow one pick, so they count the role's best option.
   - Multi questions count the role's best `max` options added together, because that's how many can be picked. For example, q19 allows 3 picks and has two `support` options, so support can earn 2 there.
3. **Score** = points earned ÷ most possible points, as a whole number from 0 to 100. A role that no option tags scores 0.

Dividing by each role's own maximum keeps the quiz fair to roles that fewer questions point to. Cyber can be reached from 6 questions and dev from 11, so comparing raw points would bury cyber.

Worked example: picking "I'd enjoy it" on q06 (`qa`, weight 2) and "Find exactly where it went wrong" on q13 (`qa`, 1) earns QA 3 points. QA's most possible from the whole quiz is 12, so its score is 3 ÷ 12 = 25.

## Ranking and labels

- Every role is returned, highest score first.
- Roles with the same score keep the order they have in the `roles` list of the content file. Dart's `List.sort` isn't guaranteed to be stable, so the engine breaks ties on that position explicitly.
- The top three are labelled **Best fit**, **Strong fit** and **Worth exploring** (`MatchFit`).

## Keeping it honest

- `test/features/quiz/data/quiz_asset_test.dart` fails CI if any role can be reached from fewer than 6 questions.
- `test/features/matching/domain/persona_scenarios_test.dart` answers every real question as six realistic people (Thandi in admin, Sipho in retail, and others). Each must have their expected role in their top 3, and every role must be in someone's top 3. If a wording or weight change moves someone out, the test fails, so the change has to be made on purpose: update the persona or rethink the change.
- Answers to the "What matters to you" and "Your reality" sections (time, device, budget, how soon) don't affect the score yet. They're for the learning plan and later filters. The learning-budget question (q32) is deliberately untagged: money says nothing about which role fits someone.
- The maths question (q31) points mainly to Data Analyst (weight 2), and lightly to QA and Junior Developer (1 each). Until multi-role tags arrive in #150, each answer can carry only one role, so "everyday sums" counts for QA and "logic puzzles" for dev. No answer counts against anyone: "I prefer work with very few numbers" simply adds nothing.
