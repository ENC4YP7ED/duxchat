# Roadmap

Every version needs exact reproducible fixtures, a changelog, and stated coverage limits. Never treat a synthetic result as a live test.

1. Qualify activation inside DMS 2.1.2 and newer version changes. Verify named-account local reads with an explicitly authorized test account only.
2. Cursor pagination and loaded-message filter are implemented in 0.3.0 with a five-page cap, explicit continuation and invalidation. Full retained archive search and incremental changes reconciliation remain open.
3. Separate Telegram demo and optional experimental reader are implemented in 0.4.0 using explicit credentials and expected identity. Dedicated real-account qualification, user-controlled live UI, current server semantics and session lifecycle review remain open; no real Telegram integration is claimed.
4. Add optional local media previews using a controlled destination, MIME checks, size limits and no implicit download.
5. Introduce explicit pairing/sync management as separately scoped user actions; never read session keys or silently move stores.
6. The in-memory draft and exact review flow are implemented in 0.2.0 with synthetic confirmation only. Before real sends, build a reviewed private body-transport boundary (wacli 0.31.0 exposes text through argv), an account-and-target-bound single-use request ID, durable uncertain-result handling without automatic retries, and dedicated test account validation. Replies, edits, deletions and read receipts must have separately explicit approval flows.
7. Accessibility, localization, notifications opt-in, small-screen layout, and documented build/package releases.


## Send transport review (wacli 0.31.0)

The installed CLI and [official send docs](https://wacli.sh/send.html) expose message bodies as a command argument, not stdin or a text-file input. The [sync docs](https://wacli.sh/sync.html) mention a private Unix-socket delegation transport accepting JSON, but do not document a stable send request schema for companion applications; DuxChat does not call it directly.

A future opt-in implementation must warn that message contents and recipient identifiers can be visible in local process arguments and audit logs, even without shell or application logging; prefer upstream support for a private body input first. Named account and exact target must be explicit, confirmation must consume a one-shot approval before dispatch and preserve an unknown outcome without automatic app-level retry. A response acknowledged by WhatsApp is not a recipient delivery receipt. Upstream itself can reconnect and retry specified stale-session failures; DuxChat cannot promise end-to-end exactly-once delivery. On a lost response after dispatch, the operator must inspect the chat or delivery state and explicitly create a new send intent. A local-store warning after accepted send is not a reason to retry.

No actual send adapter is included in this release. All messaging confirmation tests remain synthetic.
