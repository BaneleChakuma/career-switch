# CI/CD

## Workflows

| Workflow | Runs on | What it does |
|---|---|---|
| `ci.yml` | Every pull request and push to `main` | Format check, `flutter analyze`, tests with coverage, debug APK build, web build |
| `release-android.yml` | Tag `v*` (or manual run) | Runs tests, builds a signed App Bundle, creates a GitHub Release, uploads to the Google Play **internal** track |
| `deploy-web.yml` | Pull requests and `main` (off until Sprint 13) | Tests, `flutter build web`, Vercel preview for pull requests, production for `main` |
| Dependabot | Weekly / monthly | Updates Dart packages and GitHub Actions |

## Branch protection

`main` is protected (Settings → Branches → rule for `main`), so nothing reaches it without a pull request and green CI:

- Pull request required (0 approvals; this is a solo project).
- Required status checks, which are the job names in `ci.yml`:
  - `Format, analyze and test`
  - `Build Android (debug APK)`
  - `Build web`
- Branches must be up to date with `main` before merging.
- Force pushes and branch deletion are blocked.

Pull requests merge by **squash only**, and head branches are deleted automatically after merging (Settings → General → Pull Requests).

If you rename a job in `ci.yml`, update the required checks too. Otherwise GitHub waits forever for a check that never reports.

Check the current rule with:

```bash
gh api repos/BaneleChakuma/career-switch/branches/main/protection
```

## Secrets

Add these under **Settings → Secrets and variables → Actions**.

### Android release (Sprint 1 story: "Release signing and Play internal testing track")

| Secret | How to get it |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`, then `base64 -w 0 upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | The store password you chose |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | The key password you chose |
| `PLAY_SERVICE_ACCOUNT_JSON` | Google Cloud service account with access to the app in Play Console (paste the whole JSON) |

Keep a backup of the keystore somewhere safe outside the repo. If it's lost, Play App Signing lets you reset the upload key, but it takes time.

The workflow writes `android/key.properties`. `android/app/build.gradle.kts` must read it for the release signing config; that's a task in the Sprint 1 story.

> Google Play needs the very first AAB uploaded by hand in Play Console. After that, the workflow can upload automatically.

### Backend (Sprint 1 story: "Supabase project and environment config")

| Secret | Purpose |
|---|---|
| `SUPABASE_URL_DEV`, `SUPABASE_PUBLISHABLE_KEY_DEV` | Dev backend (`career-switch-dev`): CI builds and web previews |
| `SUPABASE_URL_PROD`, `SUPABASE_PUBLISHABLE_KEY_PROD` | Prod backend (`career-switch-prod`): release App Bundles and the production website |
| `SENTRY_DSN`, `POSTHOG_KEY` | Crash reporting and analytics (Sprint 4) |

Use the **publishable** key (`sb_publishable_...`), never a secret key (`sb_secret_...`): the app ships to users' phones, and secret keys bypass row-level security. `Env` refuses a secret key at start-up.

Builds call `tool/write_env.sh dev|prod`, which writes `env/<env>.json` from these secrets, then pass it with `--dart-define-from-file`. A missing secret fails the build with a message naming it.

From a terminal, with your local `env/*.json` files in place:

```bash
for e in dev prod; do U=$(echo $e | tr a-z A-Z)
  jq -r .SUPABASE_URL env/$e.json | gh secret set SUPABASE_URL_$U
  jq -r .SUPABASE_PUBLISHABLE_KEY env/$e.json | gh secret set SUPABASE_PUBLISHABLE_KEY_$U
done
```

### Web deploy (Sprint 13)

| Name | Type | Purpose |
|---|---|---|
| `WEB_DEPLOY_ENABLED` | Variable | Set to `true` to switch on `deploy-web.yml` |
| `VERCEL_TOKEN` | Secret | Vercel account token |
| `VERCEL_ORG_ID`, `VERCEL_PROJECT_ID` | Secret | From `.vercel/project.json` after `vercel link` |
