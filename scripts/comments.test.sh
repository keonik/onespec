#!/usr/bin/env bash
set -euo pipefail
script=$(cd "$(dirname "$0")" && pwd)/comments.sh
repo=$(mktemp -d)
trap 'rm -rf "$repo"' EXIT
cd "$repo" && git init -q

cat >a.blood <<'BLOOD'
/// one
namespace a
const URL: str = "https://x // no" // two
const RAW: str = r#"quote " // no"#
const LONG: str = """
    // no "quoted" ${f("}", '"')} // no
    """
fn g(c: u8) -> str { if c == '"' || c == '\'' || c == '/' { "\" // no" } else { "$$ ${h({ "// no" })} // no" } } // three
fn r#region() {}
// four, and "an open quote
BLOOD
printf '//go:build !sqlite\n\npackage a\n\n// one\nfunc A() {} // two\nvar s = "// string"\n' >a.go
printf '#!/usr/bin/env python\n# one\nx = 1\ns = "# string"\n' >a.py
printf '/// one\nfn a() {} /* two */\nconst S: &str = "// string";\n' >a.rs
printf '#!/usr/bin/env bash\n# one\necho "# string"\n' >a.sh
printf '// one\nconst s = "// string"; /* two */\n' >a.ts

fail() { echo "FAIL: $*" >&2; exit 1; }
says() { grep -q "$1" <<<"$("$script" check 2>&1 || true)"; }

"$script" check >/dev/null 2>&1 || true
[ ! -e comment-baseline.json ] || fail "check wrote a baseline"

"$script" seed >/dev/null
expected='{"a.blood":4,"a.go":2,"a.py":1,"a.rs":2,"a.sh":1,"a.ts":2}'
[ "$(jq -c . comment-baseline.json)" = "$expected" ] || fail "seed counted $(jq -c . comment-baseline.json), want $expected"
[ "$("$script" list | grep '^a.blood' | cut -d: -f2 | tr '\n' ' ')" = "1 3 8 10 " ] || fail "wrong lines: $("$script" list)"
"$script" check || fail "check fails right after seeding"
if "$script" seed 2>/dev/null; then fail "a second seed ran"; fi

printf '/// five\n' >>a.blood
says 'No new comments: a.blood has 5, baseline allows 4' || fail "a new doc comment passed check"
"$script" baseline >/dev/null
says 'No new comments: a.blood has 5, baseline allows 4' || fail "baseline raised a count"

printf 'namespace a\n' >a.blood
says 'Stale comment baseline: a.blood has 0, baseline says 4' || fail "a deleted comment was not reported stale"
"$script" baseline >/dev/null
jq -e 'has("a.blood") | not' comment-baseline.json >/dev/null || fail "baseline kept an emptied file"
"$script" check || fail "check fails after regenerating the baseline"

printf '// new\n' >b.blood
says 'No new comments: b.blood has 1, baseline allows 0' || fail "a new file's comment passed check"
"$script" baseline >/dev/null
jq -e 'has("b.blood") | not' comment-baseline.json >/dev/null || fail "baseline added a new file"
rm b.blood

printf 'const A: str = "no end\n// hidden\n' >c.blood
if "$script" check >/dev/null 2>&1; then fail "a file it could not follow passed check"; fi
says 'c.blood:1: a string here has no end' || fail "a file it could not follow was not named"

echo "comments.sh: ok"
