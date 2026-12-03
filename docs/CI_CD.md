# CI/CD

## Workflows

| Workflow | Runs on | What it does |
|---|---|---|
| `ci.yml` | Every pull request and push to `main` | Format check, `flutter analyze`, tests with coverage, dependency vulnerability scan, debug APK build, web build |
| `release-android.yml` | Tag `v*` (or manual run) | Runs tests, builds a signed, obfuscated App Bundle and APK, keeps the APK and debug symbols as workflow artifacts, and (on a tag) creates a GitHub Release with the App Bundle and uploads it to the Google Play **internal** track |
| `deploy-web.yml` | Pull requests and `main` (off until Sprint 14) | Tests, `flutter build web`, Vercel preview for pull requests, production for `main` |
| `salary-refresh.yml` | 1 May and 1 November | Opens a "Refresh salary ranges" issue |
| Dependabot | Weekly | Updates Dart packages and the pinned GitHub Actions |

## Branch protection

`main` is protected (Settings → Branches → rule for `main`), so nothing reaches it without a pull request and green CI:

- Pull request required (0 approvals; this is a solo project).
- Required status checks, which are the job names in `ci.yml`:
  - `Format, analyze and test`
  - `Build Android (debug APK)`
  - `Build web`
  - `Scan dependencies for known vulnerabilities`
- Branches must be up to date with `main` before merging.
- Force pushes and branch deletion are blocked.

Pull requests merge by **squash only**, and head branches are deleted automatically after merging (Settings → General → Pull Requests).

If you rename a job in `ci.yml`, update the required checks too. Otherwise GitHub waits forever for a check that never reports.

Check the current rule with:

```bash
gh api repos/BaneleChakuma/career-switch/branches/main/protection
```

## Supply-chain rules

