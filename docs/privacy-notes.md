# Privacy notes

Running notes for the POPIA consent and privacy work (Sprint 4). Add to this whenever a decision affects where personal data goes.

## Where data is stored

- **Supabase (database and auth):** projects `career-switch-dev` and `career-switch-prod`, both in **London (eu-west-2)**. Created 30 Nov 2026.
- Supabase has no data centre in Africa, so South African users' personal information is stored outside South Africa.
- London was picked for the lowest latency from South Africa. The UK's data protection law (UK GDPR) closely mirrors POPIA's conditions.

## What this means for Sprint 4

- POPIA section 72 allows transfers abroad when the recipient is bound by law giving "adequate" protection, or when the user consents. The consent screen should say plainly that data is stored in the UK, and why.
- The privacy policy should name Supabase as a processor and the UK as the storage location.
- Prod should hold real users' data only. Testing uses dev (see `--dart-define-from-file=env/dev.json`).

_Not legal advice. Check with someone qualified before launch._

## Consent (#18, built Dec 2026)

- **Two separate questions**, because POPIA expects consent to be specific:
  - **Help us improve** (anonymous usage events through PostHog, plus crash reports through Sentry). Asked once, when the quiz is first opened from Welcome. Until the person says yes, nothing is sent.
  - **Save your results** (account data stored by Supabase in London). Asked when "Start this plan" is tapped. "Not now" keeps everything on the phone, and tapping the button again asks again.
- Closing a sheet without choosing decides nothing.
- **Kept on the phone** (`SharedPreferences`, key `consent`) as a `ConsentRecord`: for each purpose, yes or no, the policy version and the time (UTC). When accounts arrive (#21, #23), the record is sent with the new account.
- **Policy version:** `policyVersion` in `assets/legal/privacy.json`. Raise it whenever what we collect changes. Everyone is then asked again, and an old yes no longer counts.
- **Privacy policy:** `/privacy`, linked from Welcome, from both sheets and from Profile (#119).
- **Contact email:** still empty. `tool/check_release_content.dart` fails the release workflow until it is filled in.
- **Retention promised in the policy:** usage events up to 1 year, crash reports up to 90 days. When creating the PostHog and Sentry projects, pick the **EU** region and set retention to match.

## Analytics and crash reports (#19, #20, #129)

See `docs/analytics-and-crashes.md`: what is sent, the three consent checks, scrubbing, and the Google Play Data safety answers. PostHog's project is in the **EU** (`eu.i.posthog.com`) with IP anonymising on. Create Sentry in the **EU (Frankfurt)** region.

## Account emails and names (#21, #194, policy version 2)

- **Names:** sign-up stores first and last name in the Supabase user's metadata (`first_name`, `last_name`), next to the email address. The policy didn't mention names, so it was raised to **version 2** (Dec 2026): everyone is asked again, and an old yes no longer counts.
- **Gmail sends auth emails:** sign-up codes go out through careerswitch.za@gmail.com, so Google processes the recipient's email address. The policy now says so. When auth email moves to Resend (#195), update the policy and raise the version again.


## Saved results (#23)

- **Where:** the `user_results` table in Supabase (London), one row per account: the finished quiz (including anything typed under "Something else"), the top matches, the chosen role, and the yes to "Save your results?" (policy version and time).
- **When:** only for a signed-in person who agreed. Without a yes, nothing is uploaded. An unfinished quiz stays on the phone.
- **Who can read it:** only that account, enforced by row level security (`supabase/tests/database/user_results.test.sql`).
- **Deletion:** the row goes when the account is deleted (#131).
- **A new phone** takes the consent saved with the account, so the person isn't asked twice.
