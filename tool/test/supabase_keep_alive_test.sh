#!/usr/bin/env bash
# Tests tool/supabase_keep_alive.sh against a local stand-in for the Supabase
# REST API. Needs bash, curl and python3; no network and no credentials.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
script="$root/tool/supabase_keep_alive.sh"
work="$(mktemp -d)"
server_pid=''
failures=0
key='sb_publishable_test-key-123'

cleanup() {
  if [[ -n "$server_pid" ]]; then kill "$server_pid" 2>/dev/null || true; fi
  rm -rf "$work"
}
trap cleanup EXIT

start_server() { # statuses
  : > "$work/requests.log"
  rm -f "$work/port"
  mkfifo "$work/port"
  MOCK_STATUSES="$1" MOCK_LOG="$work/requests.log" \
    python3 "$root/tool/test/mock_supabase.py" > "$work/port" &
  server_pid=$!
  read -r port < "$work/port"
}

stop_server() {
  kill "$server_pid" 2>/dev/null || true
  wait "$server_pid" 2>/dev/null || true
  server_pid=''
}

run_script() { # url key -> sets status and output
  set +e
  output="$(SUPABASE_URL="$1" SUPABASE_PUBLISHABLE_KEY="$2" \
    KEEP_ALIVE_RETRY_SECONDS=0 bash "$script" 2>&1)"
  status=$?
  set -e
}

check() { # description condition...
  local description="$1"
  shift
  if "$@"; then
    echo "ok - $description"
  else
    echo "not ok - $description"
    echo "    output: $output"
    failures=$((failures + 1))
  fi
}

request_count() { wc -l < "$work/requests.log" | tr -d ' '; }
output_has() { [[ "$output" == *"$1"* ]]; }
output_lacks() { [[ "$output" != *"$1"* ]]; }
first_request_is() { head -n 1 "$work/requests.log" | grep -Fq "$1"; }

start_server 200
run_script "http://127.0.0.1:$port" "$key"
check 'succeeds when the database answers' test "$status" -eq 0
check 'sends exactly one request' test "$(request_count)" -eq 1
check 'calls the keep_alive function with POST' \
  first_request_is '"method": "POST", "path": "/rest/v1/rpc/keep_alive"'
check 'sends the key in the apikey header' first_request_is "\"apikey\": \"$key\""
check 'sends no Authorization header' first_request_is '"authorization": null'
check 'does not print the key' output_lacks "$key"
stop_server

start_server 200
run_script "http://127.0.0.1:$port/" "$key"
check 'accepts a project URL with a trailing slash' test "$status" -eq 0
check 'does not double the slash' first_request_is '"path": "/rest/v1/rpc/keep_alive"'
stop_server

start_server 503,200
run_script "http://127.0.0.1:$port" "$key"
check 'retries after a failed attempt' test "$status" -eq 0
check 'stops retrying after the first success' test "$(request_count)" -eq 2
stop_server

start_server 404
run_script "http://127.0.0.1:$port" "$key"
check 'fails when the function is missing' test "$status" -ne 0
check 'gives up after three attempts' test "$(request_count)" -eq 3
check 'points at the migration' output_has '0005_keep_alive.sql'
check 'does not print the key on failure' output_lacks "$key"
stop_server

start_server 401
run_script "http://127.0.0.1:$port" "$key"
check 'fails when the key is rejected' test "$status" -ne 0
check 'names the key secret' output_has 'SUPABASE_PUBLISHABLE_KEY'
stop_server

start_server 200
run_script '' "$key"
check 'fails without a project URL' test "$status" -ne 0
check 'names the missing URL secret' output_has 'SUPABASE_URL'
check 'sends nothing without a project URL' test "$(request_count)" -eq 0
run_script "http://127.0.0.1:$port" ''
check 'fails without a key' test "$status" -ne 0
check 'sends nothing without a key' test "$(request_count)" -eq 0
stop_server

run_script 'http://127.0.0.1:9' "$key"
check 'fails when the project cannot be reached' test "$status" -ne 0

if [[ "$failures" -ne 0 ]]; then
  echo "$failures check(s) failed."
  exit 1
fi
echo 'All checks passed.'
