#!/usr/bin/env bash
# Scratch scenario for land.sh: 2 clean branches (s1 also skipping a test and cutting another), 1 conflicting, 1 red, 1 after the red, 1 withdrawn mid-check, 1 landed with uncommitted work kept, base dirty, base moved mid-check,
# then an overlap block.
set -euo pipefail
LAND=$(dirname "$(readlink -f "$0")")/land.sh
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
R=$T/repo RUN=$T/run
export DISPATCH_LOCKS=$T
mkdir -p "$T/bin"
printf '#!/bin/sh\n[ "$1" = agents ] && echo "[]"\n' >"$T/bin/claude"
chmod +x "$T/bin/claude"
export PATH=$T/bin:$PATH
g() { git -C "$R" -c user.name=t -c user.email=t@t "$@"; }
mkdir -p "$R" "$RUN/ready"
git init -q -b main "$R"
printf 'one\ntwo\nthree\n' >"$R/a.txt"; echo d >"$R/d.txt"; echo e >"$R/e.txt"; echo f6 >"$R/f6.txt"; printf 'it("a")\nit("b")\n' >"$R/x.test.js"
g add -A; g commit -qm "chore: base"
branch() { # name, file, content
    g worktree add -q -b "worktree-$1" "$T/wt-$1" main
    printf '%b' "$3" >"$T/wt-$1/$2"
    git -C "$T/wt-$1" add -A; git -C "$T/wt-$1" -c user.name=t -c user.email=t@t commit -qm "feat: $1 change"
    printf '%b' "$3.\n" >>"$T/wt-$1/$2-2"
    git -C "$T/wt-$1" add -A; git -C "$T/wt-$1" -c user.name=t -c user.email=t@t commit -qm "feat: $1 second"
}
branch s1 f1.txt 'f1\n'
printf 'it.skip("a")\n' >"$T/wt-s1/x.test.js"; git -C "$T/wt-s1" -c user.name=t -c user.email=t@t commit -qam "test: s1 skips a"
branch s2 a.txt 'one\nTWO-s2\nthree\n'
branch s3 a.txt 'one\nTWO-s3\nthree\n'
branch s4 f4.txt 'RED\n'
branch s5 f5.txt 'f5\n'
branch s6 f6.txt 'f6-s6\n'
branch user u.txt 'u\n'
for s in s1 s2 s3 s4 s5; do git -C "$T/wt-$s" rev-parse HEAD >"$RUN/ready/$s"; touch -d "@$((1700000000 + ${s#s}))" "$RUN/ready/$s"; done
# The check's first run fast-forwards main to the user branch (the user committing while a batch is checked) and withdraws s2's ready.
cat >"$RUN/check-fast" <<CK
if [ ! -e $T/moved ]; then touch $T/moved; git -C $R merge -q --ff-only worktree-user; rm -f $RUN/ready/s2; fi
! git grep -q RED
CK
# Base dirty: an unstaged edit and a staged one, on files no branch touches.
echo d-dirty >"$R/d.txt"; echo e-staged >"$R/e.txt"; g add e.txt
echo wip >"$T/wt-s5/wip.txt"
echo "== run 1"; set +e; bash "$LAND" "$RUN" "$R" main | tee "$T/run1.out"; echo "exit ${PIPESTATUS[0]}"; set -e
grep -q "^kept s5: uncommitted" "$T/run1.out" && echo "s5 worktree kept"
echo "== main"; g log --format='%h %s' main
echo "== state"; for d in ready landed failed; do echo "[$d]"; for f in "$RUN/$d"/*; do [ -e "$f" ] && echo "  $(basename "$f"): $(head -1 "$f")"; done; done
echo "== s3 failure"; cat "$RUN/failed/s3"
echo "== tests flagged"; ls "$RUN/tests"; cat "$RUN/tests/s1"
[ ! -e "$RUN/landed/s2" ] && [ ! -e "$RUN/failed/s2" ] && echo "s2 withdrawn: left out"
echo "== base status"; g status --short
grep -q d-dirty "$R/d.txt" && grep -q e-staged "$R/e.txt" && g diff --cached --quiet -- d.txt && echo "dirt kept"
# Overlap: the base edits f6.txt, s6 changes it too.
echo f6-dirty >"$R/f6.txt"
git -C "$T/wt-s6" rev-parse HEAD >"$RUN/ready/s6"
echo "== run 2"; set +e; bash "$LAND" "$RUN" "$R" main; echo "exit $?"; set -e
echo "[ready] $(ls "$RUN/ready")"
# Unblock: the user stashes; run again lands s6.
g stash -q
echo "== run 3"; bash "$LAND" "$RUN" "$R" main; echo "exit $?"
g stash pop -q || echo "stash pop conflicted (expected: f6 changed on both sides)"
echo "== main"; g log -3 --format='%h %s' main
echo "linear: $(g rev-list --merges main | wc -l) merges"
echo "land worktree left: $(g worktree list | grep -c "$RUN/land")"
