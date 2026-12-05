import type { Register } from 'claude-code'

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'copy-session-id',
      description: "Copy this session's ID to the clipboard",
      immediate: true,
    })
    return next(e)
  })

  on('command.run', { command: 'copy-session-id' }, async $ => {
    const id = await $.session.id()
    const copied = await $.ui.copy({ text: id })
    $.ui.toast(copied.isCopied ? `Copied ${id}` : `Not copied (${copied.reason}): ${id}`)
    return {}
  })
}
