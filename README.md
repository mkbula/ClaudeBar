<div align="center">

<img width="248" height="248" alt="claudebar" src="https://github.com/user-attachments/assets/0ed328aa-78b8-4770-a119-491e2649084c" />

### ClaudeBar

Menu-bar status for Claude Code sessions, on macOS.

![Swift](https://img.shields.io/badge/Swift-FA7343?style=for-the-badge&logo=swift&logoColor=white)
![Xcode](https://img.shields.io/badge/Xcode-007ACC?style=for-the-badge&logo=Xcode&logoColor=white)
![macOS](https://img.shields.io/badge/mac%20os-000000?style=for-the-badge&logo=apple&logoColor=white)

</div>

https://github.com/user-attachments/assets/89fd9e54-1f9c-4309-8677-fa713e9aa8e5

## Install

- **Signed DMG ($2.99)** — [buy via Creem](https://www.creem.io/payment/prod_2JN9Y60CfCZzdKgrFSFTbI). Auto-updates via Sparkle.
- **Build from source (free)** — see [Build](#build).

## What it does

ClaudeBar runs a small loopback HTTP server and registers itself as a hook in `~/.claude/settings.json`. As Claude Code fires each hook event (`SessionStart`, `PreToolUse`, `Stop`, …) the events are forwarded to the menu-bar app, which renders:

- **Live activity** — `Thinking…`, `Reading <file>`, `Editing <file>`, `Running <cmd>`, `Searching`, `Fetching`, `Delegating <agent>`, …
- **Task list** — the current `TodoWrite` plan with per-item progress
- **Session info** — active model and rolling context-token total, parsed from the transcript file
- **Per-event opt-in** — pick which hook events ClaudeBar listens for during onboarding

All traffic is local (`127.0.0.1`); the app makes no outbound network calls except Sparkle update checks.

## Requirements

- macOS 26 or later
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) installed locally

## Build

```bash
brew install xcodegen
xcodegen generate
open ClaudeBar.xcodeproj
# ⌘R in Xcode
```

Headless Debug build + SwiftLint check:

```bash
./tests/check.sh
```

## Tech stack

Swift 6, SwiftUI + AppKit, `Network.framework`, [Sparkle 2](https://sparkle-project.org)

## License

GPL-3.0