The repo is public, so CI logs are public, and the release workflow holds the Play service-account key and the upload keystore. A hijacked third-party action could steal them or ship a fake build to testers: in March 2025 the `tj-actions/changed-files` tags were repointed to a commit that dumped secrets from 23,000+ repos. These rules (story #126) close that door. Keep them when you add or change a workflow.

1. **Pin every action to a full commit SHA**, with the version as a comment:
   `uses: actions/checkout@11d5960a326750d5838078e36cf38b85af677262 # v4.4.0`.
   A tag like `@v4` can be moved to different code at any time; a SHA can't. Dependabot (weekly) opens PRs that bump the SHA and the comment together. Before adding a new third-party action, read its repo: who owns it, is it maintained, what does it do with your inputs? Prefer `run:` with tools already on the runner (`gh`, `jq`, `curl`) when that's easy, as `salary-refresh.yml` does.
2. **Least privilege.** Every workflow starts with `permissions: {}` and each job asks for only what it needs (usually `contents: read`). Only `release-android.yml` gets `contents: write`, to create the GitHub Release.
3. **`persist-credentials: false` on checkout**, so the job's token isn't left in `.git/config` for later steps to read.
4. **Secrets go through `env:`**, never pasted into a `run:` script with `${{ secrets.X }}` and never on a command line. Scripts read them as `$X`.
5. **Never print secrets or env files.** No `cat env/*.json`, `printenv`, `set -x` or echoing values. GitHub masks known secrets, but not values derived from them (decoded, split, reformatted).
6. **Pinned tools, no install scripts.** Binaries are downloaded at an exact version and checked against a SHA-256 (OSV-Scanner in `ci.yml`). npm packages are installed at an exact version with `--ignore-scripts` (the Vercel CLI in `deploy-web.yml`): the 2025 Shai-Hulud worm spread through npm install scripts.

### Dependency vulnerability scan

The `Scan dependencies for known vulnerabilities` job in `ci.yml` runs [OSV-Scanner](https://google.github.io/osv-scanner/) on `pubspec.lock` and fails the PR if any package has a known vulnerability in the OSV database (which includes GitHub's advisories for pub packages).

When it fails, upgrade the package (`flutter pub upgrade <package>`) to a fixed version. If no fix exists yet and the vulnerable code path isn't used, you can ignore that one advisory in an `osv-scanner.toml` at the repo root, with a reason and an expiry date:

```toml
[[IgnoredVulns]]
id = "GHSA-xxxx-xxxx-xxxx"
ignoreUntil = 2027-03-01
reason = "No fix released; we don't call the affected API"
```

To upgrade OSV-Scanner, set `OSV_SCANNER_VERSION` and `OSV_SCANNER_SHA256` in `ci.yml` from the release's `osv-scanner_SHA256SUMS` file (the `osv-scanner_linux_amd64` line).

### Repository security settings

Under **Settings → Advanced Security**, these are all on:

- Dependabot alerts
- Dependabot security updates
- Secret scanning, including non-provider patterns
- Push protection (blocks a push that contains a secret)

Check them with:

```bash
gh api repos/BaneleChakuma/career-switch --jq .security_and_analysis
gh api repos/BaneleChakuma/career-switch/vulnerability-alerts --silent && echo "Dependabot alerts on"
```

### Release builds are obfuscated, and backups are off (#127)

- **Obfuscation.** Release builds use `--obfuscate --split-debug-info=build/symbols/<appbundle|apk>`. Dart names in the app become meaningless short names, which makes it harder (not impossible) to read the app back. Nothing in the app may depend on class names at runtime (`runtimeType.toString()`). Enum `.name` is safe: it survives obfuscation.
- **Debug symbols** are what turn an obfuscated stack trace back into real names. Each release run keeps them as the `debug-symbols-<run>` workflow artifact for 30 days, **never** on the GitHub Release. On a public repo, any signed-in GitHub user can download artifacts, so treat them as hidden, not secret. From Sprint 4 they also go to Sentry. To read a crash from a tester:
  ```bash
  gh run download <run-id> -n debug-symbols-<run>   # gives appbundle/ and apk/
  flutter symbolize -i crash.txt -d apk/app.android-arm64.symbols
  ```
- **Release APK.** Each run also keeps `app-release-apk-<run>` (same commit, same flags, signed with the upload key) for sideloading with `adb install`.
- **Manual runs from a branch** (`gh workflow run release-android.yml --ref <branch>`) build and keep the artifacts but never create a GitHub Release or upload to Play: both steps run on tags only.
- **No Android backups.** `android:allowBackup="false"` plus `res/xml/data_extraction_rules.xml` (Android 12+: cloud backup, device-to-device and cross-platform transfer) and `res/xml/backup_rules.xml` (Android 11 and lower) exclude all app data. Session tokens arrive in Sprint 5, and a copied token could sign someone else in. `test/config/release_hardening_test.dart` fails if any of this is undone.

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

**Status:** steps 1–3 are done. The first bundle (`za.co.careerswitch.career_switch`, version code 1) has been on internal testing since 1 Dec 2026, so the package name can no longer change. Steps 4–5 (automatic uploads) are #173. Until then, upload each release's `.aab` by hand.

**Version codes:** Play needs every upload to have a higher version code than the last. The release workflow passes `--build-number=${{ github.run_number }}`, so the version code is the **Release Android run number**, not the `+N` in `pubspec.yaml` (that one is only used by local builds). Run numbers only go up, and manual runs use them too, so a tag built after a smoke-test run gets a higher number. Check the code of a downloaded bundle with `bundletool dump manifest --bundle app-release.aab --xpath /manifest/@android:versionCode`.

Play needs the **first** bundle uploaded by hand. How it was done:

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
| `SENTRY_DSN`, `POSTHOG_KEY` | Crash reporting and analytics (Sprint 4). Optional: without them, that service is off. See `docs/analytics-and-crashes.md` |

Use the **publishable** key (`sb_publishable_...`), never a secret key (`sb_secret_...`): the app ships to users' phones, and secret keys bypass row-level security. `Env` refuses a secret key at start-up.

Builds call `tool/write_env.sh dev|prod`, which writes `env/<env>.json` from these secrets, then pass it with `--dart-define-from-file`. A missing secret fails the build with a message naming it.

From a terminal, with your local `env/*.json` files in place:

```bash
for e in dev prod; do U=$(echo $e | tr a-z A-Z)
  jq -r .SUPABASE_URL env/$e.json | gh secret set SUPABASE_URL_$U
  jq -r .SUPABASE_PUBLISHABLE_KEY env/$e.json | gh secret set SUPABASE_PUBLISHABLE_KEY_$U
done
```

### Web deploy (Sprint 14)

| Name | Type | Purpose |
|---|---|---|
| `WEB_DEPLOY_ENABLED` | Variable | Set to `true` to switch on `deploy-web.yml` |
| `VERCEL_TOKEN` | Secret | Vercel account token |
| `VERCEL_ORG_ID`, `VERCEL_PROJECT_ID` | Secret | From `.vercel/project.json` after `vercel link` |
