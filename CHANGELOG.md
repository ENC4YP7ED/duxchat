# Changelog

## 0.1.1 — 2026-12-27

- Use the native Dux forum icon for horizontal and vertical bar pills.
- Verify both icon names in the isolated widget contract; no account or messaging behavior changes.

## 0.1.0 — 2026-12-27

- Independently authored DMS widget with a native QML popout and standalone regular window.
- Explicit named/default account choice, synthetic preview, local chat list, retained messages and local status.
- Fixed allowlist via wacli global read-only JSON flags; strict identity/argument validation; bounded output and timeout; no session DB access, payload logs, automation or writes.
- Tests for adapter boundaries, subprocess execution, synthetic UI and isolated empty-store wacli compatibility.
- Preview only: no Telegram, pairing, sync control, sends, receipts, download, search or pagination. Actual live plugin activation and real accounts are not tested as part of this source-only release.

