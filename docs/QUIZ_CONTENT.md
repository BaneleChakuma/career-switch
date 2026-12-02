# Quiz content

The clarity quiz is data, not code. Its wording, order and role tags live in `assets/quiz/questions.json`, so they can change after tester feedback without touching a widget. The app loads it with `loadQuiz` (`lib/features/quiz/data/quiz_repository.dart`) and checks it with `parseQuiz` (`lib/features/quiz/domain/quiz_parser.dart`, pure Dart). A unit test loads the real file on every CI run.

## Shape

```jsonc
{
  "version": 4,                       // bump when wording or scoring meaning changes
  "roles": [
    { "id": "qa", "name": "QA Tester", "summary": "Checks that apps and websites work…" }
  ],
  "sections": [                       // shown in this order
    { "id": "why_you_want_to_switch", "title": "Why you want to switch" }
  ],
  "questions": [                      // asked in this order
    {
      "id": "q06",
      "section": "work_you_d_enjoy",  // must match a section id
      "type": "rating",               // "single" | "multi" | "rating"
      "text": "Test a new app before launch and write down every bug you find.",
      "hint": "How would you feel doing this as part of your job?",  // optional
      "max": 3,                       // multi only, required there: most options a person can pick
      "options": [
        { "id": "q06_a", "label": "I'd enjoy it",
          "tags": [{ "role": "qa", "weight": 3 }, { "role": "ai_trainer", "weight": 1 }] },
        { "id": "q06_b", "label": "Not sure" },
        { "id": "q18_f", "label": "Something else", "other": true }
      ]
    }
  ]
}
```

| Field | Required | Meaning |
|---|---|---|
| `version` | yes | Integer. Saved with answers later, so old answers can be read with the right meaning. |
| `roles[].id` | yes | Short slug used in option tags (`qa`, `data`, `support`, `ux`, `dev`, `cyber`, `sysadmin`, `ba`, `devops`, `ai_trainer`). Must match the core roles in `assets/roles/roles.json`. |
| `roles[].name`, `summary` | yes | Shown on the matches screen (#16). |
| `sections[].id`, `title` | yes | `title` is shown above each question. |
| `questions[].type` | yes | `single`: pick one. `multi`: pick up to `max`. `rating`: pick one on a short scale, usually with a `hint`. |
| `questions[].hint` | no | Short helper line under the question. |
| `questions[].max` | multi only | At least 1, and no more than the number of options. |
| `options[].tags` | no | `[{ "role": "<id>", "weight": 1–3 }]`: the roles this answer counts towards. 3 = "I'd enjoy this work", 2 = a clear sign, 1 = a light sign (see `docs/matching.md`). Options without tags (such as "Not sure") count for nothing. |
| `options[].other` | no | `true` shows an optional "What do you do?" text box (up to 120 characters) when picked. |

## Rules the loader enforces

A broken file fails loudly (a `QuizFormatException` naming the bad id) instead of showing a half-working quiz:

- ids are unique: roles, sections, questions, and options across the whole file
- every question's `section` exists, and every tagged `role` exists
- `type` is one of the three above; `multi` has a `max` between 1 and its option count
- every question has at least 2 options
- a tag's `weight` is a whole number from 1 to 3, and an option tags each role at most once
- the old single `role`/`weight` fields on an option are refused (they were replaced by `tags` in version 4)

## Editing the questions

1. Edit `assets/quiz/questions.json` and keep the plain-English style: no slang or idioms (many testers speak English as a second language). Plain English wins over any earlier wording, including the prototype's.
   - Question and option ids are stable keys, not positions: saved answers and the persona tests refer to them. A new question gets the next unused id (q31, q32…) wherever it sits in the order; don't renumber the others.
2. Run `flutter test test/features/quiz test/features/matching`. The real-asset test checks the file still loads, still has the expected number of questions (at most 36), and that every role is reached from at least 6 questions. The persona tests check that ten realistic people still get their role in the top 3. Update the question count on purpose if you add or remove questions.
3. If you change what an answer *means* (not just its spelling), bump `version`. A saved, unfinished quiz from an older version starts fresh (#121).
4. **This file is the source of truth.** The [clickable prototype](https://claude.ai/artifact/4x3HdDz7JuUyUpVHQtWRtn) (`project/Quiz-Q1.dc.html`) follows it, not the other way round: after a wording change, update the prototype's question list to match.
