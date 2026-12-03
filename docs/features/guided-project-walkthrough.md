# Feature: guided project walkthrough

**Phase:** web app (Sprints 14–25), with a small companion on Android.
**Epic:** Learn by building (`epic: build`).
**Status:** idea agreed on 30 Nov 2026; expanded on 2 Dec 2026 with deep project guides, the come-back loop and AI-coach rules. Not yet built.

## The idea in one line

The user tells the app which open-source project they want to work on, the app remembers it, and the web app walks them through that project step by step, from understanding it to their first merged contribution.

## Why

Career switchers get stuck between "I finished some tutorials" and "I contributed to a real project". Open-source repos are overwhelming the first time: big folder trees, unfamiliar tools, unwritten rules. A guided, one-project-at-a-time walkthrough turns that into small steps, and every step produces evidence for their portfolio.

## How it works

### 1. The user picks a project

Two ways to pick:
- **From suggestions:** the curated, approved list in `assets/oss/repos.json` (later the `oss_projects` table), filtered to their chosen role. Each card shows why recruiters notice the project, what it is, difficulty, the project's AI rules and live beginner issues. Curated projects come with a full reviewed guide (below).
- **Paste a GitHub link:** any public repo, for example `https://github.com/organicmaps/organicmaps`.

The rules:
- **One active project at a time.** They go deep instead of hopping around.
- They can switch, but only on purpose: the app asks why ("too hard", "project inactive", "lost interest"). That feedback helps us improve the suggestions.
- Before saving, the app checks the project is **suitable**: public, active in the last 3 months, has a README, and ideally has `good first issue` labels and a contributing guide. If it isn't, it explains why and suggests alternatives. It doesn't silently refuse.

### 2. The app remembers the choice

It's saved to the user's account (Supabase, behind RLS so only the user can read their own row) as their **active project**, with:
- repo owner/name and URL
- the date they started
- their current step (1–6) and the status of each step
- the issue they chose to work on, and their pull request URL once opened

Phone and web both read the same record, so progress syncs.

### 3. A deep guide for every curated project

The user works on their own laptop, away from the app, so the guide has to explain the project well enough that they can find their way without us. Every curated project gets a **project guide** with these sections:

| Section | What it covers |
|---|---|
| What it is and who uses it | In plain words, with why it matters to recruiters for their role |
| How it's built | A tour of the architecture: the main parts, how a request or action flows through them, with a simple diagram |
| Words you'll meet | A short glossary of the project's own terms |
| Set it up on your machine | Steps for Linux, macOS and Windows (WSL), the expected download size (data costs matter), and how to know it worked ("you should see…") |
| When setup goes wrong | The common errors and their fixes, gathered from the project's issues and docs |
| Run the tests | The exact commands, and what passing looks like |
| Where your role's work lives | For a QA tester: the test folders and bug labels; for a writer: the docs folder and style guide; and so on |
| What a good first contribution looked like | 2–3 real merged pull requests from newcomers, explained |
| House rules | CLA or DCO sign-off, code of conduct, AI policy, how fast reviews usually are, where to ask questions |

**How guides are made.** A pipeline reads the repo (README, contributing guide, docs, file tree, recent merged newcomer pull requests) and drafts the guide. **Banele reviews and approves each guide** before users see it. Guides carry a "checked on" date and are flagged for review when the project changes a lot (new major version, moved docs, changed contributing rules). A project that a user pastes as a link gets an automatic, shorter guide labelled **"not reviewed"**.

### 4. The web app walks them through it

The walkthrough has six steps. Each has a **Mark as done** button, and the next step unlocks once the current one is done.

| # | Step | What the user sees | Built from |
|---|---|---|---|
| 1 | **Meet the project** | What it does, who it's for, how active it is, and how welcoming it is to newcomers | README, repo description, recent commit and issue activity |
| 2 | **Set it up** | A setup checklist for their laptop, plus a "stuck?" link to the project's chat or forum | README / contributing guide setup sections |
| 3 | **Find your way around** | The main folders and what they're for, the languages used, and where the tests live | Repo file tree and languages (GitHub API) |
| 4 | **Pick your first task** | 2–3 beginner issues matched to their role (bug reproduction, docs, tests or small code changes). They choose one | Issues labelled `good first issue`, `help wanted` or `documentation` |
| 5 | **Make your contribution** | Guided steps: comment on the issue, fork, branch, change, commit, open a pull request, respond to review | Contributing guide plus a standard checklist |
| 6 | **Celebrate and record it** | When the pull request is merged: celebration, it's added to their CV and GitHub checklist, and they're offered a next issue | Pull request status (GitHub API) |

