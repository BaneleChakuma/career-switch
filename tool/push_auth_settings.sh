#!/usr/bin/env bash
# Pushes the email sign-up settings #21 needs to a hosted Supabase project,
# and nothing else. See docs/auth.md for why this isn't `supabase config push`.
#
# Usage:  SUPABASE_ACCESS_TOKEN=... tool/push_auth_settings.sh dev|prod
# Token:  https://supabase.com/dashboard/account/tokens (never commit it).
set -euo pipefail

case "${1:-}" in
  dev)  ref=lcpvejhvsoxxohsjesgg ;;
  prod) ref=ehrpinyogocdzeezldfd ;;
  *) echo "Usage: $0 dev|prod" >&2; exit 2 ;;
esac

if [[ -z "${SUPABASE_ACCESS_TOKEN:-}" ]]; then
  echo "Set SUPABASE_ACCESS_TOKEN first (dashboard > Account > Access tokens)." >&2
  exit 2
fi

if [[ "$1" == prod ]]; then
  read -r -p "Change auth settings on PROD ($ref)? Type prod to go on: " answer
  [[ "$answer" == prod ]] || { echo "Stopped."; exit 1; }
fi

here="$(cd "$(dirname "$0")/.." && pwd)"
template="$here/supabase/templates/email/confirmation.html"

# Only these fields are sent, so every other auth setting stays as it is.
body="$(python3 - "$template" <<'PY'
import json, sys
print(json.dumps({
    "mailer_otp_length": 6,      # the app asks for a 6-digit code
    "mailer_otp_exp": 600,       # "It expires in 10 minutes"
    "password_min_length": 8,    # "At least 8 characters"
    "mailer_subjects_confirmation": "Your Career Switch code",
    "mailer_templates_confirmation_content": open(sys.argv[1]).read(),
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
has_code = "{{ .Token }}" in (c.get("mailer_templates_confirmation_content") or "")
print(("ok " if has_code else "BAD") + " confirmation email shows the code")
sys.exit(0 if ok and has_code else 1)
'
