import { atom, read, update } from 'claude-code'
import type { EngineInterface, HookStream, ProcessSpawnChunk, ProcessSpawnResult, Register } from 'claude-code'

import type { Answer, Channel, Line, Listening, Notes } from '../types'

const PANE = 'souffleur'
const ME: Channel = 0
const THEM: Channel = 1
const SPEAKER = ['ME', 'THEM'] as const
const SHOWN = ['Me', 'Them'] as const

const listening = atom({ plugin: 'souffleur', key: 'listening' } as const, { state: 'off', detail: '' } as Listening)
const lines = atom({ plugin: 'souffleur', key: 'lines' } as const, [] as Line[])
const interim = atom({ plugin: 'souffleur', key: 'interim' } as const, ['', ''] as [string, string])
const sent = atom({ plugin: 'souffleur', key: 'sent' } as const, 0)
const answer = atom({ plugin: 'souffleur', key: 'answer' } as const, { text: '', pending: false } as Answer)
const NO_NOTES: Notes = { terms: [], decisions: [], actions: [] }
const notes = atom({ plugin: 'souffleur', key: 'notes' } as const, NO_NOTES)

const INSTRUCTIONS = `Souffleur is now listening to a live call I'm taking. What the call is, and what you need for it, comes from what I gave with /listen and the files it points to.

You are my prompter. I glance at your reply in the middle of the conversation, often while I'm already talking, so I only take in what I can read in a few seconds. Give me the thing itself, ready to use: the words to say, the code to write, the figure, the name; never advice on how to answer. Reply in the call's language.

How the call reaches you: my microphone is ME, the other side is THEM. It is live speech-to-text, so words are often wrong, names mangled and sentences cut: read through to what was meant. What was said since my previous message comes attached as <call-transcript>, after the last lines you already had in <already-sent>.

Whatever I say out loud comes from you, so a fact about me, a number or a date you are not sure of must not reach me as if it were true. When something needs reading (a file, a repo, a page), answer first from what you already have, start the lookup with the Agent tool in the background, and come back to me only if what it finds changes what I should say.

This holds until I say the call is over.`

const ASK = 'What should I say now?'
const QUIET = '·'
const LEAD_IN = 6
const SHOWN_LINES = 200

const VOICES_MIC =
  'The call does not play through this machine: ME and THEM are now told apart by voice on my microphone. A short line can sit on the wrong side, and the lines before the second voice was heard may all read ME.'
const VOICES_CALL = 'The call plays through this machine again: ME and THEM come from their own channels.'
const SPEAKERS_NOTE = 'THEM 1, THEM 2… are different people on the other side, told apart by voice: the numbers can swap or split one person in two.'

const NOTES_EVERY = 20_000
const SHOWN_TERMS = 4
const NOTES_RULES = `You take notes during a meeting I am in, from its live speech-to-text (ME is me, THEM n the others; words are often wrong). From the new lines, return only what is not already in the notes, as JSON and nothing else:
{"terms": [{"term": "...", "meaning": "..."}], "decisions": ["..."], "actions": ["..."]}
- terms: a company name, acronym, product, person or piece of jargon that was said and that the reference notes below explain, with that explanation in one short line. Nothing the reference does not cover, nothing common.
- decisions: what the meeting settled, in one short line each.
- actions: who does what (and by when, if said), in one short line each.
Write in the meeting's language. Empty arrays when nothing new.`

const prep = (call: string) =>
  `The call I'm about to take: ${call}\n\nRead now whatever you need to help me during it (what this points to, my notes, files), then tell me in one line that you're ready.`

const LOOKUP_BACK = `This is your background lookup coming back. Tell me only what changes what I should say; if nothing does, reply with just "${QUIET}".`

type Meeting = { transcript?: string; notes?: string; context: string[]; speakers: boolean }
const NO_MEETING: Meeting = { context: [], speakers: false }
let meeting = NO_MEETING

function who(line: Line, names: readonly [string, string]): string {
  const n = line.speaker ?? line.voice
  return meeting.speakers && line.channel === THEM && n !== undefined ? `${names[THEM]} ${n + 1}` : names[line.channel]
}

