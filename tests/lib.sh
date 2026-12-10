# Shared helpers for tests. Sourced by tests/run.sh.
GQ_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail=0
assert_eq() { [ "$1" = "$2" ] || { printf 'FAIL %s: expected [%s] got [%s]\n' "$3" "$2" "$1"; fail=1; }; }
assert_contains() { case "$1" in *"$2"*) ;; *) printf 'FAIL %s: [%s] not in [%s]\n' "$3" "$2" "$1"; fail=1;; esac; }
assert_not_contains() { case "$1" in *"$2"*) printf 'FAIL %s: [%s] found in [%s]\n' "$3" "$2" "$1"; fail=1;; esac; }
assert_ok() { "$@" >/dev/null 2>&1 || { printf 'FAIL: expected success: %s\n' "$*"; fail=1; }; }
assert_fails() { "$@" >/dev/null 2>&1 && { printf 'FAIL: expected failure: %s\n' "$*"; fail=1; }; return 0; }
mk_tmp() { mktemp -d 2>/dev/null || mktemp -d -t gq; }
