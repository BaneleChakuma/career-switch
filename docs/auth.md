# Accounts (Supabase Auth)

How sign-up and log-in work, and the hosted settings they depend on.

## The flow (#21)

1. **Sign up** (`/sign-up`): first name, last name, email, password (8+
   characters). Names go into the user's metadata (`first_name`,
   `last_name`) until the profile table arrives with #23.
2. Supabase emails a **6-digit code** that expires in **10 minutes**. Nobody
   is signed in yet.
3. **Verify email** (`/verify-email`): the code signs them in. "Resend code"
   sends a new one (Supabase allows one a minute).
4. **Log in** (`/sign-in`): email and password. A wrong email or password
   gets one message for both, so the app never reveals which emails have
   accounts. An unconfirmed email goes to Verify.
5. **Sign out** (`AuthSession.signOut`) clears the unfinished quiz and the
   region from the phone. Consent choices stay: they're this device's
   privacy settings. The button arrives on the Profile screen (#119).

The email waiting for its code lives in `AuthSession.pendingEmail`, never in
the URL, so it can't end up in web history or in PostHog page views.

## Forgot password (#118)

1. **Log in > Forgot password?** (`/forgot-password`): enter an email.
   Supabase emails a **6-digit reset code** (not a link, so there are no
   deep links to set up and it works the same on Android and web).
2. **Reset password** (`/reset-password`): enter the code and a new
   password (8+ characters). The code signs in, then the password is saved.
3. The screen says a code is on its way **if** the email has an account,
   and Supabase answers the same for unknown emails, so nobody can use it
   to find out who has an account.

The email lives in `AuthSession.pendingResetEmail`, like `pendingEmail`. The
router keeps Reset open while signed in, because the code signs in before
the password is saved and the screen must stay to show an error.

## Google sign-in (#22)

"Continue with Google" sits at the top of Log in and Sign up. On Android it
opens the phone's own account sheet (Credential Manager, via
`google_sign_in`), with no browser. The app gets an **ID token** for our
*web* OAuth client and hands it to Supabase (`signInWithIdToken`), which
checks the token was issued for that client and signs in, creating the
account the first time. Cancelling the sheet changes nothing and shows no
error.

The button only shows when the build has `GOOGLE_WEB_CLIENT_ID` and isn't
the web app. The web app (Sprint 14) will use Supabase's redirect flow
with the same web client.

### One-time setup

**Google Cloud** (console.cloud.google.com, signed in as
careerswitch.za@gmail.com, project "Career Switch"):

1. **Google Auth Platform > Branding:** app name "Career Switch", support
   email careerswitch.za@gmail.com. **Audience:** External. While the app
   is in *Testing*, only listed test users can sign in; **Publish** it to
   let anyone in (email and profile need no Google review).
2. **Clients > Create client > Web application**, named "Supabase".
   Authorised redirect URIs:
   `https://lcpvejhvsoxxohsjesgg.supabase.co/auth/v1/callback` and
   `https://ehrpinyogocdzeezldfd.supabase.co/auth/v1/callback`.
   This gives the **client ID** (public) and **client secret** (`GOCSPX-…`,
   secret).
3. **Clients > Create client > Android**, one per signing key, all with
   package `za.co.careerswitch.career_switch`:

   | Key | SHA-1 from |
   |---|---|
   | Debug (each laptop) | `keytool -list -v -keystore ~/.android/debug.keystore -storepass android` |
   | Upload key | Play Console > Test and release > App integrity > App signing |
   | Play app signing key | the same page |

   The Android clients need no ID in the app: Google matches the
   package and SHA-1. A missing SHA-1 is the usual reason the sheet
   closes by itself (it comes back as "cancelled").

   **Check against the app Play actually installed.** On 8 Dec 2026 the
   Play Console page offered three SHA-1s (current, quantum-ready and
   previous keys) and none matched the app on a tester's phone, so the
   sheet closed after picking an account. With the phone plugged in:

   ```bash
   adb pull "$(adb shell pm path za.co.careerswitch.career_switch | head -1 | sed 's/package://' | tr -d '\r')" base.apk
   $ANDROID_HOME/build-tools/*/apksigner verify --print-certs base.apk | grep SHA-1
   ```

   That digest (add the colons) is the one Google needs.

