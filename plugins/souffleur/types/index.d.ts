export type Channel = 0 | 1

export type Line = { channel: Channel; text: string; voice?: number; speaker?: number }

export type Listening = { state: 'off' | 'starting' | 'listening'; detail: string }

export type Answer = { text: string; pending: boolean }

export type Term = { term: string; meaning: string }

export type Notes = { terms: Term[]; decisions: string[]; actions: string[] }

declare module 'claude-code' {
  interface PluginState {
    souffleur: {
      listening: Listening
      lines: Line[]
      interim: [string, string]
      sent: number
      answer: Answer
      notes: Notes
    }
  }
}
