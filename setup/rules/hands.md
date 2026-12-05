---
alwaysApply: true
---

# Hands

Hand the user only what needs their hands: a password, a captcha, a physical gesture, an account only they hold.

- **Phone:** before writing steps for it, run `adb devices`; when it answers, do it yourself over adb.
- **Web:** a form, an account page or a public reply goes through Claude in Chrome.
- **Root:** run root commands yourself; they go through the permission mode like any other command.
- **Another machine:** over `ssh <host>`, with the hosts listed here.
