#!/bin/sh
set -eu
project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT
xcrun swiftc \
  "$project_root/SimpleCountingAPP/Models/AuthState.swift" \
  "$project_root/SimpleCountingAPP/Models/CountItem.swift" \
  "$project_root/SimpleCountingAPP/Models/CountProject.swift" \
  "$project_root/SimpleCountingAPP/Models/ActiveCounterSnapshot.swift" \
  "$project_root/SimpleCountingAPP/ViewModels/CountItemStore.swift" \
  "$project_root/tests/client-state/main.swift" \
  -o "$test_dir/client-state-tests"
"$test_dir/client-state-tests"