function turns(all: readonly Line[]): Line[] {
  const merged: Line[] = []
  for (const line of all) {
    const last = merged[merged.length - 1]
    if (last && last.channel === line.channel && who(last, SPEAKER) === who(line, SPEAKER)) merged[merged.length - 1] = { ...last, text: `${last.text} ${line.text}` }
    else merged.push(line)
  }
  return merged
}

function said(all: readonly Line[]): string[] {
  return turns(all).map(line => `${who(line, SPEAKER)}: ${line.text}`)
}

function transcriptBlock(earlier: readonly Line[], fresh: readonly Line[], live: readonly [string, string], note = ''): string {
  const talking = [THEM, ME].filter(channel => live[channel]).map(channel => `${SPEAKER[channel]} (still talking): ${live[channel]}`)
  const context = earlier.length ? ['<already-sent>', ...said(earlier), '</already-sent>'] : []
  return [...(note ? [note] : []), ...context, '<call-transcript>', ...said(fresh), ...talking, '</call-transcript>'].join('\n')
}

function leadInStart(all: readonly Line[], from: number): number {
  const floor = Math.max(0, from - LEAD_IN)
  let start = from
  while (start > floor && all[start - 1]!.channel === ME) start--
  while (start > floor && all[start - 1]!.channel === THEM) start--
  return start
}

function speaking(live: readonly [string, string], channel: Channel, text: string): [string, string] {
  return channel === ME ? [text, live[1]] : [live[0], text]
}

function souffleur($: EngineInterface): string {
  return `${$.plugin.root}/bin/souffleur`
}

function follow($: EngineInterface): void {
  void $.ui.scroll({ in: PANE, to: 'end' }).catch(() => undefined)
}

let child: HookStream<ProcessSpawnChunk, ProcessSpawnResult> | undefined
let isAsking = false
let note = ''
let voicesFrom = 'call'
let stopAsked = false
let reference = ''
let notesFrom = 0
let notesAt = 0
let notesBusy = false
let notesTimer: { cancel: () => void } | undefined

function stopNotesTimer(): void {
  notesTimer?.cancel()
  notesTimer = undefined
}

function addNote(text: string): void {
  note = note ? `${note}\n${text}` : text
}

function submit($: EngineInterface, text: string): Promise<unknown> {
  return $.prompt.submit({ text, asUser: true }).catch(error => $.ui.toast(`souffleur: ${error instanceof Error ? error.message : String(error)}`))
}

async function takeTranscript($: EngineInterface): Promise<string | undefined> {
  const all = await read($, lines)
  const from = await read($, sent)
  const live = await read($, interim)
  if (all.length === from && !live[ME] && !live[THEM] && !note) return undefined
  await update($, sent, () => all.length)
  const block = transcriptBlock(all.slice(leadInStart(all, from), from), all.slice(from), live, note)
  note = ''
  return block
}

async function askNow($: EngineInterface): Promise<void> {
  const block = await takeTranscript($)
  await update($, answer, card => ({ ...card, pending: true }))
  follow($)
  await submit($, block ? `${block}\n\n${ASK}` : ASK)
}

function ask($: EngineInterface): void {
  if (isAsking) return
  isAsking = true
  void askNow($).finally(() => {
    isAsking = false
  })
}

