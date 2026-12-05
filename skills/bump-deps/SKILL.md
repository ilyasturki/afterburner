---
name: bump-deps
description: Bump dependencies — npm/pnpm/yarn/bun, Go modules, Cargo crates, or nixpkgs-resolved deps via the flake — safe bumps in bulk, breaking ones a set at a time, then refresh any lockfile-derived Nix hash.
argument-hint: "[optional: package filter or flags, e.g. react, --target minor, or a module path]"
disable-model-invocation: true
---

## User's Prompt

$ARGUMENTS

## Context

Working tree:
!`git status --short`

Manifests in this repo:
!`git ls-files | grep -E '(^|/)(package\.json|go\.mod|Cargo\.toml|pyproject\.toml|flake\.nix)$' | head -30`

Available upgrades at the root (Go: direct/indirect per module — npm: grouped by semver level, ncu's first line names the package manager — Cargo: `Updating` is the safe pass, `Unchanged … (available: …)` the breaking one):
!`bash -c 'if [ -f go.mod ]; then echo "# go"; go list -m -u -f "{{if .Update}}{{if .Indirect}}indirect{{else}}direct  {{end}} {{.Path}} {{.Version}} -> {{.Update.Version}}{{end}}" all 2>/dev/null | grep . | sort; fi; if [ -f package.json ]; then echo "# npm"; npx -y npm-check-updates --format group 2>&1 | head -200; fi; if [ -f Cargo.toml ]; then echo "# cargo"; cargo update --dry-run --verbose 2>&1 | grep -E "^ +(Updating|Unchanged|Adding|Removing) [^ ]+ v" | head -150; fi'`

Lockfile-derived hashes (each one goes stale the moment deps move):
!`git grep -nE "vendorHash|vendorSha256|cargoHash|outputHashes|npmDepsHash|pnpmDeps|outputHash " -- '*.nix' | head -20`

## Your Task

Upgrade this repo's dependencies from the lists above, honoring any filter or flags in the prompt. Cover every manifest listed: one nested below the root, or of an ecosystem with no section above, gets its upgrades listed by whatever tool resolves it.

**Baseline first.** Run the repo's own verify gate — whatever `justfile` / `Makefile` / `package.json#scripts` / the CI workflow actually runs — and record what already fails, so you can tell pre-existing breakage from breakage you caused. If the repo has a visual or e2e harness (VHS tapes, Playwright snapshots, golden files), run it now and copy its output to your scratchpad: with no "before" set, a post-bump screenshot tells you nothing.

**Safe pass.** Bulk-apply patch and minor bumps, install, re-verify. Whatever breaks wasn't safe — move it to the breaking pass.

**Breaking pass.** Major bumps, `0.x` minors, and anything coupled to one, a set at a time: coupled packages move together, and each migration is grounded in the repo's real usage rather than the changelog alone.

**Refresh the derived artifacts.** A hash the grep above found, a vendored checksum, a committed lockfile-derived manifest — the bump silently staled it and no test script will notice. Refresh each as part of the pass.

**Verify the real build, not only the tests.** Run the production build once: a native-addon or toolchain bump can regress packaging — a prebuilt binary autoPatchelf can't satisfy, an ABI mismatch, a cross-compile target that stops linking — while every unit test still passes.

**Read the visual harness against its noise floor.** Screenshot and e2e diffs are dominated by capture timing, not rendering: a modal caught half-open reads as a huge pixel delta. Establish the floor before believing any diff — re-run the tapes a second time on the new deps, and once more on the old ones. A frame that also differs run-to-run within one dep set is noise. Only a frame stable within each set and different across them is a candidate regression, and you confirm it by looking at the two images, not at the metric.

**Leave everything in the working tree — never commit.** Report what upgraded, what code changed, and what's still failing.

## Go modules

- `go get -u ./...` skips test-only dependencies — use `go get -u -t ./...`, then `go mod tidy`.
- There is no cross-major pass to run: majors live at different import paths (`/v2`), so `go list -m -u` never offers one. A major means editing the import path by hand, and only then does the breaking-pass discipline apply.
- A coupled set (the charm stack, the `golang.org/x` set) moves together under MVS — bump it as one and let `tidy` settle the graph.
- After `tidy`, check the `go` and `toolchain` directives. If a dep pushed them past the toolchain the packaged build pins (the `go` in nixpkgs, the `go-version` in CI), the build fails on toolchain rather than on your code.
- Modules still listed by `go list -m -u all` but absent from `go.mod` after `tidy` are test-only deps of your deps. They are not yours to bump.

## Cargo

- `cargo update` applies the `Updating` lines — `Cargo.lock` only, across the whole workspace. An `Unchanged` line moves only once you raise its requirement in the `Cargo.toml` that declares it (or `[workspace.dependencies]`), then `cargo update -p <crate>`.
- An `Unchanged` crate no `Cargo.toml` of yours names is held by a dependency's requirement. It is not yours to bump.

## Nix packaging

- A stale `vendorHash` does **not** report a hash mismatch. The vendor derivation is fixed-output: Nix sees the recorded hash already in the store, reuses the old contents, and the build fails downstream with something misleading — for `buildGoModule`, `is marked as explicit in vendor/modules.txt, but not explicitly required in go.mod`. To get the real hash, set the field to `pkgs.lib.fakeHash`, build, and read the `got:` line. Same move for `cargoHash` and `npmDepsHash`.
- `cargoLock.lockFile` reads `Cargo.lock` directly and needs no refresh; only its `outputHashes` (git-sourced crates) go stale.
- Run `nix flake update` as its own labeled step after the dependency bumps are green, and rebuild. It is a build input so it belongs in scope, but keeping it separate lets the user revert it alone — and it moves the compiler under the code, so a failure there is a different failure. Deps with no lockfile of their own — a `pyproject = true` build's version ranges, `buildInputs` — resolve from nixpkgs: for them this step *is* the bump.

## npm

- Spell out `npm-check-updates` in commands: `npx ncu` resolves to a different, deprecated package.
- ncu only edits `package.json` — run the package manager it detected afterward.
