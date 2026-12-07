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

## Code layout

| Layer | File | |
|---|---|---|
| domain | `lib/features/auth/domain/auth_validation.dart` | Form checks (pure Dart) |
| domain | `lib/features/auth/domain/auth_failure.dart` | Supabase error codes to helpful messages |
| data | `lib/features/auth/data/auth_repository.dart` | `AuthRepository`, `SupabaseAuthRepository`, `NoAuthRepository` |
| presentation | `lib/features/auth/presentation/` | `AuthSession`, Log in, Sign up, Verify email |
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
