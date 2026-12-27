# Optional Telegram preview

DMS includes a **Telegram demo** button with synthetic chats, text messages and status. It needs no optional dependency, credential, session or network. Switching providers clears the previous conversation, draft and named-account list.

A separate, experimental CLI reader follows the documented [Telethon 1.45 client API](https://docs.telethon.dev/en/stable/modules/client.html) and [session API](https://docs.telethon.dev/en/stable/concepts/sessions.html). Only fake-client fixtures have been tested. There has been no real account qualification, dependency installation or network access in this project verification. Live Telegram UI access is not available in this release.

## Optional user-managed preparation

Only use your own authorized account. Review Telethon and its dependencies before installing them. If you choose to try the experimental CLI, create a dedicated virtual environment outside this source tree and install the optional pinned package yourself:

    python3 -m venv "$HOME/.local/share/duxchat-telegram/venv"
    "$HOME/.local/share/duxchat-telegram/venv/bin/python" -m pip install -r requirements-telegram.txt

DuxChat does not install dependencies, create sessions, prompt for phone numbers or codes, or acquire application credentials. Use the official Telegram developer portal and Telethon documentation for your own separately authorized application and dedicated session. A StringSession is a powerful reusable login credential, even though DuxChat exposes only a narrow read interface. Anyone holding it can potentially use the account. Never send it in chat, paste it into source code, commit it, store it in a shared folder or share it with another process. Use a private local file outside your repository and revoke the dedicated device session through the official Telegram client when no longer needed.

The CLI expects an explicitly selected owner-only regular JSON file, mode 0600, with precisely these fields:

- api_id: your own application's integer identifier.
- api_hash: your own application's private hash.
- session: the already authorized dedicated StringSession supplied by you locally.
- expected_user_id: the positive Telegram user ID belonging to the intended account.

No defaults, path scanning, environment credential fallback, symlink, hardlink or broad permissions are accepted. Contents are never returned by DuxChat or placed on the command line. The selected file path can be visible in process arguments. Keep the config folder private too. Do not copy or reuse a credential from DankChat.

## Explicit commands

Offline synthetic examples:

    python3 backend/telegram_reader.py chats --demo
    python3 backend/telegram_reader.py messages --demo --peer 123456789

The optional live mode intentionally requires both the explicit live-read flag and the selected private configuration for every invocation. It authenticates an existing session without login, validates the configured identity, then reads at most 50 dialogs or 50 messages from one exact dialog in the current bounded list. It does not silently look up a contact, send, mark read, download media or maintain a background connection.

Use private local terminal output only and keep the real configuration outside the repository. Server reads can expose linked-device/network activity to Telegram. This is not an offline archive, a platform-level read-only permission, an anonymity feature or a security sandbox. No guarantee about Telegram's own session state or activity is made. The CLI disables automatic updates and retries at the documented client configuration layer and requests disconnect after each operation. Telegram or network failures remain possible; no independent live compatibility claim is made.

Use the same dedicated session on one process at a time. Never use an existing session shared with another client. Do not enable this preview against a sensitive account until independent qualification is complete.
