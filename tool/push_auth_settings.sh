#!/usr/bin/env bash
# Pushes the email settings #21 (sign-up) and #118 (password reset) need to
# a hosted Supabase project, and nothing else. See docs/auth.md for why this
# isn't `supabase config push`.
#
# Usage:  tool/push_auth_settings.sh dev|prod   (asks for the token)
# Token:  https://supabase.com/dashboard/account/tokens (never commit it).
set -euo pipefail

case "${1:-}" in
  dev)  ref=lcpvejhvsoxxohsjesgg ;;
  prod) ref=ehrpinyogocdzeezldfd ;;
  *) echo "Usage: $0 dev|prod" >&2; exit 2 ;;
esac

# Asked for here (hidden) unless already exported, so it never has to be
# typed into a command line or shell history.
if [[ -z "${SUPABASE_ACCESS_TOKEN:-}" || "${SUPABASE_ACCESS_TOKEN}" != sbp_* ||
      "${SUPABASE_ACCESS_TOKEN}" == *your_token* ]]; then
  echo "Supabase access token: supabase.com/dashboard/account/tokens"
  read -r -s -p "Paste it (starts with sbp_, hidden): " SUPABASE_ACCESS_TOKEN
  echo
  SUPABASE_ACCESS_TOKEN="${SUPABASE_ACCESS_TOKEN//[[:space:]]/}"
  if [[ "$SUPABASE_ACCESS_TOKEN" != sbp_* ]]; then
    echo "That doesn't look like a Supabase token (they start with sbp_)." >&2
    exit 2
  fi
fi

if [[ "$1" == prod ]]; then
  read -r -p "Change auth settings on PROD ($ref)? Type prod to go on: " answer
  [[ "$answer" == prod ]] || { echo "Stopped."; exit 1; }
fi

here="$(cd "$(dirname "$0")/.." && pwd)"
templates="$here/supabase/templates/email"

# Only these fields are sent, so every other auth setting stays as it is.
body="$(python3 - "$templates" <<'PY'
import json, sys
templates = sys.argv[1]
print(json.dumps({
    "mailer_otp_length": 6,      # the app asks for a 6-digit code
    "mailer_otp_exp": 600,       # "It expires in 10 minutes"
    "password_min_length": 8,    # "At least 8 characters"
    "mailer_subjects_confirmation": "Your Career Switch code",
    "mailer_templates_confirmation_content": open(f"{templates}/confirmation.html").read(),
    "mailer_subjects_recovery": "Your Career Switch reset code",  # #118
    "mailer_templates_recovery_content": open(f"{templates}/recovery.html").read(),
}))
PY
)"

api="https://api.supabase.com/v1/projects/$ref/config/auth"
curl --fail-with-body -sS -X PATCH "$api" \
  -H "Authorization: Bearer $SUPABASE_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  --data-binary "$body" >/dev/null

# Read the settings back, so a wrong field name can't pass silently.
curl --fail-with-body -sS "$api" \
  -H "Authorization: Bearer $SUPABASE_ACCESS_TOKEN" | python3 -c '
import json, sys
c = json.load(sys.stdin)
want = {"mailer_otp_length": 6, "mailer_otp_exp": 600, "password_min_length": 8,
        "mailer_autoconfirm": False}
ok = True
for key, value in want.items():
    mark = "ok " if c.get(key) == value else "BAD"
    ok &= mark == "ok "
    print(f"{mark} {key} = {c.get(key)!r} (want {value!r})")
for email in ("confirmation", "recovery"):
    has_code = "{{ .Token }}" in (c.get(f"mailer_templates_{email}_content") or "")
    ok &= has_code
    print(("ok " if has_code else "BAD") + f" {email} email shows the code")
sys.exit(0 if ok else 1)
'
