# WhatsApp

Read and send WhatsApp messages from Claude Code.

```
claude plugin install whatsapp --marketplace ilyasturki/afterburner
```

It wraps [verygoodplugins/whatsapp-mcp](https://github.com/verygoodplugins/whatsapp-mcp), which you build yourself. The plugin expects two things from it:

- `whatsapp-mcp` on your `PATH`: the MCP server.
- A systemd user service named `whatsapp-bridge` running its bridge, left stopped. The skill starts it when a session first needs WhatsApp, so nothing runs the rest of the time.

The first start prints a QR code in `journalctl --user -u whatsapp-bridge`: scan it from WhatsApp on your phone (Linked devices).
