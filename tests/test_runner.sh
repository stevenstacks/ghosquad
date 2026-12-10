test_assert_eq_passes() { assert_eq "a" "a" "same"; }
test_assert_eq_detects() { ( fail=0; assert_eq "a" "b" "diff" >/dev/null; exit $fail ) && fail=1 || true; }
