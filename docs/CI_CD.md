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

### Android release (Sprint 1 story #6: "Release signing and Play internal testing track")

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | The upload keystore, base64-encoded |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password (`storePassword` in `key.properties`) |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | Same as the keystore password (PKCS12 keystores use one password) |
| `PLAY_SERVICE_ACCOUNT_JSON` | Google Cloud service account key with release access to the app in Play Console (the whole JSON) |

Optional repository **variable** `PLAY_RELEASE_STATUS`: `draft` (default) or `completed`. See step 5 below.

#### The upload keystore

- Lives **outside the repo** in `~/keys/career-switch/` (`upload-keystore.jks` and `key.properties`, readable only by you). `android/key.properties` is a git-ignored symlink to it, so `flutter build appbundle --release` signs locally too.
- RSA 4096, alias `upload`, valid 10,000 days, owner `CN=Career Switch, C=ZA`. The password is random and only stored in `key.properties`.
- **Back up that folder** (password manager or encrypted drive). Google holds the real app-signing key (Play App Signing); this is only the upload key. If it's lost, you can ask Google to reset it from Play Console → Test and release → App integrity, but that takes a few days.
- Without `android/key.properties`, release builds fall back to the debug key so `flutter run --release` works anywhere. Play rejects those, and the release workflow refuses to build without the keystore secrets.

Add the keystore secrets from your laptop:

```bash
K=~/keys/career-switch
base64 -w 0 $K/upload-keystore.jks | gh secret set ANDROID_KEYSTORE_BASE64
P=$(grep storePassword $K/key.properties | cut -d= -f2)
printf %s "$P" | gh secret set ANDROID_KEYSTORE_PASSWORD
printf %s "$P" | gh secret set ANDROID_KEY_PASSWORD
printf upload | gh secret set ANDROID_KEY_ALIAS
unset P
```

#### Getting the first build onto Play

Play needs the **first** bundle uploaded by hand, and every upload needs a higher version code. The workflow uses the run number as the version code, so the first manual upload is the bundle CI builds:

1. **Play Console → Create app**: name "Career Switch", app, free. Then **Test and release → Internal testing**: create an email list of testers (start with yourself).
2. Push tag `v0.1.0` (version name comes from `pubspec.yaml`). The workflow builds a signed AAB and attaches it to a GitHub Release.
3. Download `app-release.aab` from that release and upload it to **Internal testing → Create new release** by hand. Accept Play App Signing when asked. Roll it out, then open the tester link on your phone to install.
4. **Service account** (for automatic uploads): in Google Cloud Console, create a project → enable the **Google Play Android Developer API** → create a service account → **Keys → Add key → JSON**. In Play Console → **Users and permissions → Invite new users**, invite the service account's email with **Release apps to testing tracks** for this app. Save the JSON as the `PLAY_SERVICE_ACCOUNT_JSON` secret, then delete the downloaded file.
5. After the first internal release has been rolled out by hand, set the repository variable `PLAY_RELEASE_STATUS=completed`. From then on, every `v*` tag goes straight to testers. While it is `draft`, CI uploads drafts you roll out in Play Console.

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
