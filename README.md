## Local 0.16.0-RC7 — guild performance (unpublished)

Native original-client guild membership checks replace detailed roster walks for boolean questions. Shared Whisper library minor3 keeps group/friend paths and local-realm guards; no new mandatory addon dependency. Rank, level and note authorization paths retain their existing checks. Native startup/FPS/disconnect acceptance remains separate.

<div align="center">

# Mortoize's GuildDKP

[![CI](https://github.com/mortoize/GuildDKP-WOTLK/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/mortoize/GuildDKP-WOTLK/actions/workflows/ci.yml) [![RC release](https://img.shields.io/github/v/release/mortoize/GuildDKP-WOTLK?include_prereleases&sort=semver&label=release&style=flat)](https://github.com/mortoize/GuildDKP-WOTLK/releases) [![Original WoW 3.3.5a](https://img.shields.io/badge/WoW-3.3.5a-d7b56d?style=flat)](#install-and-update) [![Ten languages](https://img.shields.io/badge/languages-10-76b8e7?style=flat)](#documentation-and-languages)

[![GitHub issues](https://img.shields.io/github/issues/mortoize/GuildDKP-WOTLK?style=flat)](https://github.com/mortoize/GuildDKP-WOTLK/issues) [![Buy Me a Coffee](https://img.shields.io/badge/Buy_Me_a_Coffee-support-ffdd00?style=flat&logo=buymeacoffee&logoColor=000)](https://buymeacoffee.com/mortoize)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/branding/logo-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/branding/logo-light.png">
  <img src="docs/branding/logo-light.png" alt="Mortoize&#x27;s GuildDKP logo" width="720">
</picture>

**Manage raid rewards, bidding, reservations and loot accounting through explicit organizer controls.**

[Download RC](https://github.com/mortoize/GuildDKP-WOTLK/releases/download/v0.16.0-RC5/GuildDKP-WOTLK-0.16.0-RC5.zip) · [Documentation](docs/README.md) · [Report an issue](https://github.com/mortoize/GuildDKP-WOTLK/issues) · [Support development](https://buymeacoffee.com/mortoize)

[Features](#features) · [Quick start](#quick-start) · [Install](#install-and-update) · [Languages](#documentation-and-languages) · [Help](#help-and-support)

</div>

## Features

- Use separate organizer, bidder and Loot Master workflows.
- Manage MAX/STEP bidding, reservations and wishlist entries.
- Review raid rewards, consumables and loot-delivery records.
- Share supported profiles and keep maintenance/recovery controls available.
- Explore workflows in simulation before performing real guild operations.

## Quick start

1. Open `/mgdkp` and review the role and permission settings.
2. Start with the documented simulation/test view.
3. Configure the real ledger and auction rules before organizing a raid.

## Install and update

**Original World of Warcraft 3.3.5a · build 12340 · Interface 30300 · Lua 5.1.**

<!-- installer-download:start -->
**Download the installable ZIP:** [GuildDKP-WOTLK-0.16.0-RC5.zip](https://github.com/mortoize/GuildDKP-WOTLK/releases/download/v0.16.0-RC5/GuildDKP-WOTLK-0.16.0-RC5.zip)

Current version: **0.16.0-RC5** — RC prerelease. [Release notes and SHA256 checksums](https://github.com/mortoize/GuildDKP-WOTLK/releases/tag/v0.16.0-RC5). Use this installer; GitHub's automatic **Source code (zip)** archive is the development checkout.
<!-- installer-download:end -->

Close WoW completely, extract every addon folder from the ZIP directly into `Interface/AddOns`, enable the addon and its dependencies, then restart the entire client. Keep your own WTF/SavedVariables when updating.

Required dependencies: **ElvUI, ElvUI_GearLens**. Install their matching original-WotLK versions separately.

<details>
<summary>Included addon folders</summary>

- `ElvUI_GuildDKP`

</details>

## Documentation and languages

[English](docs/enUS/README.md) · [Magyar](docs/huHU/README.md) · [Deutsch](docs/deDE/README.md) · [Français](docs/frFR/README.md) · [Español (España)](docs/esES/README.md) · [Español (Latinoamérica)](docs/esMX/README.md) · [Русский](docs/ruRU/README.md) · [한국어](docs/koKR/README.md) · [简体中文](docs/zhCN/README.md) · [繁體中文](docs/zhTW/README.md)

Read the [complete manual index](docs/README.md) for settings, examples and troubleshooting. Fresh installations follow the original client language; enGB uses enUS. A manual selection is saved. Hungarian keeps English WoW names and terminology. Additional language catalogs include machine translation; native-speaker review is welcome. CJK/Hangul content requires suitable in-game font coverage.

Open `/ec` → this addon → **Help** for the menu-based guide, language selector and search. The guide stays inside the native ElvUI configuration tree.

## Integrations

Required: ElvUI and GearLens. GRM, InspectData and supported loot/boss addons provide optional integrations. Real note or ledger writes follow the addon's native permission and confirmation rules.

## Help and support

[Report a reproducible issue](https://github.com/mortoize/GuildDKP-WOTLK/issues) with the addon version, steps and a focused Lua error. See [SUPPORT.md](SUPPORT.md) and [CONTRIBUTING.md](CONTRIBUTING.md) for reporting and translation contributions.

If the addons help you, [Buy Me a Coffee](https://buymeacoffee.com/mortoize) supports their development. Donations are optional.

<details>
<summary>For developers: source layout and validation</summary>

Runtime sources are in `Source/`; portable test/build helpers are in `Development/`. See [TESTING.md](TESTING.md), [CHANGELOG.md](CHANGELOG.md) and [the visual identity assets](docs/branding/README.md).

CI checks original Lua 5.1, the explicit TOC/XML/asset manifest and selected behavioral regressions. Its badge shows workflow status; native rendering, combat/taint and server/raid acceptance are separate checks.

</details>

## Credits and licenses

Original Mortoize code, publication tooling and new artwork use MIT. Inherited code, data, fonts, media and bundled libraries retain their own terms. See [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

### Local performance RC 0.16.0-RC6

This local candidate is not published to GitHub. Install every folder from the installer ZIP, including the optional `ElvUI_GuildDKP_Documentation` folder. Help content loads on first reading; chapter names remain available in the ElvUI tree. All ten languages and saved choices are preserved. Keep existing WTF/SavedVariables. A full client restart discovers the added data folders. Offline checks do not replace native client acceptance.
