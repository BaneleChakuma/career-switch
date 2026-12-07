#!/usr/bin/env bash
# Turns on Google sign-in (#22) on a hosted Supabase project, and changes
# nothing else. See docs/auth.md for the Google Cloud side.
#
# Usage:  tool/push_google_settings.sh dev|prod   (asks for what it needs)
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
  read -r -p "Change Google sign-in on PROD ($ref)? Type prod to go on: " answer
  [[ "$answer" == prod ]] || { echo "Stopped."; exit 1; }
fi

read -r -p "Google web client ID (...apps.googleusercontent.com): " client_id
client_id="$(printf '%s' "$client_id" | LC_ALL=C tr -cd 'A-Za-z0-9._-')"
if [[ "$client_id" != *.apps.googleusercontent.com ]]; then
  echo "That isn't a client ID (it should end .apps.googleusercontent.com)." >&2
  exit 2
fi
read -r -s -p "Google client secret (GOCSPX-..., hidden): " client_secret
echo
# Keep printable characters only: copy buttons can add invisible ones.
client_secret="$(printf '%s' "$client_secret" | LC_ALL=C tr -cd 'A-Za-z0-9_-')"
if [[ "$client_secret" != GOCSPX-* ]]; then
  echo "That isn't a client secret (it should start GOCSPX-)." >&2
  exit 2
fi

body="$(CLIENT_ID="$client_id" CLIENT_SECRET="$client_secret" python3 -c '
import json, os
print(json.dumps({
    "external_google_enabled": True,
    # The app asks Google for a token issued to this web client, and
    # Supabase checks the token says so.
    "external_google_client_id": os.environ["CLIENT_ID"],
    "external_google_secret": os.environ["CLIENT_SECRET"],
}))')"
unset client_secret

api="https://api.supabase.com/v1/projects/$ref/config/auth"
# On failure, show Supabase's reason (it never echoes the secret back).
if ! reply="$(curl --fail-with-body -sS -X PATCH "$api" \
  -H "Authorization: Bearer $SUPABASE_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  --data-binary @- <<<"$body" 2>&1)"; then
  unset body
  echo "Supabase refused it: $reply" >&2
  exit 1
fi
unset body reply

# Read back (Supabase never returns the secret itself).
curl --fail-with-body -sS "$api" \
  -H "Authorization: Bearer $SUPABASE_ACCESS_TOKEN" | CLIENT_ID="$client_id" python3 -c '
import json, os, sys
c = json.load(sys.stdin)
want = {"external_google_enabled": True,
        "external_google_client_id": os.environ["CLIENT_ID"]}
ok = True
for key, value in want.items():
    mark = "ok " if c.get(key) == value else "BAD"
    ok &= mark == "ok "
    print(f"{mark} {key} = {c.get(key)!r}")
sys.exit(0 if ok else 1)
'
echo "Now add GOOGLE_WEB_CLIENT_ID to env/$1.json and run the app."
