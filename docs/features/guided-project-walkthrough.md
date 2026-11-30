# Feature: guided project walkthrough

**Phase:** web app (Sprints 13–24), with a small companion on Android.
**Epic:** Learn by building (`epic: build`).
**Status:** idea agreed on 30 Nov 2026, not yet built.

## The idea in one line

The user tells the app which open-source project they want to work on, the app remembers it, and the web app walks them through that project step by step, from understanding it to their first merged contribution.

## Why

Career switchers get stuck between "I finished some tutorials" and "I contributed to a real project". Open-source repos are overwhelming the first time: big folder trees, unfamiliar tools, unwritten rules. A guided, one-project-at-a-time walkthrough turns that into small steps, and every step produces evidence for their portfolio.

## How it works

### 1. The user picks a project

Two ways to pick:
- **From suggestions:** a short list of beginner-friendly projects that match their chosen role (for example, a QA Tester sees projects with good bug-reporting practices).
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

### 3. The web app walks them through it

The walkthrough has six steps. Each has a **Mark as done** button, and the next step unlocks once the current one is done.

| # | Step | What the user sees | Built from |
|---|---|---|---|
| 1 | **Meet the project** | What it does, who it's for, how active it is, and how welcoming it is to newcomers | README, repo description, recent commit and issue activity |
| 2 | **Set it up** | A setup checklist for their laptop, plus a "stuck?" link to the project's chat or forum | README / contributing guide setup sections |
| 3 | **Find your way around** | The main folders and what they're for, the languages used, and where the tests live | Repo file tree and languages (GitHub API) |
| 4 | **Pick your first task** | 2–3 beginner issues matched to their role (bug reproduction, docs, tests or small code changes). They choose one | Issues labelled `good first issue`, `help wanted` or `documentation` |
| 5 | **Make your contribution** | Guided steps: comment on the issue, fork, branch, change, commit, open a pull request, respond to review | Contributing guide plus a standard checklist |
| 6 | **Celebrate and record it** | When the pull request is merged: celebration, it's added to their CV and GitHub checklist, and they're offered a next issue | Pull request status (GitHub API) |

### 4. The phone companion (Android)

The phone doesn't run the walkthrough itself; laptop work belongs on the web. It shows:
- a card on Home: **"Organic Maps · Step 3 of 6: Find your way around"**
- reminders to continue
- an alert when a maintainer comments on or merges their pull request
- a "Continue on your laptop" link that opens the right step on the web

## How it's built

- **Edge Function `project-info`** (Supabase, TypeScript) calls the GitHub REST API, reads the README, contributing guide, languages, top-level file tree and beginner issues, and returns them in one shape the app understands. Results are **cached for 6 hours** per repo to stay inside GitHub's rate limits. No GitHub token ever goes to the app.
- **Tables:** `user_projects` (active project and step progress) and `project_cache` (cached GitHub data). Both are created with migrations, and `user_projects` has RLS.
- **Web UI:** a step-by-step layout with the steps listed on the left and the current step's content on the right on wide screens, stacked on narrow screens.
- **Version 1 uses the project's own text** (README and contributing guide sections) plus our hand-written guidance for each step. **Later:** AI-written plain-language summaries of each step, cached per project.

## What's out of scope for version 1

- Hand-holding inside the user's code editor or terminal.
- Private repositories.
- Several active projects at once.
- AI summaries (planned as a later story).

## Success measures

- Share of users who pick a project and reach step 4.
- Share who open a pull request (step 5) within 30 days.
- Merged first contributions per month. This is the headline number for the app's impact.
