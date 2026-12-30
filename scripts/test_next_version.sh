#!/usr/bin/env bash
# Tests next_version.sh in a temporary repository.
set -euo pipefail

script=$(cd "$(dirname "$0")" && pwd)/next_version.sh
repo=$(mktemp -d)
trap 'rm -rf "$repo"' EXIT
cd "$repo"
git init -q
git -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false \
  commit -q --allow-empty -m start

failures=0
check() { # expected, bump, channel
  local actual
  actual=$("$script" "$2" "$3" 2>/dev/null) || actual=error
  if [ "$actual" != "$1" ]; then
    echo "FAIL: $2 $3 gave $actual, expected $1"
    failures=$((failures + 1))
  fi
}
tag() { git -c tag.gpgsign=false tag "$1"; }

check 0.1.0 minor stable
check error same stable
tag v0.1.0-alpha; tag v0.1.0-beta; tag v0.2.0-beta; tag vnext; tag v1
check 0.3.0-beta.1 minor beta
check 0.2.0-beta.2 same beta
check 0.2.0-rc.1 same rc
check 0.2.0 same stable
check 0.2.1 patch stable
check 1.0.0 major stable
tag v0.2.0-beta.2; tag v0.2.0-beta.10
check 0.2.0-beta.11 same beta
tag v0.2.0
check error same stable
check error same beta
check 0.2.1-beta.1 patch beta
tag v0.10.0
check 0.11.0 minor stable
check error huge stable
check error minor nightly

[ "$failures" = 0 ] && echo "next_version.sh: all checks passed"
