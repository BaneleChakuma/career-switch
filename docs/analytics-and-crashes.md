# Analytics and crash reports

How the app uses PostHog (#19) and Sentry (#20), and what keeps them privacy-safe (#129). Read this before adding an event or changing either SDK.

## The rule

**Nothing is sent unless the person said yes to "Help us improve Career Switch?" (#18), under the current privacy policy.** The question is asked once, before the quiz. The same yes covers anonymous usage events and crash reports. A no, or no answer yet, means nothing leaves the phone.

Three layers check this:
- **`ConsentedAnalytics`** drops every event unless `ConsentSession.allows(ConsentPurpose.analytics)` is true.
- **PostHog** starts opted out and is opted in only while consent allows it (`PostHogAnalytics.setAllowed`). `AUTO_INIT=false` in `AndroidManifest.xml` stops the native SDK starting on its own.
- **Sentry's `beforeSend`** returns null (sends nothing) without consent.

## Events (PostHog)

Only these exist (`lib/observability/analytics_event.dart`):

| Event | When | Properties |
|---|---|---|
| `quiz_started` | The quiz is opened from Welcome | `resumed` (true when continuing a saved quiz) |
| `question_answered` | "Next" on a question | `question_id` (e.g. `q05`), `step`, `total` |
| `quiz_completed` | The last question answered | `answered`, `total` |
| `match_viewed` | Top matches shown | `top_role`, `top_roles` (role ids, e.g. `data,qa,ux`) |

Every event also gets `environment` (`dev` or `prod`), because dev and prod share one PostHog project.

**Never in an event:** answer text, the "Something else" text, names, emails, or anything typed. `isAllowedEvent` enforces this:
- only these event names, and only their own properties;
- text values must look like ids (lowercase letters, digits, `_` and `,`).

It runs twice: as an assert when the event is built (fails in tests and debug), and as PostHog's `beforeSend` (drops it in release).

**Adding an event:**
1. Add a factory and an `allowedEvents` entry.
2. Add a test.
3. Update this table and the privacy policy if it collects something new. If it does, raise `policyVersion` so everyone is asked again.

**Off in PostHog:** session replay, surveys, feature flags, person profiles (`PostHogPersonProfiles.never`), app lifecycle autocapture, push tracking and PostHog's own error capture. The project also has "anonymize IPs" on.

**Web:** PostHog is off on web until the web phase (Sprint 13), because it needs a script tag in `web/index.html`.

## Crash reports (Sentry)

Set up in `lib/observability/crash_reporting.dart`:
- **Off:** `sendDefaultPii`, screenshots, the widget tree and performance tracing.
- **Scrubbed** by `scrubEvent` and `scrubBreadcrumb` in `crash_scrubber.dart`:
  - removed: the user, request, server name, extra data, tags and the phone's name;
  - hidden in error messages: emails, anything in quotes, and long numbers;
  - breadcrumbs: only navigation, lifecycle, device and http ones are kept, without query strings. Taps and console lines are dropped, because they can carry an answer's label.

To check it works: run in debug with `SENTRY_DSN` set, say yes to "Help us improve", open the widget gallery (`--dart-define=GALLERY=true`) and tap **Send a test crash**.

**Not done yet:** uploading debug symbols to Sentry from the release workflow. That needs a `SENTRY_AUTH_TOKEN` secret. Until then, a release stack trace can be read with the `debug-symbols-<run>` artifact (see `docs/CI_CD.md`).

## Keys

| Key | Where | Notes |
|---|---|---|
| `POSTHOG_KEY` | `env/*.json`, GitHub secret | The project key (`phc_…`). It's public by design (it ships in the app) and can only send events. `Env` refuses a personal API key (`phx_…`). |
| `POSTHOG_HOST` | optional | Defaults to `https://eu.i.posthog.com` (the project is in the EU). |
| `SENTRY_DSN` | `env/*.json`, GitHub secret | From Sentry → Project settings → Client keys. Create the project in the **EU (Frankfurt)** region. |

Both are optional. Without them, that service is simply off.

**Retention** (promised in the privacy policy: at most 1 year for events, 90 days for crash reports):
- **PostHog:** set to 1 year for this project (2 Dec 2026), so a paid plan can't raise it to the 2-year default.
- **Sentry:** the free plan keeps events for a fixed 30 days, inside the promise. If the plan changes, check that it stays at 90 days or fewer.
- **Sentry's AI features (Seer) stay off.** They send crash details to an AI provider, which the privacy policy doesn't cover.

## Google Play Data safety form

Play Console → App content → Data safety. Answer to match what the app actually collects. Re-check whenever this file changes.

**Does your app collect or share any of the required user data types?** Yes.

**Is all of the user data collected by your app encrypted in transit?** Yes (HTTPS only).

**Do you provide a way for users to request that their data is deleted?** Yes. In-app from #131. Until then, through the privacy contact email.

| Data type | Collected | Shared | Optional? | Purpose |
|---|---|---|---|---|
| App activity → App interactions | Yes (PostHog: quiz progress, matches viewed) | No (PostHog is a service provider) | Yes, "Help us improve" | Analytics |
| App info and performance → Crash logs | Yes (Sentry) | No (service provider) | Yes, "Help us improve" | Analytics, App functionality |
| App info and performance → Diagnostics | Yes (Sentry: app version, phone model) | No | Yes | Analytics, App functionality |
| Device or other IDs | Yes (PostHog's and Sentry's random install ids) | No | Yes | Analytics |
| Personal info → Email address | From Sprint 5 (accounts, Supabase) | No | Yes, "Save your results" | Account management |
| App activity → Other user-generated content | From Sprint 5 (saved quiz results, plan progress) | No | Yes | App functionality, Personalisation |

Not collected: location (the region is chosen by the person and stays on the phone), contacts, photos, financial info, health, messages, audio.

OneSignal (push notifications) isn't in the app yet. When it is added, add **Device or other IDs** for push, and update the policy.
