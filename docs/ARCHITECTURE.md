# Architecture and authority

The DMS widget uses the public PluginComponent API; its popout and standalone Quickshell window share an independent ChatPanel. No web view or Electron. The QML process invokes a minimal standard-library Python adapter using an argument array, not a shell. The adapter constructs only four local reads: configured account names, chat list, messages list for a validated selected chat, and local doctor report.

The adapter passes the global --read-only and --json flags on every call, sets WACLI_READONLY=1, discards unneeded output and never reads session.db or writes wacli.db. No account is chosen until the user deliberately selects named/default mode; discovery is an explicit account-name listing with no archive access. Maximum 50 rows per request, output cap 2 MiB, 6-second process deadline. JSON is validated with duplicate keys and nonfinite numbers rejected. Projected UI data excludes message IDs, media paths, store paths and credential material. Raw CLI diagnostics are replaced with generic local error descriptions. All visible chat content is plain text, never executable markup.

Older-message reads explicitly repeat the selected account/JID filters and carry an opaque bounded cursor in argv, as required by the upstream CLI. Cursor values are held in memory, not shown to users or written into DuxChat logs. No query text is passed to the CLI: the visible filter compares body/author strings of loaded rows only. The panel loads at most five pages, rejects cursor loops and discards all partial pages on failed continuation; identical timestamps are never used as a fallback cursor. Only exact JIDs from the selected chat are displayed. Alias-equivalent rows may be omitted rather than risk mixing identities; support for explicitly verified local alias maps is a future task. The UI releases local in-memory data when the user changes account. Drafts and synthetic confirmation previews are held only in the panel. Every preview binds the current account, exact JID and body; changing selection invalidates it. Confirmation consumes its snapshot before adding one local demo message, with no external process call. The real-send boundary remains entirely absent. It never caches chat content, sends telemetry, runs background sync or manages account credentials. Runtime processes still inherit the user's permissions; this is a narrow application boundary, not a system sandbox.

Sources consulted for interfaces and feature requirements:
- <https://duxlabs.dev/docs/dankmaterialshell/plugin-development/> (DMS public plugin API)
- <https://github.com/openclaw/wacli/tree/v0.31.0> (pinned external CLI contract)
- <https://wacli.sh/accounts.html>, <https://wacli.sh/integrations.html> and <https://wacli.sh/messages.html> (read-only CLI, local archive semantics)
- DankChat 0.6.3 README and manifest (feature inspiration only; no copied implementation or assets).

Original project source is MIT. External tools remain separately licensed.

