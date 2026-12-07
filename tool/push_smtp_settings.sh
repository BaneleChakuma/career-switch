#!/usr/bin/env bash
# Sends a hosted project's auth emails (sign-up codes) through the app's
# Gmail account instead of Supabase's built-in mailer (#194), and raises
# the email rate limit. Changes nothing else. See docs/auth.md.
#
# Usage:  tool/push_smtp_settings.sh dev|prod
# It asks for the Supabase access token and the Gmail app password without
# showing them. Never commit either.
set -euo pipefail

sender="careerswitch.za@gmail.com"
emails_per_hour=30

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
  read -r -p "Change email settings on PROD ($ref)? Type prod to go on: " answer
  [[ "$answer" == prod ]] || { echo "Stopped."; exit 1; }
fi

read -r -s -p "Gmail app password for $sender (hidden): " app_password
echo
# Google shows it in four groups split by non-breaking spaces, which a
# plain space match misses: keep only the letters.
app_password="$(printf '%s' "$app_password" | LC_ALL=C tr -cd 'A-Za-z')"
if [[ ${#app_password} -ne 16 ]]; then
  echo "An app password has 16 letters; that was ${#app_password}." >&2
  echo "Copy it again from Google (or type it carefully) and run this again." >&2
  exit 2
fi

# The password reaches python on stdin, so it never shows in `ps`.
body="$(SENDER="$sender" PER_HOUR="$emails_per_hour" python3 -c '
import json, os, sys
print(json.dumps({
    "smtp_host": "smtp.gmail.com",
    "smtp_port": "465",
    "smtp_user": os.environ["SENDER"],
    "smtp_pass": sys.stdin.read().strip(),  # <<< adds a newline
    "smtp_admin_email": os.environ["SENDER"],
    "smtp_sender_name": "Career Switch",
    "rate_limit_email_sent": int(os.environ["PER_HOUR"]),
}))' <<<"$app_password" | tr -d '\n')"
unset app_password

api="https://api.supabase.com/v1/projects/$ref/config/auth"
curl --fail-with-body -sS -X PATCH "$api" \
  -H "Authorization: Bearer $SUPABASE_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  --data-binary @- <<<"$body" >/dev/null
unset body

# Read back (Supabase never returns the password itself).
curl --fail-with-body -sS "$api" \
  -H "Authorization: Bearer $SUPABASE_ACCESS_TOKEN" | SENDER="$sender" PER_HOUR="$emails_per_hour" python3 -c '
import json, os, sys
c = json.load(sys.stdin)
want = {"smtp_host": "smtp.gmail.com", "smtp_port": "465",
        "smtp_user": os.environ["SENDER"], "smtp_admin_email": os.environ["SENDER"],
        "smtp_sender_name": "Career Switch",
        "rate_limit_email_sent": int(os.environ["PER_HOUR"])}
ok = True
for key, value in want.items():
    good = str(c.get(key)) == str(value)
    ok &= good
    mark = "ok " if good else "BAD"
    print(f"{mark} {key} = {c.get(key)!r}")
sys.exit(0 if ok else 1)
'
echo "Now sign up in the app with an email outside the Supabase organisation."
