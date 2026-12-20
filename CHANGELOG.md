# Changelog

All notable changes to MemoryPalace. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

## [2.0.0] - 2026-12-20

### Added

- One-line installer for macOS and Linux (Homebrew, apt or dnf) that sets up the prerequisites, Claude Code, plugins and skills, the Obsidian vault with its four plugins, and, if you agree, the status line and zsh terminal.
- Core and full profiles for plugins and skills, read from `skills/memory-palace/manifest/`.
- `doctor.sh` to check every part and list the steps only you can do; `uninstall.sh` to undo what the installer recorded.
- Safe re-runs, backups of every replaced file, and `--dry-run`.
- A midnight-palace banner when the installer starts in a colour terminal, and one plain line anywhere else. Set `MP_BANNER=off` to hide it.
- Maintainer tools: `capture.sh` rebuilds the full profile from a working machine, and `scan.sh` checks files and history for personal data.
- CI on Ubuntu, Fedora and macOS, with end-to-end installs on all three.
- Brand, one-page website, install demo, security policy, code of conduct, and issue and pull request templates.

### Changed

- MemoryPalace is now a Claude Code plugin and skill that runs the installer, instead of instructions Claude followed step by step.

## [1.0.0] - 2026-12-19

### Added

- A Claude Code skill with step-by-step instructions to set up an Obsidian second-brain vault wired for Claude Code, a power-user guide and a shell setup.
