. "$GQ_ROOT/scripts/lib/all.sh"

test_json_get_simple() { assert_eq "$(printf '{"cwd":"/a/b","x":1}' | json_get cwd)" "/a/b" "cwd"; }
test_json_get_windows_path() { assert_eq "$(printf '{"cwd":"C:\\\\Users\\\\x"}' | json_get cwd)" 'C:\Users\x' "win"; }
test_json_get_escaped_quote() { assert_eq "$(printf '{"prompt":"say \\"hi\\""}' | json_get prompt)" 'say "hi"' "quote"; }
test_json_get_missing() { assert_eq "$(printf '{"a":"b"}' | json_get cwd)" "" "missing"; }
test_json_escape() { assert_eq "$(json_escape 'a"b\c
d')" 'a\"b\\c\nd' "escape"; }
test_to_posix_windows() { assert_eq "$(PATH=/usr/bin:/bin to_posix 'C:\Users\x')" "/c/Users/x" "posix"; }
test_to_posix_unix() { assert_eq "$(to_posix /a/b)" "/a/b" "unix"; }
test_expand_home() { assert_eq "$(HOME=/h expand_home '~/m')" "/h/m" "home"; }
test_state_set_get() {
  d=$(mk_tmp); gq_state_set "$d/.state" count 1; gq_state_set "$d/.state" count 2
  assert_eq "$(gq_state_get "$d/.state" count)" "2" "state"
  assert_eq "$(grep -c '^count=' "$d/.state")" "1" "one line"
}
