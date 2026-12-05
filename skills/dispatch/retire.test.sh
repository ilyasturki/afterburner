#!/usr/bin/env bash
# Scratch scenario for retire.sh with a stub claude: a working session stays pending, then retires once idle, and a stuck one under RETIRE_WORKING;
# a done session still locking its worktree is stopped and retires;
# a refused claude rm stays pending and leaves its output; a moved branch, uncommitted work and a re-readied slug are kept.
set -euo pipefail
RETIRE=$(dirname "$(readlink -f "$0")")/retire.sh
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
R=$T/repo RUN=$T/run
mkdir -p "$T/bin" "$RUN"/{landed,ready,retire}
git init -q -b main "$R"
git -C "$R" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
cat >"$T/bin/claude" <<STUB
#!/usr/bin/env bash
[ "\$1" = agents ] && { cat $T/agents.json; exit 0; }
[ "\$1" = stop ] && { echo "\$2" >>$T/stopped; exit 0; }
[ "\$1" = rm ] && [ "\$2" = id-refused ] && { echo "refused: unpushed work"; exit 1; }
[ "\$1" = rm ] && jq --arg id "\$2" '[.[] | select(.id != \$id)]' $T/agents.json >$T/agents.tmp && mv $T/agents.tmp $T/agents.json
STUB
chmod +x "$T/bin/claude"
export PATH=$T/bin:$PATH
for s in idle stuck done refused moved dirty again; do
    git -C "$R" worktree add -q -b "worktree-$s" "$T/wt-$s" main
    git -C "$T/wt-$s" -c user.name=t -c user.email=t@t commit -q --allow-empty -m "feat: $s"
    git -C "$R" rev-parse "worktree-$s" >"$RUN/retire/$s"
    touch "$RUN/landed/$s"
done
git -C "$R" worktree lock --reason "claude session stuck" "$T/wt-stuck"
git -C "$R" worktree lock --reason "claude session done (pid 1 start 1)" "$T/wt-done"
git -C "$T/wt-moved" -c user.name=t -c user.email=t@t commit -q --allow-empty -m "feat: after ready"
echo wip >"$T/wt-dirty/wip.txt"
touch "$RUN/ready/again"
echo '[{"id":"id-idle","name":"idle","state":"working"},{"id":"id-stuck","name":"stuck","state":"working"},{"id":"id-done","name":"done","state":"done"},{"id":"id-refused","name":"refused","state":"idle"}]' >"$T/agents.json"
echo "== pass 1"; bash "$RETIRE" "$RUN" "$R" | sort
echo "pending: $(ls "$RUN/retire" | tr '\n' ' ')"
echo "refused err: $(tail -1 "$RUN/retire/refused.err")"
echo "stopped: $(sort "$T/stopped" | tr '\n' ' ')"
echo '[{"id":"id-idle","name":"idle","state":"idle"},{"id":"id-stuck","name":"stuck","state":"working"},{"id":"id-refused","name":"refused","state":"idle"}]' >"$T/agents.json"
echo "== pass 2"; bash "$RETIRE" "$RUN" "$R"
echo "pending: $(ls "$RUN/retire" | tr '\n' ' ')"
echo "== pass 3, RETIRE_WORKING"; RETIRE_WORKING=1 bash "$RETIRE" "$RUN" "$R"
echo "pending: $(ls "$RUN/retire" | tr '\n' ' ')"
echo "branches: $(git -C "$R" branch --format='%(refname:short)' | tr '\n' ' ')"
echo "worktrees: $(git -C "$R" worktree list | wc -l)"
