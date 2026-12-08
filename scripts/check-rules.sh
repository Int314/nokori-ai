#!/bin/bash
# Checks the rules that need no Mac to verify. scripts/test.sh runs it, and so do the release scripts with --release.
#   scripts/check-rules.sh             source rules
#   scripts/check-rules.sh --release   also stops when the CloudKit records changed since the last tag
set -euo pipefail
cd "$(dirname "$0")/.."
failed=0
fail() { echo "check-rules: $*" >&2; failed=1; }
sources=(Mac iOS iOSWidgets Packages/UsageCore/Sources)
tests=(MacTests Packages/UsageCore/Tests)

# Claude's usage endpoints get our own User-Agent, never one that passes for Claude Code.
if hits=$(grep -rn --include='*.swift' '"User-Agent"' "${sources[@]}" | grep -v '"NokoriAI/'); then
  fail "a User-Agent other than NokoriAI/<version>:"$'\n'"$hits"
fi

# Tokens are only read. Refreshing spends Claude Code's one-time refresh token and logs it out, and writing to its
# keychain item or ~/.codex/auth.json fights the tool that owns them.
if hits=$(grep -rnE --include='*.swift' 'refresh_token|grant_type|SecItemAdd|SecItemUpdate|SecItemDelete|SecKeychainItemModify|SecKeychainAddGenericPassword' "${sources[@]}"); then
  fail "token refresh or keychain write:"$'\n'"$hits"
fi

# Fixtures come from real responses: emails and tokens are masked before they are committed.
if hits=$(grep -rnoE '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[A-Za-z0-9.-]*[A-Za-z]{2,}|sk-ant-[A-Za-z0-9_-]+|eyJ[A-Za-z0-9_-]{10,}\.' "${tests[@]}"); then
  fail "an email or token in the tests (mask it, e.g. <redacted>):"$'\n'"$hits"
fi

# Every string in a String Catalog has a Japanese translation, unless it is marked not to be translated.
for catalog in $(git ls-files '*.xcstrings'); do
  missing=$(python3 -I - "$catalog" <<'PY'
import json, sys
for key, entry in json.load(open(sys.argv[1]))["strings"].items():
    if entry.get("shouldTranslate") is False or entry.get("extractionState") == "stale": continue
    ja = entry.get("localizations", {}).get("ja", {})
    if ja.get("stringUnit", {}).get("state") != "translated" and "variations" not in ja: print(key)
PY
  )
  [[ -z $missing ]] || fail "$catalog has no Japanese for:"$'\n'"$missing"
done

# Trademarks: no Claude or Codex in the app's names (the icon is checked by eye, see docs/SPEC.md).
if hits=$(grep -nE '^ *(PRODUCT_NAME|CFBundleDisplayName):.*(Claude|Codex)' project.yml); then
  fail "Claude or Codex in an app name:"$'\n'"$hits"
fi

if [[ ${1:-} == --release ]]; then
  # Shipped builds use CloudKit's production environment, which never creates record types or fields by itself.
  records=Packages/UsageCore/Sources/UsageCore/CloudRecords.swift
  if tag=$(git describe --tags --abbrev=0 2>/dev/null) && ! git diff --quiet "$tag" -- "$records" && [[ ${NOKORI_CLOUDKIT_DEPLOYED:-} != 1 ]]; then
    fail "$records changed since $tag. Deploy the schema to production in the CloudKit Console, then run again with NOKORI_CLOUDKIT_DEPLOYED=1, or saving fails and nothing reaches the iPhone."
  fi
fi
exit $failed
