---
name: whatsapp
description: Who's who, each group's tone, and starting the bridge the WhatsApp tools need. Use before reading, drafting or sending any WhatsApp message.
---

When the user keeps notes on their contacts and groups (who's who, the tone per circle), read them before using the WhatsApp tools, and follow them.

The tools need the bridge on `:8080`, which is off until you start it: run `systemctl --user start whatsapp-bridge` before the first WhatsApp tool call. It is a no-op when the bridge already runs.

Messages that arrived while the bridge was off sync in over the first seconds after it starts: wait for `journalctl --user -u whatsapp-bridge` to settle before reading.

If the journal shows a QR code, the session was logged out: ask the user to scan it from WhatsApp on the phone (Linked devices).
