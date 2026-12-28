# Verification receipts — 0.5.0 preview

## Prior 0.4.0 preview baseline

Environment: Linux x86-64, DMS 2.1.2, Quickshell 0.3.2, wacli 0.31.0, Python 3.

- 52 Python tests passed: argument allowlist, explicit account choice, invalid identity/flags, shape validation, duplicate keys and response errors, redacted projection, cross-chat/tombstone omission, output/time limits, actual fake executable and local CLI entry point.
- Native Quickshell Qt offscreen panel test passed: blank startup; actual Python process receives synthetic chat list; selected demo conversation reads two newest messages and one earlier page; exact in-memory filter matches the expected older row; repeated cursor discards partial history; explicit synthetic account discovery leaves no archive loaded; one confirmed synthetic draft appends exactly once; duplicate/cross-target and non-demo confirmation rejected; prior archive state clears; separate Telegram demo opens two synthetic chats, reads fixture messages, and cannot compose or leak WhatsApp account names.
- Synthetic DMS-contract QML harness passed: actual native forum icon in both horizontal and vertical bar pill objects, popout, plugin-relative adapter path and synthetic read. This uses a purpose-built test double for the DMS host; it is not live activation.
- Standalone regular-window config loaded in Qt offscreen; no real desktop input or live session used.
- Twelve Telegram adapter tests exercise only fake clients and temporary fake configuration, including private file and link rejection, exact expected identity and peer, missing session refusal, no write APIs, generic errors, and documented constructor flags through a fake module. Telethon was not installed/imported live and no account/network was used.
- Installed wacli 0.31.0 messages list help and official message documentation confirmed cursor flags and scope behavior. Fake CLI verifies exact scoped pagination; no real chat rows queried.
- Actual installed wacli 0.31.0 read-only account listing succeeded with two synthetic names and relative paths in a separately created temporary configuration; no generated files were found. Fake CLI tests verify exact flags and private path redaction.
- Prior 0.1.0 verification: actual installed wacli 0.31.0 global --read-only option and command help verified; isolated empty HOME/status returned unlinked/archive unavailable; isolated chats request failed closed, zero files created. No real user store opened.
- Official DMS PluginComponent popout/launch hooks, Theme.surfaceText, getPluginPath and plugin-scan IPC were checked against installed DMS 2.1.2. Live DMS activation, real linked account reads and network connectivity are **not verified** here.
- No account mutation, real send/auth/sync, network messaging, real personal data, compiled objects, or dependency bundling. Only independent authored source and synthetic QA are distributed.

Reproduce with `sh verify.sh --ui` in a disposable extracted workspace. Real account qualification needs explicit selection by the user.


## 0.1.1 icon-only update

Re-ran all backend and optional UI checks after replacing both pills with the native Dux forum icon. The isolated widget test checks the icon name in both orientations; 26/26 backend tests and both QML harnesses passed. Live activation was separately verified by the installation check; no account data accessed. The 0.2.0 candidate retains that change.

## 0.5.0 preview: keyboard conversation navigation

On the public 0.4.0 preview, Tab from Refresh skipped Conversations (the keyboard fixture reached READY, then failed waiting for LIST). The same native Quickshell fixture with the candidate reached the list, moved the focus to the second row without opening it, opened it with Return, moved back without changing the open chat, opened the first row with Space, and tabbed out. A real mouse click then reopened the second row. Both opens used only the synthetic demo adapter on an isolated Xvfb display. The pre-existing 52 backend tests, offscreen panel checks, and DMS contract fixture also passed. Running-shell activation, real accounts and screen-reader testing are outside this result.
