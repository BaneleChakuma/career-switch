#!/usr/bin/env bash
# Writes env/<dev|prod>.json for a build, from environment variables.
# Used by CI, where the values come from GitHub secrets:
#   SUPABASE_URL=... SUPABASE_PUBLISHABLE_KEY=... tool/write_env.sh dev
# Then build with: --dart-define-from-file=env/dev.json
# SENTRY_DSN, POSTHOG_KEY and GOOGLE_WEB_CLIENT_ID are optional: without
# them, crash reports, analytics and "Continue with Google" are off in that
# build.
set -euo pipefail

env_name="${1:?usage: tool/write_env.sh dev|prod}"
case "$env_name" in dev | prod) ;; *)
  echo "ENV must be dev or prod (got '$env_name')" >&2
  exit 1
  ;;
esac

missing=()
[[ -n "${SUPABASE_URL:-}" ]] || missing+=(SUPABASE_URL)
[[ -n "${SUPABASE_PUBLISHABLE_KEY:-}" ]] || missing+=(SUPABASE_PUBLISHABLE_KEY)
if ((${#missing[@]})); then
  upper=$(echo "$env_name" | tr '[:lower:]' '[:upper:]')
  echo "::error::Missing ${missing[*]}. Add the repo secrets SUPABASE_URL_$upper and SUPABASE_PUBLISHABLE_KEY_$upper (see docs/CI_CD.md)." >&2
  exit 1
fi

mkdir -p env
jq -n \
  --arg env "$env_name" \
  --arg url "$SUPABASE_URL" \
  --arg key "$SUPABASE_PUBLISHABLE_KEY" \
  --arg sentry "${SENTRY_DSN:-}" \
  --arg posthog "${POSTHOG_KEY:-}" \
  --arg google "${GOOGLE_WEB_CLIENT_ID:-}" \
  '{ENV: $env, SUPABASE_URL: $url, SUPABASE_PUBLISHABLE_KEY: $key,
    SENTRY_DSN: $sentry, POSTHOG_KEY: $posthog,
    GOOGLE_WEB_CLIENT_ID: $google}' \
  >"env/$env_name.json"
# Never print the values: CI logs are public.
echo "Wrote env/$env_name.json"
