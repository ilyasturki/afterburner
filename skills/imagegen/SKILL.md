---
name: imagegen
description: Generate or edit a raster image — photo, illustration, sprite, texture, mockup, logo concept, transparent cutout — by handing a brief to the codex CLI's built-in image_gen tool. Use when the deliverable is a bitmap asset rather than SVG, HTML/CSS, or a code-native diagram.
argument-hint: "[the image to generate, or the edit to make]"
---

Codex owns the craft. It loads its own `imagegen` skill on every run — prompt taxonomy, spec schema, transparency handling, model and size rules — so your job is the **brief**, not the prompt: say what the image is and what must hold, and let codex shape it.

## Steps

1. **Settle the destination.** Default to a descriptive filename in the scratchpad. Use a project path only when the user names one, or when the asset is bound to code you are writing.

2. **Write the brief.** The user's own description is the brief — carry their wording through intact and add only what they left unsaid: what the image is for, and the constraints that must hold (text to render verbatim, things to avoid, and on an edit, the invariants to preserve). Their creative direction reaches codex as they wrote it, never as your paraphrase of it. Leave dimensions out unless they asked for a size; pinning pixels sends codex off to post-process with ImageMagick.

3. **Run codex** from the destination directory, so the sandbox can write there:

   ```bash
   cd <dest> && codex exec -s workspace-write --skip-git-repo-check \
     -o <scratch>/codex-last.txt \
     "<brief> Save the image to ./<name>.png and report its absolute path." \
     > <scratch>/codex-run.log 2>&1
   ```

   To edit an existing image, attach it with `-i <file>` — that is what puts it in codex's context, which its edit mode requires:

   ```bash
   cd <dest> && codex exec -s workspace-write --skip-git-repo-check \
     -i <source>.png -o <scratch>/codex-last.txt \
     "<brief> Change only <X>; keep <Y> unchanged. Save the result to ./<name>.png and report its absolute path." \
     > <scratch>/codex-run.log 2>&1
   ```

   `-s workspace-write` lets codex write the file, `--skip-git-repo-check` lets it run outside a repo, and the log and `-o` file go to the scratchpad so a project directory collects only the image. **Set the Bash timeout to 600000** — a run takes two to five minutes, and the 120s default kills it mid-generation.

4. **Read `codex-last.txt`** for the path. On a failure, read `codex-run.log` for the reason before retrying; codex keeps every image it generated under `$CODEX_HOME/generated_images/<session-id>/`, so a lost copy is recoverable from there.

5. **View the image** with the Read tool and check it against the brief: subject, composition, any verbatim text, and each constraint you stated.

6. **Report** the path and what you see. When the image misses the brief, name the miss and offer a re-roll carrying one targeted change — a single change per iteration, never a rewritten brief.

Done when the file exists at the path you report and you have looked at it.