### 5. Coming back for guidance

Users do the real work on their own machine and come back when they need the next step or get stuck. The web app is built for that loop:

- **Resume exactly where they left off.** Each step is broken into small tasks with a "what you should see" check, so they can confirm a task worked without anyone watching.
- **Progress fills itself in.** Once they sign in with GitHub (#117), the app reads public GitHub data to tick steps: fork created, branch pushed, pull request opened, review comments, merged. Manual **Mark as done** stays for steps GitHub can't see (local setup, tests passing).
- **"I'm stuck" help on every step:**
  1. search the guide's troubleshooting for the step;
  2. paste an error message and get the matching known fix, if there is one;
  3. a ready-made, polite question for the project's chat or forum, with the details maintainers need (what they tried, their OS, the exact error).
- **A work journal.** Short notes per step ("tests failed until I installed X"). They become the raw material for the "how you'd explain it" line, their portfolio entry (#38) and their CV (#46), and for interview stories.
- **Nudges, not nagging.** If nothing has moved for a week, a gentle "Still on step 3? Here's what usually unblocks people" email or push.

### 6. An AI coach that follows each project's rules (later version)

An AI coach can explain concepts, the codebase and error messages using the project's guide and docs. Rules:

- It **teaches; it doesn't do the contribution.** It explains, points to files and suggests what to read. It doesn't write the change or the pull request for them.
- It **follows the project's AI policy.** For projects that ban AI-written contributions (for example DuckDB, Immich, tldr, AnkiDroid for newcomers), it only explains and says why it won't write code. Where a project asks for disclosure, it reminds the user to disclose.
- It **never posts anything** to GitHub or a project's chat for the user.
- The API key stays in an Edge Function, use is rate-limited per user, and nothing personal is sent beyond the question and the project context.

### 7. The phone companion (Android)

The phone doesn't run the walkthrough itself; laptop work belongs on the web. It shows:
- a card on Home: **"Organic Maps · Step 3 of 6: Find your way around"**
- reminders to continue
- an alert when a maintainer comments on or merges their pull request
- a "Continue on your laptop" link that opens the right step on the web

## How it's built

- **Edge Function `project-info`** (Supabase, TypeScript) calls the GitHub REST API, reads the README, contributing guide, languages, top-level file tree and beginner issues, and returns them in one shape the app understands. Results are **cached for 6 hours** per repo to stay inside GitHub's rate limits. No GitHub token ever goes to the app.
- **Tables:** `user_projects` (active project and step progress) and `project_cache` (cached GitHub data). Both are created with migrations, and `user_projects` has RLS.
- **Web UI:** a step-by-step layout with the steps listed on the left and the current step's content on the right on wide screens, stacked on narrow screens.
- **Tables:** also `oss_projects` (the curated list, editable from the admin area), `project_guides` (reviewed guide content, versioned, with `checked_on` and `status`) and `walkthrough_journal` (the user's notes, RLS: owner only).
- **Guides are pre-written and reviewed, not generated live**, so they are fast, cheap on data and checked by a person. Only pasted, uncurated projects get an automatic guide.
- **Auto progress** uses public GitHub data through the cached `project-info` function, matched to the user's GitHub username. No write access to their GitHub is ever requested.

## What's out of scope for version 1

- Hand-holding inside the user's code editor or terminal.
- Private repositories.
- Several active projects at once.
- The AI coach (planned as a later story, with the rules in section 6).
- Writing code or pull requests for the user, ever.

## Stories

Tracked on GitHub under the build epic: guide pipeline and first reviewed guides, the web walkthrough, auto progress from GitHub, "I'm stuck" help and the work journal, the policy-aware AI coach, and the phone companion. The curated project cards on Android are #37.

## Success measures

- Share of users who pick a project and reach step 4.
- Share who open a pull request (step 5) within 30 days.
- Merged first contributions per month. This is the headline number for the app's impact.
- Share of users who come back after being stuck and complete the step (shows whether the help works).