async function handle($: EngineInterface, message: Record<string, unknown>, label: string): Promise<string | undefined> {
  switch (message.type) {
    case 'ready':
      meeting = {
        transcript: typeof message.transcript === 'string' ? message.transcript : undefined,
        notes: typeof message.notes === 'string' ? message.notes : undefined,
        context: Array.isArray(message.context) ? message.context.map(String) : [],
        speakers: message.speakers === true,
      }
      if (meeting.speakers) addNote(SPEAKERS_NOTE)
      if (meeting.notes) reference = await readReference($, meeting.context)
      await update($, listening, () => ({ state: 'listening', detail: `${message.mic} · ${message.call}` }))
      $.ui.status('listening to the call · /listen stop')
      if (label) void submit($, prep(label))
      return undefined
    case 'segment': {
      const channel = message.channel === THEM ? THEM : ME
      const text = String(message.text)
      const voice = typeof message.voice === 'number' ? { voice: message.voice } : {}
      const speaker = typeof message.speaker === 'number' ? { speaker: message.speaker } : {}
      if (message.final && text) await update($, lines, all => [...all, { channel, text, ...voice, ...speaker }])
      await update($, interim, live => speaking(live, channel, message.final ? '' : text))
      if (message.final) {
        follow($)
        if (meeting.notes) void takeNotes($)
      }
      return undefined
    }
    case 'voices': {
      const me = Array.isArray(message.me) ? message.me.map(Number) : []
      if (message.source === 'mic') {
        await update($, lines, all => all.map(line => (line.voice === undefined ? line : { ...line, channel: me.includes(line.voice) ? ME : THEM })))
        if (voicesFrom !== 'mic') addNote(VOICES_MIC)
      } else if (voicesFrom === 'mic') addNote(VOICES_CALL)
      voicesFrom = String(message.source)
      return undefined
    }
    case 'ask':
      ask($)
      return undefined
    case 'error':
      return String(message.message)
    default:
      return undefined
  }
}

async function readReference($: EngineInterface, paths: readonly string[]): Promise<string> {
  const files: string[] = []
  for (const path of paths) {
    try {
      const { kind } = await $.fs.stat(path)
      if (kind === 'dir') {
        const entries = await $.fs.list(path)
        files.push(...entries.filter(entry => entry.kind === 'file' && /\.(md|txt)$/.test(entry.name)).map(entry => `${path}/${entry.name}`))
      } else files.push(path)
    } catch (error) {
      $.ui.log(`souffleur: cannot read ${path}: ${error}`, { to: 'debug' })
    }
  }
  const parts = await Promise.all(
    files.sort().map(async file => {
      try {
        return `<reference file="${file}">\n${await $.fs.read(file)}\n</reference>`
      } catch (error) {
        $.ui.log(`souffleur: cannot read ${file}: ${error}`, { to: 'debug' })
        return ''
      }
    }),
  )
  return parts.filter(Boolean).join('\n\n')
}

function notesPrompt(earlier: readonly Line[], fresh: readonly Line[], current: Notes): string {
  return [
    `<notes-so-far>\n${JSON.stringify(current)}\n</notes-so-far>`,
    ...(earlier.length ? ['<earlier-lines>', ...said(earlier), '</earlier-lines>'] : []),
    '<new-lines>',
    ...said(fresh),
    '</new-lines>',
  ].join('\n')
}

function parseNotes(text: string): Notes | undefined {
  const json = text.slice(text.indexOf('{'), text.lastIndexOf('}') + 1)
  try {
    const raw = JSON.parse(json) as Partial<Notes>
    const strings = (list: unknown) => (Array.isArray(list) ? list.filter(item => typeof item === 'string' && item.trim()) : []) as string[]
    const terms = (Array.isArray(raw.terms) ? raw.terms : []).filter(item => item && typeof item.term === 'string' && typeof item.meaning === 'string')
    return { terms, decisions: strings(raw.decisions), actions: strings(raw.actions) }
  } catch {
    return undefined
  }
}

async function takeNotes($: EngineInterface): Promise<void> {
  if (notesBusy || notesTimer) return
  notesBusy = true
  let ran = false
  try {
    const wait = notesAt + NOTES_EVERY - (await $.clock.now())
    if (wait > 0) {
      notesTimer = $.clock.after(wait, () => {
        notesTimer = undefined
        void takeNotes($)
      })
      return
    }
    ran = await notesPass($)
  } finally {
    notesBusy = false
  }
  if (ran && meeting.notes && (await read($, lines)).length > notesFrom) void takeNotes($)
}

