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

Push them with:

```bash
export SUPABASE_ACCESS_TOKEN=...   # dashboard > Account > Access tokens
tool/push_auth_settings.sh dev     # then prod before a release
```

The script sends only those fields to the Management API and reads them back.

**Why not `supabase config push`?** Our `config.jsonc` is for the local
stack, and the CLI pushes every auth property, filling in defaults for any
the file leaves out. On 7 Dec 2026, `supabase config diff` showed a push
would also have turned **off** email confirmation on dev, changed the site
URL and MFA, and resized the pooler. Keep hosted auth changes to the script
or the dashboard.

## Email delivery

Supabase's built-in email only sends to members of the Supabase
organisation, and only a few emails an hour. That's fine for testing on
dev, but **testers can't sign up until a custom SMTP provider is set up**
(Supabase > Auth > SMTP settings). This needs a decision before the
closed-testing sprints.
