# Salary data

How the "Typical starting pay" ranges are researched, stored, shown and kept up to date. Data: `assets/roles/roles.json`. Wording: `assets/pay/pay_copy.json`. Code: `lib/features/pay/`.

Salaries change, and single numbers mislead someone deciding whether to switch careers. So pay is stored as a **range**, with its **sources** and the **month it was checked**, and the app says plainly that it's rough.

## Sources

Checked in **Dec 2026**. All figures are entry level and monthly (annual figures ÷ 12).

| Role | Source | Figure used | Sample | Page updated |
|---|---|---|---|---|
| Data Analyst | [PayScale: Data Analyst](https://www.payscale.com/research/ZA/Job=Data_Analyst/Salary) | <1 year: R209,476/yr = R17,456/mo (total pay) | 89 salaries | Nov 2026 |
| Data Analyst | [Indeed: Junior data analyst](https://za.indeed.com/career/junior-data-analyst/salaries) | R12,824/mo (base) | 27 salaries | Nov 2026 |
| IT Support | [PayScale: Support Technician, IT](https://www.payscale.com/research/ZA/Job=Support_Technician%2C_Information_Technology_(IT)/Salary) | <1 year: R97,784/yr = R8,149/mo (total pay) | 24 salaries | Nov 2026 |
| IT Support | [PayScale: Computer / Network Support Technician](https://www.payscale.com/research/ZA/Job=Computer_%2F_Network_Support_Technician/Salary) | <1 year: R100,314/yr = R8,360/mo (total pay) | 23 salaries | Apr 2026 |
| IT Support | [Indeed: Junior IT Technician](https://za.indeed.com/career/junior-it-support-technician/salaries) | R8,718/mo (base) | 64 salaries | Oct 2026 |
| Junior Developer | [OfferZen: Developer salary trends](https://www.offerzen.com/blog/software-developer-salary-south-africa) | 0–2 years: R22,181/mo (gross) | 2,400+ survey respondents (per-band count not given) | Jun 2026 |
| Junior Developer | [PayScale: Junior Software Developer](https://www.payscale.com/research/ZA/Job=Junior_Software_Developer/Salary) | <1 year: R191,331/yr = R15,944/mo (total pay) | 13 salaries | Sep 2026 |
| Junior Developer | [Indeed: Junior developer](https://za.indeed.com/career/junior-developer/salaries) | R18,035/mo (base) | 31 salaries | Nov 2026 |

### Not sourced yet

These roles show **"Pay range coming soon"**. Their entry in `roles.json` is the explicit marker `"salaryZar": { "status": "not_yet_sourced" }`, never a missing field. A missing `salaryZar` fails the tests, so a role can't be forgotten by accident.

| Role | What was found (Dec 2026) | Why it's not enough |
|---|---|---|
| QA Tester | PayScale Test/QA Engineer, <1 year: R14,803/mo (25 salaries, Nov 2026). PayScale Software Tester, <1 year: R12,654/mo (24), but that page was last updated May 2023. | Only one current publisher. Indeed's QA tester figure covers all experience levels, and its junior page has 2 salaries. |
| UX Designer | PayScale UX Designer, <1 year: R17,088/mo (24 salaries, Aug 2026). | Only one publisher. Indeed's UX page covers all levels (15 salaries) with no junior figure. |
| Cybersecurity Analyst | PayScale entry-level page: median R195k/yr (41 profiles), last updated Mar 2023. | Out of date, and every other figure has fewer than 10 salaries: Indeed 5, Indeed "SOC analyst" 4, PayScale Information Security Analyst <1 year 5. |
| Systems Administrator (#150) | PayScale Systems Administrator, <1 year: R148,243/yr = R12,354/mo (19 salaries, Oct 2026). Indeed Junior Systems Administrator: R11,328/mo (4 salaries, Sep 2026). | Only one publisher with 10+ entry-level salaries. Indeed's Systems Administrator page (R22,942/mo, 76 salaries) covers all levels. |
| Business Analyst (#150) | PayScale Business Analyst, IT, <1 year: R256,406/yr = R21,367/mo (23 salaries, Nov 2026). PayScale Business Analyst (Unspecified Type), <1 year: R280,625/yr = R23,385/mo (26, Sep 2026). | Both are PayScale, so one publisher. Indeed's junior URL serves the all-levels page (R40,654/mo, 113 salaries). |
| Junior DevOps / Cloud (#150) | PayScale DevOps Engineer, <1 year: R283,590/yr (7 salaries, Sep 2026). | Fewer than 10 salaries. Indeed has only an all-levels figure (R519,677/yr, 64). PayScale has no Cloud Engineer page for ZA. |
| AI Trainer / Data Annotator (#150) | No page found. Indeed's "AI trainer" URL serves the general "Trainer" page, and its data annotator page doesn't exist. | No source at all yet. |

**Explore roles** (#151) aren't researched yet. They may leave out `salaryZar` entirely and show "Pay range coming soon" (only core roles must carry the explicit marker). Research them when it's easy, using the same rules. Don't block on it.

Career blogs and recruiter salary guides were left out on purpose: they don't say how many salaries they're based on.

## The sample-size rule

- At least **2 sources** per role, from at least **2 different publishers**. Two PayScale job titles count as one publisher. The parser enforces both.
- **Ignore any figure based on fewer than 10 salaries.**
- Prefer entry-level or junior figures. A figure covering all experience levels isn't an entry-level figure, even if it's the only one.
- Note the page's "last updated" date. A page updated more than about 2 years ago doesn't count as current.

## How a range is built

PayScale shows only the 10th, median and 90th percentiles, and those cover *all* experience levels, so there are no real entry-level percentiles to use. Instead:

1. Take each source's entry-level average, as a monthly figure.
2. The range runs from the lowest to the highest of those averages.
3. **Round the low end down and the high end up to the nearest R500.** For IT Support, R8,149–R8,718 becomes **R8,000–R9,000**. The parser rejects amounts that aren't multiples of R500.

So a range is a **rounded spread of entry-level averages**, not the pay that 50% of people earn. That's why the app says "**about**":

> Typical starting pay: about R8,000–R9,000 a month
> Checked Dec 2026 · PayScale, Indeed
> Pay varies by company and city, and isn't a promise.

Part of the spread comes from how sources measure pay:
- **PayScale** reports *total pay*: base plus bonus, tips and overtime.
- **Indeed** reports *base pay* from job adverts.
- **OfferZen** reports *gross monthly salary* from a developer survey, for 0–2 years' experience.

## Regions and fallback

After the quiz, a region step asks "Where are you hoping to find work?": Gauteng, Western Cape, KwaZulu-Natal, Somewhere else in SA, Remote or Not sure. People can also skip it. Region ids: `gauteng`, `western_cape`, `kwazulu_natal`, `other_sa`, `remote`, `not_sure`.

- `payFor(role, region)` returns the region's own range from `byRegion` if there is one, otherwise the **national** range, with a flag saying which was used.
- When it falls back, the screen adds: "This is the national range. We don't have reliable pay data for that area yet." That covers Remote, Not sure and skipped too.
- A regional range is added only if **2 publishers each give a regional entry-level figure from 10+ salaries**. Never build a range from a single regional average: one number has no spread, so the other end would be invented.
- **Today no region qualifies**, so every region falls back to national. PayScale has a Data Analyst entry figure for Johannesburg (R17,707/mo, 39 salaries) and Cape Town (R18,972/mo, 16), but each is a single average from one source.

## Privacy (POPIA)

- The region is a **coarse area** (a province, "elsewhere", "remote"), never a location. No GPS, no address, no city.
- It's **kept on the device only** with `shared_preferences` (key `region`), and never sent to Supabase or analytics.
- It's **optional**: Skip is always offered, and choosing Skip clears any earlier choice.
- It's used for one thing: picking which pay range to show. It isn't a quiz answer and never changes match scores.

If the region is ever synced to an account or sent to analytics, that's a new purpose under POPIA. It needs a consent decision first. Record it in `docs/privacy-notes.md`.

## How to refresh

Every 6 months (1 May and 1 Nov), `.github/workflows/salary-refresh.yml` opens a **"Refresh salary ranges"** issue with the checklist below. It can also be run by hand from the Actions tab. Nothing fails CI when the data gets old: the reminder is the safeguard.

<!-- refresh-checklist:start -->
- [ ] Re-read every source in `docs/salary-data.md` and note each page's figure, sample size and "last updated" date
- [ ] Drop any figure based on fewer than 10 salaries, or from a page more than about 2 years old
- [ ] Rebuild each range from the entry-level averages: lowest to highest, low rounded down and high rounded up to the nearest R500
- [ ] Try again for the roles marked `not_yet_sourced`: **QA Tester, UX Designer, Cybersecurity Analyst, Systems Administrator, Business Analyst, Junior DevOps / Cloud, AI Trainer / Data Annotator**
  - [ ] PayScale (entry level, under 1 year)
  - [ ] Indeed ZA (junior pages)
  - [ ] OfferZen's State of the South African Software Developer Nation report (PDF) and salary posts
  - [ ] Any new source that states its sample size (no recruiter guides or blogs without one)
- [ ] Look for regional figures (Gauteng, Western Cape, KwaZulu-Natal) from 2 publishers with 10+ salaries each. Add `byRegion` only if found
- [ ] Update `assets/roles/roles.json`: ranges, sources and `"checked": "YYYY-MM"`
- [ ] Update the source tables in `docs/salary-data.md`
- [ ] If a role changes between sourced and `not_yet_sourced`, update the list in `test/features/pay/data/pay_assets_test.dart`
- [ ] Run `dart format lib test`, `flutter analyze` and `flutter test`, then open a PR
<!-- refresh-checklist:end -->

## Later: Supabase and admin tools

The JSON file is a first step. With **#79 "Manage roles, pay and timelines"** (Sprint 20), roles and pay move to Supabase tables edited through admin tools, so a refresh doesn't need an app release. The same rules carry over: at least 2 publishers, 10+ salaries, rounded ranges, an explicit not-yet-sourced state, and a checked month. Then they become database constraints and admin-form validation instead of a Dart parser. The app keeps the bundled JSON as an offline fallback.
