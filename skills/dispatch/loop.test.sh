#!/usr/bin/env bash
# Scratch scenario for loop.sh with a stub claude: launch order by after=, a question waking the dispatcher,
# a parked session and a landed one staying quiet, a parked brief never launching, then done once every queued brief
# has landed or is parked, and a session past its budget reported once.
set -euo pipefail
LOOP=$(dirname "$(readlink -f "$0")")/loop.sh
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
R=$T/repo RUN=$T/run D=$T/run/repo
git init -q -b main "$R"
git -C "$R" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
mkdir -p "$T/bin" "$D"/{ready,questions,failed,landed,waiting}
echo '[]' >"$T/agents.json"
cat >"$T/bin/claude" <<EOF
#!/usr/bin/env bash
[ "\$1" = agents ] && { cat $T/agents.json; exit 0; }
while [ \$# -gt 0 ]; do [ "\$1" = -n ] && echo "\$2" >>$T/launched.log; shift; done
EOF
chmod +x "$T/bin/claude"
export PATH=$T/bin:$PATH
echo dispatcher >"$RUN/dispatcher"
for s in a b c d; do echo "# $s" >"$D/$s.md"; done
printf 'a opus high\nb opus high after=a\nc opus high risky after=a,b\nd opus high\n' >"$D/queue"
touch "$D/waiting/d"
pass() { timeout 5 bash "$LOOP" "$RUN" "$R" || true; }

echo "== pass 1 (nothing landed)"; pass; echo "launched: $(tr '\n' ' ' <"$T/launched.log")"
touch "$D/landed/a"
echo "== pass 2 (a landed)"; pass; echo "launched: $(tr '\n' ' ' <"$T/launched.log")"
echo "q" >"$D/questions/b.md"
echo "== pass 3 (question from b)"; pass
echo '[{"name":"b","state":"idle"}]' >"$T/agents.json"
touch "$D/waiting/b"
echo "== pass 4 (b idle but parked: quiet)"; pass
rm "$D/waiting/b"
echo "== pass 5 (b idle, no longer parked)"; pass
echo '[{"name":"a","state":"stopped"}]' >"$T/agents.json"
touch "$D/landed/b"
echo "== pass 6 (b landed: c launches; a, landed and stopped, stays quiet)"; pass; echo "launched: $(tr '\n' ' ' <"$T/launched.log")"
touch "$D/landed/c"
echo "== pass 7 (all landed but d, parked)"; pass; echo "launched: $(tr '\n' ' ' <"$T/launched.log")"
mkdir -p "$D/tests"; echo 'skip: it.skip("a")' >"$D/tests/a"
echo "== pass 8 (a's landing skipped a test)"; pass
echo "# e" >"$D/e.md"; echo 'e opus high budget=1' >>"$D/queue"
touch -d '5 minutes ago' "$D/launched/e"
echo "== pass 9 (e, launched 5 minutes ago, is past its 1 minute budget)"; pass
