# Changelog

## 0.2.0 — 2026-12-27

- Explicit named account discovery with a read-only wacli accounts list; only names and configured default marker are shown, never paths.
- Native account picker does not automatically open an archive; user selects and loads.
- Temporary plain-text drafts and exact account/chat/body review. Synthetic demo confirmation can add a local message once; subsequent confirmation, changed selection and all non-demo sends are rejected.
- No new writable wacli operations. Real sending remains deferred pending private message transport, uncertain-result handling and separately authorized end-to-end testing.
- 33 backend tests, native Qt/offscreen behavior and DMS contract fixture verified; actual account discovery tested only with a synthetic configuration on the installed wacli 0.31.0.

## 0.1.1 — 2026-12-27

- Use the native Dux forum icon for horizontal and vertical bar pills.
- Verify both icon names in the isolated widget contract; no account or messaging behavior changes.

## 0.1.0 — 2026-12-27

- Independently authored DMS widget with a native QML popout and standalone regular window.
- Explicit named/default account choice, synthetic preview, local chat list, retained messages and local status.
- Fixed allowlist via wacli global read-only JSON flags; strict identity/argument validation; bounded output and timeout; no session DB access, payload logs, automation or writes.
- Tests for adapter boundaries, subprocess execution, synthetic UI and isolated empty-store wacli compatibility.
- Preview only: no Telegram, pairing, sync control, sends, receipts, download, search or pagination. Actual live plugin activation and real accounts are not tested as part of this source-only release.

