# DuxChat 0.5.2

A native, independently written Dux Modular Shell (DMS) add-on for browsing a local WhatsApp archive, with an independent optional Telegram preview. DuxChat is a new implementation inspired by the feature goals of DankChat; it is not a fork, does not reuse its implementation, and is not affiliated with it, Dux Labs or WhatsApp.

**Development preview:** read-only conversations, retained messages with bounded older-page loads and a local filter, explicit account discovery and status, local draft preview and synthetic sending, plus a separate Telegram demo and optional experimental reader. There is no pairing, remote messaging, background sync, read-receipt transmission, media download, live Telegram UI or automatic migration in this release.

## Install on DMS 2.1.2

Requirements: DMS 2.0+ (2.1.2 interface reviewed), Quickshell (0.3.2 tested), Python 3 (standard library only), and the upstream wacli 0.31.0 CLI on your PATH. Qt Quick Controls and Window are required by the UI. Verify the official wacli release before installation: <https://github.com/openclaw/wacli/releases/tag/v0.31.0>.

From the extracted release, make a **new** plugin folder; don't overwrite DankChat or an existing DuxChat checkout:

```sh
# The usual DMS 2.x plugin location. Confirm yours in Settings → Plugins.
dest="${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins/duxChat"
test ! -e "$dest" || { echo "Destination already exists; stop"; exit 1; }
mkdir -p "$(dirname "$dest")"
mkdir "$dest"
cp -R plugin.json BarWidget.qml backend ui "$dest/"
```

Open DMS Settings → Plugins, rescan, and enable DuxChat. Add its widget to the bar. On DMS 2.1.2 the documented IPC equivalent for discovery and activation is:

```sh
dms ipc call plugin-scan scan
# Wait for discovery, then inspect status before enabling.
dms ipc call plugin-scan status duxChat
dms ipc call plugins enable duxChat
dms ipc call plugins status duxChat
```

The native Dux forum icon opens a popout. Right-click opens the independent regular window. You can also launch the window without enabling a plugin:

```sh
qs --no-duplicate --path "$dest/ui/shell.qml"
```

Start with **Demo** (synthetic conversations; no local store opened). To view an archive, click Accounts to discover configured names, select a name and click Load. You can also enter a name manually, or explicitly select Default. Account discovery itself does not open a chat archive. DuxChat never selects an account on startup. With the keyboard, Tab to Conversations and use Up/Down to move its focus outline without changing the open chat. Press Enter or Space to open the focused conversation, or Tab again to leave the list. In a conversation, Older retrieves the previous page when wacli supplies a cursor, up to 5 pages (250 rows before filtering). If a continuation fails or repeats, partial history is discarded and Refresh restarts from the first page. Existing read-only stores without cursor support still show their first page. The filter searches only the messages currently loaded into memory, by visible body and author; it does not search the whole archive or put query text in a process argument. It does not configure or manage the account or launch wacli's sync process. Drafts are held in memory; Preview temporarily replaces the history and composer with one scrollable account, recipient and full draft review. Edit returns to the unchanged draft and loaded history. Demo mode allows one local simulated confirmation; real accounts cannot send from this release. Changing accounts or chats discards drafts; no draft or simulation is saved. Pairing and sync are managed separately by the user with upstream wacli; no need to change existing account settings.

## Telegram preview

Click **Telegram demo** for a separate, entirely synthetic provider preview; no account or dependency is needed. The optional CLI reader is separately documented in [Telegram preview](docs/TELEGRAM.md). It requires a deliberately selected private user-provided configuration and explicit live-read consent. Only fake-client fixtures have been verified; real Telegram UI access is not enabled. No credentials or dependencies are bundled.

## Why this differs from the old addon

DuxChat has no Python virtual environment, Telethon or QR library requirement. It uses wacli's current global read-only flag rather than an older command-specific flag. It never uses the removed sync refresh/allow-private options. Account choice, chat selection and status reads are explicit, have time/size limits, and share no persistent state with other clients.

## Verify

```sh
sh verify.sh
sh verify.sh --ui
# Optional Linux keyboard and mouse regression (requires Xvfb, xauth, xdotool, and the Qt xcb plugin):
sh tests/keyboard-navigation.sh
# Optional installed DMS 2.1.2 native layout regression (Linux, Bubblewrap + Xvfb + xdotool):
bash tests/native-layout.sh
```

The optional Qt offscreen suite includes a DMS widget contract test double (not a running DMS shell), and drives the native panel from its blank initial state through synthetic chat and message reads, then clears the data. The adapter tests include argument rejection, bounded subprocess output, timeouts, JSON parsing, deleted/cross-account message exclusion, text rendering and redaction. No data from a real account is included.

See [verification](VERIFICATION.md), [roadmap](docs/ROADMAP.md), [architecture](docs/ARCHITECTURE.md) and [changelog](CHANGELOG.md). Use only accounts you own or are authorized to access.

## License

MIT for the independently authored code and documentation, see [LICENSE](LICENSE). DMS, Quickshell and wacli are external dependencies and retain their own licenses. DankChat is credited as feature inspiration only; no source or assets are copied. Built by Olivia.


### Native review keyboard regression

Optional isolated DMS 2.1.2 fixtures: `bash tests/native-focus/run-focus.sh` and `bash tests/native-close/run-focus.sh`. They use a disposable offline Bubblewrap/Xvfb environment with the installed runtime source mounted read-only. The close fixture instantiates the genuine native PluginPopout content wrapper with no screen; it tests fallback Escape cancellation, not compositor-level layer-shell focus or animation. DMS 2.2.2 has not been qualified.
