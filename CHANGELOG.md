# Changelog

## 0.5.2 — 2026-12-30

- Keyboard Preview hands focus to Edit, never Simulate. Explicit Edit restores the composer and its saved caret; successful local synthetic confirmation restores the empty composer. No new Escape override, remote actions or account changes.
- Add isolated native DMS 2.1.2 review-focus and fallback Escape regression fixtures. Wayland compositor behavior and DMS 2.2.2 remain unqualified.

## 0.5.1 — 2026-12-28

- Keep the entire local draft review and its Edit/Simulate actions reachable in the standard popout and minimum-size window. Long drafts and recipient details scroll in a bounded review view; editing preserves loaded history and draft text. Shorter windows use compact spacing.
- Native DMS 2.1.2 synthetic layout regression uses a fresh isolated display, tests full-draft scrolling and exercises the visible Edit and local simulated confirmation buttons.

## 0.5.0 — 2026-12-28

- Conversations can be browsed with Tab and the arrow keys and opened with Enter or Space. A focus outline distinguishes the highlighted row from the open conversation. Mouse behavior remains unchanged.

## 0.4.0 — 2026-12-27

- Separate native Telegram synthetic provider preview with account and draft isolation; no live Telegram UI.
- Optional independent experimental Telethon reader: explicit live-read mode, private user-selected config, existing session only, expected-account ID check, exact selected-dialog read, bounded results and generic errors.
- No default app IDs, session discovery, automatic credential access, pairing, sync, remote send, receipts or media download; no dependency installed by DuxChat.
- 52 backend tests, including 12 new fake-client and private-config tests; actual native Qt/DMS contract synthetic fixtures pass. No real Telegram session or dependency qualification.

## 0.3.0 — 2026-12-27

- Read-only older-history continuation using upstream opaque cursor, exact selected scope and validity checks; five-page per-conversation memory cap.
- Cursor failure/repetition discards partial history; refresh starts at first page. Legacy stores without migration-supported cursors continue to show their first page.
- Private in-memory body/author filter over loaded rows; no query sent to the process or external service. No full-archive search claim.
- 40 backend tests, fresh native Qt and DMS contract fixture replay; only fake/synthetic messages used.
- Documented real-send contract review: CLI body passed as argv, upstream acceptance is not delivery, upstream reconnect retry exists, ambiguous results require manual reconciliation. No writable interface added.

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

