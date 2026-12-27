# Verification receipt — 0.3.0 preview

Environment: Linux x86-64, DMS 2.1.2, Quickshell 0.3.2, wacli 0.31.0, Python 3.

- 40 Python tests passed: argument allowlist, explicit account choice, invalid identity/flags, shape validation, duplicate keys and response errors, redacted projection, cross-chat/tombstone omission, output/time limits, actual fake executable and local CLI entry point.
- Native Quickshell Qt offscreen panel test passed: blank startup; actual Python process receives synthetic chat list; selected demo conversation reads two newest messages and one earlier page; exact in-memory filter matches the expected older row; repeated cursor discards partial history; explicit synthetic account discovery leaves no archive loaded; one confirmed synthetic draft appends exactly once; duplicate/cross-target and non-demo confirmation rejected; prior archive state clears.
- Synthetic DMS-contract QML harness passed: actual native forum icon in both horizontal and vertical bar pill objects, popout, plugin-relative adapter path and synthetic read. This uses a purpose-built test double for the DMS host; it is not live activation.
- Standalone regular-window config loaded in Qt offscreen; no real desktop input or live session used.
- Installed wacli 0.31.0 messages list help and official message documentation confirmed cursor flags and scope behavior. Fake CLI verifies exact scoped pagination; no real chat rows queried.
- Actual installed wacli 0.31.0 read-only account listing succeeded with two synthetic names and relative paths in a separately created temporary configuration; no generated files were found. Fake CLI tests verify exact flags and private path redaction.
- Prior 0.1.0 verification: actual installed wacli 0.31.0 global --read-only option and command help verified; isolated empty HOME/status returned unlinked/archive unavailable; isolated chats request failed closed, zero files created. No real user store opened.
- Official DMS PluginComponent popout/launch hooks, Theme.surfaceText, getPluginPath and plugin-scan IPC were checked against installed DMS 2.1.2. Live DMS activation, real linked account reads and network connectivity are **not verified** here.
- No account mutation, real send/auth/sync, network messaging, real personal data, compiled objects, or dependency bundling. Only independent authored source and synthetic QA are distributed.

Reproduce with `sh verify.sh --ui` in a disposable extracted workspace. Real account qualification needs explicit selection by the user.


## 0.1.1 icon-only update

Re-ran all backend and optional UI checks after replacing both pills with the native Dux forum icon. The isolated widget test checks the icon name in both orientations; 26/26 backend tests and both QML harnesses passed. Live activation was separately verified by the installation check; no account data accessed. The 0.2.0 candidate retains that change.
