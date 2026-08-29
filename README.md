<div align="center">

# 🎚️ Throttle

**Your Claude and Codex usage — live, in your menu bar, with none of the guessing.**

[![Platform](https://img.shields.io/badge/platform-macOS%2011%2B-black?style=flat-square&logo=apple&logoColor=white)](#install)
[![Universal](https://img.shields.io/badge/binary-Apple%20Silicon%20%2B%20Intel-black?style=flat-square)](#install)
[![Swift](https://img.shields.io/badge/Swift-5.9-F05138?style=flat-square&logo=swift&logoColor=white)](Package.swift)
[![License](https://img.shields.io/badge/license-MIT-green?style=flat-square)](#license)

<img src="docs/screenshot.png" alt="Throttle's detail panel showing real Claude and Codex usage" width="720">

</div>

## Why

You're paying for a Max plan, or juggling Claude Code + Codex CLI on the same machine, and you keep finding out you're rate-limited *after* you hit send. Throttle puts the real numbers where you already look — the menu bar — and keeps them there.

- **Real, or nothing.** Claude's numbers come straight from Anthropic's own account API — the same one `/usage` uses — including your actual plan (`Max 20x`, `Pro`, etc). Codex's numbers come straight from OpenAI's API. When a live number can't be fetched, Throttle shows a plain "—" until the next poll. It never estimates, never guesses, never dresses a guess up as a percent.
- **Always one glance away.** The menu bar shows each Claude account's live session % right in the bar; clicking it opens a detail panel with session + weekly bars, reset times, and your plan.
- **Get warned before you hit the wall.** An optional notification fires the moment any window crosses 90% used.
- **Actually looks like something you'd want open.** Real Claude/OpenAI marks, status-colored numbers (green → amber → red), no other app's UI kit bolted on.

## Install

One command, works on Apple Silicon and Intel — from this folder:

```bash
./install.sh
```

That builds a universal binary, drops `Throttle.app` into `/Applications`, and launches it. No Xcode project to open, no signing certificate to buy — just the free Xcode Command Line Tools (`xcode-select --install` if you don't have them).

Look for the gauge icon in your menu bar. Click it, tap the gear, and flip on **Launch at login** so it's just always there from now on.

<details>
<summary>Prefer to build it yourself?</summary>

```bash
./build-app.sh          # universal release build → Throttle.app in this folder
open Throttle.app        # try it without installing anywhere
```

Or for local iteration:

```bash
swift build
.build/debug/Throttle    # runs in place, menu bar only, no Dock icon
```
</details>

## What it shows

| | Session window | Weekly window | Plan | Source |
|---|---|---|---|---|
| **Claude** | ✅ live | ✅ live | ✅ (`Max 20x`, `Pro`, …) | Anthropic's account API |
| **Codex** | ✅ live | ⚠️ when OpenAI exposes it for your plan | ✅ | OpenAI's API, via Codex CLI's local logs |

Numbers and bars are colored by how close you are to the limit — green under 50%, amber under 80%, red above — not by which tool it is, so a glance tells you what actually needs attention.

## Features

- 🟢 **Live usage** for every signed-in Claude account and for Codex, in the menu bar and a detail panel
- 🔔 **Threshold notifications** — get pinged once a window crosses 90%, not after
- 🚀 **Launch at login**, toggled in-app (no manual Login Items fiddling)
- 🖥️ **Universal binary** — one build, runs native on Apple Silicon and Intel
- 🔒 **Local-first** — talks only to Anthropic's and OpenAI's own APIs with credentials already on your machine; nothing else sees your data

## How the numbers work

- **Claude** — calls `api.anthropic.com/api/oauth/usage`, the same endpoint Claude Code's own `/usage` and `/status` commands use, authenticated with the OAuth token Claude Code already saved when you ran `claude login` (read from `~/.claude/.credentials.json`, or the macOS Keychain item `Claude Code-credentials` on newer installs). If that call fails — rate limit, network, signed out — the account simply shows as unavailable ("—") until the next poll. There is no estimated fallback: a number in Throttle is always the real one.
- **Extra Claude accounts** — Throttle can watch more than one Anthropic account at once. Besides the main `claude login` account, it looks for two optional OAuth tokens in the environment variables `CLAUDE_DELEGATE_OAUTH_TOKEN` and `CLAUDE_C_OAUTH_TOKEN` — checked in the process environment first, then in `~/.config/dabo/secrets.env`, because apps launched from `/Applications` never see your shell environment. Each configured account gets its own menu bar percent; accounts without a token simply don't appear there. The accounts are polled one at a time with a short gap, because the usage endpoint rate-limits concurrent bursts from one IP.
- **Codex** — reads the most recently modified `~/.codex/sessions/**/rollout-*.jsonl` and takes the real `rate_limits.primary.used_percent` (and `resets_at`) that OpenAI's API already returns into Codex CLI's own logs. No estimation.

Brand marks (`Sources/Throttle/Resources/Brand/*.png`) are the real Claude/OpenAI glyphs, sourced from [lobehub/lobe-icons](https://github.com/lobehub/lobe-icons) (MIT licensed) — an icon set built specifically for representing AI providers in third-party UI like this.

## Project layout

```
Sources/Throttle/
  main.swift                 NSStatusItem + tinted menu bar title
  LaunchAtLogin.swift         SMAppService wrapper
  UsageNotifier.swift         90%-threshold local notifications
  SelectionModel.swift        which tool the detail panel is showing
  DetailPanelWindow.swift     custom NSPanel (not NSPopover — see source comments for why)
  UsageStore.swift            polls the engines every 60s, publishes to the UI
  Engine/
    ClaudeOAuthEngine.swift    real usage + plan from Anthropic's account API
    CodexUsageEngine.swift     real rate-limit % from OpenAI's API via local logs
    SecretsEnv.swift           reads optional extra-account tokens
  UI/
    ContentView.swift          detail panel: tab row + session/weekly bars
    SettingsView.swift          login/notification toggles
    StatusColor.swift           green → amber → red thresholds
    BrandMark.swift             loads the real provider marks
    BarRow.swift
  Resources/Brand/            claude.png / openai.png
build-app.sh                 universal (arm64 + x86_64) release build, ad-hoc signed
install.sh                   build + install to /Applications + launch
```

## Privacy

Throttle reads local files Claude Code and Codex CLI already wrote to your disk, and makes requests only to `api.anthropic.com` and OpenAI's API using tokens those tools already stored. It doesn't run its own server, doesn't phone home, and doesn't share anything with a third party. It's not affiliated with Anthropic or OpenAI.

## License

MIT — see [LICENSE](LICENSE). Not affiliated with Anthropic or OpenAI; provider names and marks belong to their respective owners.
