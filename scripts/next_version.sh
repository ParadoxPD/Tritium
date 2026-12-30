#!/usr/bin/env bash
# Prints the version of the next release, worked out from the v* git tags.
#
#   next_version.sh <major|minor|patch|same> <stable|beta|alpha|rc>
#
# "same" keeps the number of the latest version, to publish another
# pre-release of it or to finish it. With v0.2.0-beta as the latest tag:
#
#   minor beta   -> 0.3.0-beta.1
#   same beta    -> 0.2.0-beta.2
#   same stable  -> 0.2.0
set -euo pipefail

bump=${1:-}
channel=${2:-stable}

fail() { echo "next_version: $1" >&2; exit 1; }

case $channel in stable|beta|alpha|rc) ;; *) fail "unknown channel '$channel'" ;; esac

tags=$(git tag --list 'v[0-9]*' | sed 's/^v//' |
  grep -E '^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$' || true)
latest=$(echo "$tags" | sed 's/-.*//' | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)
IFS=. read -r major minor patch <<< "${latest:-0.0.0}"

case $bump in
  major) number=$((major + 1)).0.0 ;;
  minor) number=$major.$((minor + 1)).0 ;;
  patch) number=$major.$minor.$((patch + 1)) ;;
  same)
    [ -n "$latest" ] || fail "there is no version to continue"
    number=$latest
    if echo "$tags" | grep -qxF "$number"; then
      fail "$number is already released; choose major, minor or patch"
    fi ;;
  *) fail "unknown bump '$bump'" ;;
esac

if [ "$channel" = stable ]; then
  echo "$number"
  exit
fi

# A tag without a count, like v0.2.0-beta, was the first of its kind.
last=$(echo "$tags" | grep -E "^${number//./\\.}-$channel(\.[0-9]+)?$" |
  sed -E "s/^.*-$channel\.?//; s/^$/1/" | sort -n | tail -1 || true)
echo "$number-$channel.$((${last:-0} + 1))"
