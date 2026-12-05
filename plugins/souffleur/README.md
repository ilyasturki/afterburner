# Souffleur

A prompter for live calls, inside Claude Code. It listens to both sides of a call, keeps the live transcript in a pane beside the session, and hands it to Claude whenever you ask for help.

The audio of both sides goes to Deepgram for transcription, with your own key, and each call is saved to disk unless `record = false`. Tell the people you are talking to.

```
claude plugin install souffleur --marketplace ilyasturki/afterburner
```

Claude Code loads this folder as a plugin: install it from the marketplace, or add its path to `CLAUDE_CODE_PLUGIN_DIRS`. Put `bin/` on your `PATH` for `souffleur ask`. The plugin runs `bin/souffleur`, which `uv` starts with `websockets` from its cache; ffmpeg and pactl come from the system.

## Use

```
/listen Acme, 2nd call with their CTO, technical    start, and have Claude read what it needs for this call
/listen                                              start without preparing
/listen stop
```

- **Channel 0 is you, channel 1 is them**: the mic on the left, the monitor of the sink the call plays to on the right. Wear headphones, or the mic hears the other side too.
- **Under WSL** (`WSL_DISTRO_NAME` set), `windows/capture.py` runs on Windows through `uv.exe` with `soundcard`: the default microphone on the left, a loopback of the default speakers on the right. It stops when its stdin closes, which happens when the listener exits.
- **A call taken on the phone**, on speaker beside the machine, leaves the right channel silent: until it carries sound, and again after 20 s without any, the mic's voices are told apart by Deepgram's diarisation, the loudest being you, and Claude is told the labels are guessed.
- **Claude answers when you ask**: `souffleur ask` (bind it to a global shortcut) or `/say` (`ctrl+x a`) sends the transcript with "What should I say now?"; a message you type during the call carries the transcript since your previous one, hidden. Claude answers first from what it has, and when something needs reading it looks in the background and comes back only if that changes what to say.
- **The latest answer stays at the bottom of the pane**, under the transcript.
- **With `notes_dir` set**, Haiku reads the new lines every 20 s or so, with the `context` files as reference: the pane gains a card for each term those files explain, and the decisions and actions said. `/listen stop` then has Claude write the meeting's notes to `<notes_dir>/<AAAA-MM-JJ>-reunion-<what>.txt`, a new file each time, in the format of the newest note there.
- **Answers come faster on Sonnet** (`/model sonnet`).

Rehearse without a call: start Claude Code with `SOUFFLEUR_REPLAY` set to a past session's events log, and `/listen` replays it.

Each session writes:

- `<recordings_dir>/<AAAA-MM-JJ-HHMM>-<what the call is>.flac`: the call.
- `…-souffleur.md` beside it: the live transcript, timestamped.
- `~/.local/state/souffleur/sessions/<name>.jsonl`: the raw events, replayable.

## Configuration

`~/.config/souffleur/config.toml`, every key optional:

| Key | Default | |
|---|---|---|
| `deepgram_key_file` | `~/.config/souffleur/deepgram-api-key` | or `DEEPGRAM_API_KEY` |
| `language` | `"multi"` | Deepgram language; `multi` mixes French and English |
| `keyterms` | `[]` | names Deepgram should not mangle |
| `record` | `true` | keep the FLAC and the Markdown transcript |
| `recordings_dir` | `~/souffleur` | |
| `speakers` | `false` | number the other side's voices: THEM 1, THEM 2… |
| `notes_dir` | none | live notes in the pane, and the meeting's notes written there at `/listen stop` |
| `context` | `[]` | files or folders (their `.md` and `.txt`) the live notes explain terms from |

## `souffleur listen`

What the plugin runs: one JSON object per line on stdout, commands on `$XDG_RUNTIME_DIR/souffleur.sock`, one listener at a time. `souffleur stop` or `SIGTERM` stops it cleanly, and ffmpeg dies with it.

| Line | |
|---|---|
| `{"type": "ready", "mic", "call", "recording", "transcript"?, "notes"?, "context"?, "speakers"?}` | capture started; the optional keys come from the configuration |
| `{"type": "segment", "channel", "text", "final", "t", "voice"?, "speaker"?}` | interim text arrives before its final; `voice`, the diarised speaker, on a line told apart on the mic; `speaker`, the diarised voice on the call's channel, with `speakers` |
| `{"type": "voices", "source", "me"}` | `mic`: THEM is now the mic's voices other than `me`; `call`: back to the channels |
| `{"type": "utterance_end", "channel", "t"}` | |
| `{"type": "ask"}` | `souffleur ask` was run |
| `{"type": "error", "message"}` | then it exits with 1 |