**Supabase:** `tool/push_google_settings.sh dev` (then `prod`) turns on the
Google provider with the web client ID and secret.

**App:** add `"GOOGLE_WEB_CLIENT_ID": "…apps.googleusercontent.com"` to
`env/dev.json` and `env/prod.json`. It's public, but `Env` refuses the
secret by mistake.

## Code layout

| Layer | File | |
|---|---|---|
| domain | `lib/features/auth/domain/auth_validation.dart` | Form checks (pure Dart) |
| domain | `lib/features/auth/domain/auth_failure.dart` | Supabase error codes to helpful messages |
| data | `lib/features/auth/data/auth_repository.dart` | `AuthRepository`, `SupabaseAuthRepository`, `NoAuthRepository` |
| data | `lib/features/auth/data/google_account_picker.dart` | Google's account sheet, behind an interface |
| presentation | `lib/features/auth/presentation/` | `AuthSession`, Log in, Sign up, Verify email, Forgot and Reset password, `GoogleSignInSection` |
| router | `lib/router/auth_redirect.dart` | Signed-in people skip the auth screens |

Widget tests use `FakeAuthRepository` (`test/helpers/test_auth.dart`), which
behaves like Supabase with email confirmation on.

## Hosted settings

The app depends on these on both hosted projects:

| Setting | Value | Why |
|---|---|---|
| Confirm email | on | Sign-up needs the code |
| Email OTP length | 6 | The app's code field takes 6 digits |
| Email OTP expiry | 600 s | "It expires in 10 minutes" |
| Minimum password length | 8 | "At least 8 characters" |
| Confirm signup email | `supabase/templates/email/confirmation.html` | Shows `{{ .Token }}`, not a link |
| Reset password email | `supabase/templates/email/recovery.html` | Shows `{{ .Token }}`, not a link (#118) |

Push them with:

```bash
tool/push_auth_settings.sh dev     # then prod before a release
```

It asks for the Supabase access token (hidden) unless `SUPABASE_ACCESS_TOKEN`
is already exported. It sends only those fields to the Management API and
reads them back.

**On a new project, run `tool/push_smtp_settings.sh` first.** Supabase
refuses email-template changes (a bare `400`) until the project has its own
SMTP server. Found on prod, 7 Dec 2026.

**Why not `supabase config push`?** Our `config.jsonc` is for the local
stack, and the CLI pushes every auth property, filling in defaults for any
the file leaves out. On 7 Dec 2026, `supabase config diff` showed a push
would also have turned **off** email confirmation on dev, changed the site
URL and MFA, and resized the pooler. Keep hosted auth changes to the script
or the dashboard.

## Email delivery (#194)

Auth emails (the sign-up code) go through the app's own Gmail account,
**careerswitch.za@gmail.com**, over SMTP. Supabase's built-in mailer only
delivers to members of the Supabase organisation, so testers never got a
code.

| Setting | Value |
|---|---|
| Host, port | `smtp.gmail.com`, `465` |
| Username, sender | `careerswitch.za@gmail.com`, "Career Switch" |
| Password | a Google **app password** (needs 2-step verification on the account) |
| Supabase email rate limit | 30 an hour |

Set it with the script below. It asks for the app password without showing
it, so the password never lands in your shell history or in git:

```bash
tool/push_smtp_settings.sh dev     # then prod before a release
```

It asks for the Supabase access token too (hidden), unless
`SUPABASE_ACCESS_TOKEN` is already exported.

Gmail allows about 500 emails a day, which is plenty for testing but not
for launch. Before the production release, auth email moves to Resend on
our own domain (#195).

If codes stop arriving, check: the app password still exists (Google
revokes it when the account password changes), the Gmail account isn't
locked, and Supabase > Logs > Auth for SMTP errors.
