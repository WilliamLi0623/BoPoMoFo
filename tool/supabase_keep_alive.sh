#!/usr/bin/env bash
# Sends one small database request to the Supabase project so a Free-plan
# project keeps showing activity and is not paused. It calls
# public.keep_alive() (supabase/migrations/0005_keep_alive.sql) through the
# REST API with the publishable key, which reads no table and returns only
# the server time. Needs SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY; never
# give it a service-role or secret key.
set -euo pipefail

url="${SUPABASE_URL:-}"
key="${SUPABASE_PUBLISHABLE_KEY:-}"
missing=()
[[ -n "${url// /}" ]] || missing+=(SUPABASE_URL)
[[ -n "${key// /}" ]] || missing+=(SUPABASE_PUBLISHABLE_KEY)
if [[ "${#missing[@]}" -ne 0 ]]; then
  echo "Missing ${missing[*]}. Set the repository secrets used by the builds." >&2
  exit 1
fi

endpoint="${url%/}/rest/v1/rpc/keep_alive"
attempts=3
retry_seconds="${KEEP_ALIVE_RETRY_SECONDS:-20}"
body="$(mktemp)"
trap 'rm -f "$body"' EXIT

status=000
for ((attempt = 1; attempt <= attempts; attempt++)); do
  # Publishable keys go in the apikey header, not in Authorization.
  status="$(curl --silent --max-time 30 --output "$body" \
    --write-out '%{http_code}' --request POST \
    --header "apikey: $key" --header 'Content-Type: application/json' \
    --data '{}' "$endpoint" 2>/dev/null)" || status=000
  if [[ "$status" == 200 ]]; then
    echo "The database answered on attempt $attempt."
    exit 0
  fi
  echo "Attempt $attempt of $attempts: HTTP $status." >&2
  if ((attempt < attempts)); then sleep "$retry_seconds"; fi
done

case "$status" in
  404)
    echo 'The keep_alive function was not found. Apply supabase/migrations/0005_keep_alive.sql with "supabase db push".' >&2
    ;;
  401 | 403)
    echo 'The request was refused. Check SUPABASE_PUBLISHABLE_KEY and that 0005_keep_alive.sql is applied.' >&2
    ;;
  000)
    echo 'The project did not respond. Check SUPABASE_URL and whether the project is paused.' >&2
    ;;
  *)
    echo 'The project did not answer the request. It may be paused; check the Supabase dashboard.' >&2
    ;;
esac
head -c 300 "$body" >&2 || true
echo >&2
exit 1