async function notesPass($: EngineInterface): Promise<boolean> {
  const all = await read($, lines)
  if (all.length <= notesFrom) return false
  notesAt = await $.clock.now()
  const from = notesFrom
  notesFrom = all.length
  const current = await read($, notes)
  const system = reference ? [{ text: NOTES_RULES }, { text: reference, cache: true as const }] : NOTES_RULES
  const reply = await $.model.complete({
    model: 'haiku',
    system,
    prompt: notesPrompt(all.slice(Math.max(0, from - LEAD_IN), from), all.slice(from, notesFrom), current),
    effort: 'low',
    timeoutMs: 60_000,
  })
  const added = reply.isAnswered ? parseNotes(reply.text) : undefined
  $.ui.log(`souffleur: notes pass, cache read ${reply.usage.cache_read_input_tokens ?? 0} tokens`, { to: 'debug' })
  if (!added) {
    notesFrom = from
    $.ui.log(`souffleur: notes pass gave nothing: ${reply.isAnswered ? reply.text : reply.reason}`, { to: 'debug' })
    return true
  }
  const known = new Set(current.terms.map(term => term.term.toLowerCase()))
  await update($, notes, now => ({
    terms: [...now.terms, ...added.terms.filter(term => !known.has(term.term.toLowerCase()))],
    decisions: [...now.decisions, ...added.decisions],
    actions: [...now.actions, ...added.actions],
  }))
  return true
}

async function summarise($: EngineInterface): Promise<void> {
  if (!meeting.notes) return
  const dir = meeting.notes.slice(0, meeting.notes.lastIndexOf('/'))
  const noted = await read($, notes)
  const source = meeting.transcript ? `the full transcript in ${meeting.transcript}` : `the full transcript below`
  const lead = [
    `The meeting is over. Write its notes to ${meeting.notes}, a new file, following the format of the newest note in ${dir}: a first line saying what the meeting was, when, where and who attended, then short bullets in the meeting's language. Work from ${source}; the decisions and actions noted live are a starting point, to check against it. Then tell me in one line where the notes are.`,
    `<noted-live>\n${JSON.stringify({ decisions: noted.decisions, actions: noted.actions })}\n</noted-live>`,
  ]
  const transcript = meeting.transcript ? [] : ['<call-transcript>', ...said(await read($, lines)), '</call-transcript>']
  await submit($, [...lead, ...transcript].join('\n'))
}

async function listen($: EngineInterface, label: string): Promise<void> {
  await update($, listening, () => ({ state: 'starting', detail: '' }))
  await update($, lines, () => [])
  await update($, interim, () => ['', ''])
  await update($, sent, () => 0)
  await update($, answer, () => ({ text: '', pending: false }))
  await update($, notes, () => NO_NOTES)
  note = ''
  voicesFrom = 'call'
  meeting = NO_MEETING
  stopAsked = false
  reference = ''
  notesFrom = 0
  notesAt = 0
  stopNotesTimer()
  const stream = $.process.spawn({ argv: [souffleur($), 'listen', ...(label ? ['--label', label] : [])] })
  child = stream
  let pending = ''
  let failure: string | undefined
  try {
    for await (const { stream: pipe, text } of stream) {
      if (pipe === 'stderr') {
        $.ui.log(text.trimEnd(), { to: 'debug' })
        continue
      }
      pending += text
      let end: number
      while ((end = pending.indexOf('\n')) >= 0) {
        const line = pending.slice(0, end).trim()
        pending = pending.slice(end + 1)
        if (!line) continue
        try {
          failure = (await handle($, JSON.parse(line), label)) ?? failure
        } catch (error) {
          $.ui.log(`souffleur: unreadable line ${line}: ${error}`, { to: 'debug' })
        }
      }
    }
  } catch (error) {
    failure = `could not run souffleur: ${error instanceof Error ? error.message : String(error)}`
  } finally {
    child = undefined
    await update($, listening, () => ({ state: 'off', detail: failure ?? '' }))
    await update($, interim, () => ['', ''])
    await update($, answer, card => ({ ...card, pending: false }))
    $.ui.status(undefined)
    stopNotesTimer()
    if (failure) $.ui.toast(`souffleur: ${failure}`)
    if (stopAsked) await summarise($)
  }
}

