# Roadmap

Every version needs exact reproducible fixtures, a changelog, and stated coverage limits. Never treat a synthetic result as a live test.

1. Qualify activation inside DMS 2.1.2 and newer version changes. Verify named-account local reads with an explicitly authorized test account only.
2. Add cursor pagination and local search with account isolation, expiration handling, incremental changes reconciliation, and no hidden network access.
3. Add a separately authorized Telegram local adapter with a dedicated application identity and explicit credential handling. Preserve per-account isolation and privacy controls.
4. Add optional local media previews using a controlled destination, MIME checks, size limits and no implicit download.
5. Introduce explicit pairing/sync management as separately scoped user actions; never read session keys or silently move stores.
6. The in-memory draft and exact review flow are implemented in 0.2.0 with synthetic confirmation only. Before real sends, build a reviewed private body-transport boundary (wacli 0.31.0 exposes text through argv), an account-and-target-bound single-use request ID, durable uncertain-result handling without automatic retries, and dedicated test account validation. Replies, edits, deletions and read receipts must have separately explicit approval flows.
7. Accessibility, localization, notifications opt-in, small-screen layout, and documented build/package releases.

