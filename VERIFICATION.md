# Verification receipts — 0.5.2 preview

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

## 0.5.1 preview: compact draft review

Reproduced against exact public 0.5.0 using installed DMS 2.1.2 PluginService and Quickshell 0.3.2, with a synthetic demo in a private Xvfb display inside Bubblewrap. Baseline failed 3 of 4 geometry states: 700×540 preview placed Edit/Simulate at y566–601; at the standalone window's 600×440 minimum, compose collapsed its message viewport and preview extended the footer to y632. Candidate keeps the 700×540 review controls at y446–481; 600×440 compose history has 65px of viewport and review controls sit at y367–396. The 34-line draft scrolls from the top to the full extent; the controls remain inside the panel as it scrolls. Real private Xvfb clicks Edit (preserves the draft, recipient and two loaded synthetic messages) and Simulate send (one synthetic row, duplicate confirmation rejected). All 52 prior Python tests, both QML suites and the keyboard/mouse test passed. The optional native-layout test only copies the known plugin files into a clean isolated fixture, mounts them read-only and uses separate XDG directories, no host runtime/home/devices or network. No production DMS installation or live messaging/account qualification.

## 0.5.2 focus-fix source candidate

The same ChatPanel.qml SHA-256 09a27aa00459ee5f186b8f977eaab0b05cd9126e5b2c5fbd72f444be42826bc3 passed the native DMS 2.1.2 review sequence (ten ordered markers, 41 thermal samples, peak 62 C) and genuine PluginPopout fallback Escape sequence (six ordered markers, 33 samples, peak 53 C). Explicit Preview/Edit/caret restoration, one deliberate synthetic confirmation and duplicate rejection were verified. Two fallback Escape closures preserved draft and two original synthetic rows with zero sends; reopening selected the native wrapper, not Simulate. The fixture controls outside focus and visibility, not Wayland layer-shell compositor behavior; no compositor-level close animation/grab/restoration claim. No DMS 2.2.2, live shell, real messaging/account or network qualification.

Release-stage replay of the exact 0.5.2 runtime bytes: 52/52 Python tests, Qt offscreen panel, DMS widget contract, native review focus and native fallback Escape all passed (81 thermal samples, peak 57 C). Existing keyboard-navigation and actual native DMS compact layout/click regression also passed (44 samples, peak 57 C), including minimum 600×440 review scroll and exact one local simulated confirmation. Both public fixture runners were replayed after removing the host-specific home path from their namespace checks (71 samples, peak 56 C). All isolated transient units stopped; no real messages, credentials, production shell changes or network access. No assertion of live Wayland compositor behavior or DMS 2.2.2 compatibility is made.