async function stop($: EngineInterface): Promise<void> {
  const running = child
  if (!running) return
  try {
    await $.process.run([souffleur($), 'stop'], { timeoutMs: 5000 })
  } catch {
    void running.return({ code: null, signal: null })
    return
  }
  $.clock.after(5000, () => {
    if (child === running) void running.return({ code: null, signal: null })
  })
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'listen',
      description: 'Listen to the call (both sides); Claude answers when you write or press souffleur ask',
      argumentHint: '[what the call is] | stop',
    })
    await $.command.register({ name: 'say', description: 'Ask Claude what to say now, from the live call transcript' })
    return next(e)
  })

  on('command.run', { command: 'say' }, async $ => {
    if ((await read($, listening)).state !== 'listening') return { text: 'Not listening.' }
    ask($)
    return {}
  })

  on('command.run', { command: 'listen' }, async ($, e) => {
    const args = e.args.trim()
    const now = await read($, listening)
    if (args === 'stop') {
      if (now.state === 'off') return { text: 'Not listening.' }
      stopAsked = true
      await stop($)
      return { text: 'Stopped listening.' }
    }
    await $.ui.open({ id: PANE, title: 'Call' })
    follow($)
    if (now.state !== 'off') return { text: 'Already listening. /listen stop ends it.' }

    void listen($, args)
    const model = await $.session.model()
    const tip = /sonnet|haiku/i.test(model) ? '' : ` Answers come faster on Sonnet: /model sonnet.`
    return {
      text: `Listening. Write to me, or press your souffleur ask shortcut, when you need me.${tip}`,
      context: [INSTRUCTIONS],
    }
  })

  on('prompt.submit', async ($, e, next) => {
    if (e.origin.kind === 'task-notification') {
      const now = await read($, listening)
      return next(now.state === 'listening' ? { ...e, context: [...(e.context ?? []), LOOKUP_BACK] } : e)
    }
    if (e.origin.kind !== 'composer' && e.origin.kind !== 'bridge') return next(e)
    const block = await takeTranscript($)
    return next(block ? { ...e, context: [...(e.context ?? []), block] } : e)
  })

  on('turn.complete', async ($, e, next) => {
    if (e.agentId) return next(e)
    const text = e.answer.trim()
    const now = await read($, listening)
    const shows = now.state === 'listening' && !e.isAborted && text && text !== QUIET
    await update($, answer, card => (shows ? { text, pending: false } : { ...card, pending: false }))
    if (shows) follow($)
    return next(e)
  })

  on('session.end', async ($, e, next) => {
    await stop($)
    return next(e)
  })

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Text, Markdown } = $.ui.resolve(e)
    const now = await read($, listening)
    const all = await read($, lines)
    const live = await read($, interim)
    const card = await read($, answer)
    const noted = await read($, notes)
    const header =
      now.state === 'listening' ? `● listening · ${now.detail}` : now.state === 'starting' ? '○ starting…' : `○ not listening${now.detail ? ` · ${now.detail}` : ''}`

    return (
      <Box flexDirection="column">
        <Text dimColor>{header}</Text>
        {turns(all.slice(-SHOWN_LINES)).map(line => (
          <Text bold={line.channel === THEM} dimColor={line.channel === ME}>
            {who(line, SHOWN)}: {line.text}
          </Text>
        ))}
        {[THEM, ME]
          .filter(channel => live[channel])
          .map(channel => (
            <Text italic dimColor>
              {SHOWN[channel]}: {live[channel]}…
            </Text>
          ))}
        {noted.terms.slice(-SHOWN_TERMS).map(term => (
          <Box borderStyle="round" paddingX={1} marginTop={1}>
            <Text>
              <Text bold>{term.term}</Text> · {term.meaning}
            </Text>
          </Box>
        ))}
        {(
          [
            ['Décisions', noted.decisions],
            ['Actions', noted.actions],
          ] as const
        ).map(([title, items]) =>
          items.length ? (
            <Box flexDirection="column" marginTop={1}>
              <Text bold>{title}</Text>
              {items.map(item => (
                <Text>· {item}</Text>
              ))}
            </Box>
          ) : undefined,
        )}
        {(card.text || card.pending) && (
          <Box flexDirection="column" borderStyle="round" paddingX={1} marginTop={1}>
            {card.pending && <Text dimColor>…</Text>}
            {card.text && <Markdown text={card.text} />}
          </Box>
        )}
      </Box>
    )
  })
}
