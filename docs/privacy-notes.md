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
