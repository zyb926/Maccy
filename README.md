> [!NOTE]
> **Maccy Plus** is an independent enhanced fork of [p0deje/Maccy](https://github.com/p0deje/Maccy) (MIT License, Copyright © Alexey Rodionov). It uses a separate Bundle ID (`com.zyb926.Maccy`) and isolated database (`MaccyPlus`), so it can coexist safely with the original Maccy.

# Maccy Plus

[简体中文](./README.zh-CN.md) | English · [Download Latest Release (macOS Universal)](https://github.com/zyb926/Maccy/releases/latest)

**Maccy Plus** builds on Maccy v2.8.0 with **non-contiguous multi-selection, smart batch paste, one-click folder export, 0ms instant hover preview, and inline preview text editing with partial `⌘C` copy** — while keeping original single-item copy/paste completely unchanged.

### What's New in Maccy Plus

* **Non-Contiguous Multi-Select (Mouse & Keyboard)** — Pick any combination of non-adjacent images or text items (including items beyond `⌘1`–`⌘9`):
  * <kbd>⌘</kbd> + Click any item, or press <kbd>Space</kbd> (when search is empty) to start selecting;
  * Press <kbd>⌘</kbd> + <kbd>⇧</kbd> + <kbd>M</kbd> (or click the top-right checklist button) to toggle multi-select mode;
  * Use <kbd>↑</kbd> / <kbd>↓</kbd> to move the focus cursor without clearing checked items, <kbd>Space</kbd> / click / <kbd>⌘1</kbd>–<kbd>⌘9</kbd> to toggle, and <kbd>Esc</kbd> to exit multi-select.
* **Smart Batch Paste (<kbd>Enter</kbd>)** — Automatically adapts to what you selected:
  * **All images** → exports clipboard screenshots to temporary PNG files and writes all `fileURL`s to the pasteboard in one shot (works directly in Finder folders, WeChat, Feishu/Lark, Slack, and multi-image upload boxes).
  * **All text** → joins items with newlines in selection order and pastes once.
  * **Mixed content** (or press <kbd>⌥</kbd> + <kbd>Enter</kbd> anytime) → sequentially auto-pastes items `1 → 2 → 3` in order.
* **Batch Save to Folder (<kbd>⌘</kbd> + <kbd>⇧</kbd> + <kbd>S</kbd>)** — Export selected images/files/text directly into any local folder with automatic collision-safe naming (`Maccy_YYYYMMDD_HHmmss_01.png`).
* **0ms Instant Hover Preview** — Removes the 1.5s default preview delay and enables live hover preview even during multi-select mode (adjustable back to any delay from `0` ms in Preferences → Appearance).
* **Inline Preview Text Editing & Partial Copy** — Click directly inside the right-side text preview to edit or delete text in place with live auto-save (updates the list title immediately, supports `⌘Z` undo, `⌘⏎` to paste immediately, and `Esc` to exit); highlight any substring and press <kbd>⌘</kbd> + <kbd>C</kbd> to copy just that snippet, then click into your chat/editor and press <kbd>⌘</kbd> + <kbd>V</kbd> right away.

### Download & First-Launch Install Guide (macOS 14+, Apple Silicon & Intel)

1. Download **`Maccy-Plus-v2.8.0-plus.2-universal.zip`** from [Releases](https://github.com/zyb926/Maccy/releases/latest), unzip it, and drag **`Maccy Plus.app`** into `/Applications`.
2. **First launch (unsigned personal build)**: Because this community build is ad-hoc signed without Apple Developer notarization, macOS Gatekeeper may warn that the app is "damaged" or from an unidentified developer. Run this once in Terminal to clear the quarantine attribute, then open `Maccy Plus.app`:
   ```sh
   xattr -cr "/Applications/Maccy Plus.app"
   ```
3. **Enable Auto-Paste**: Open `Maccy Plus` → **Preferences → General** and check **Paste automatically** (and **Launch at login** if desired), then grant **Accessibility** permission to `Maccy Plus` in **System Settings → Privacy & Security → Accessibility** and restart `Maccy Plus`.

---

## Original Maccy Documentation

> [!WARNING]
> **Beware of fake websites impersonating Maccy.** Malicious sites (such as `maccyapp.net` and `maccyapp.com`) distribute malware disguised as Maccy. [**maccy.app**](https://maccy.app) is the **only** official website.

<img width="128px" src="https://maccy.app/img/maccy/Logo.png" alt="Logo" />

# [Maccy](https://maccy.app)

English | [简体中文](./README.zh-CN.md)

[![Downloads](https://img.shields.io/github/downloads/p0deje/Maccy/total.svg)](https://github.com/p0deje/Maccy/releases/latest)
[![Build Status](https://img.shields.io/bitrise/716921b669780314/master?token=3pMiCb5dpFzlO-7jTYtO3Q)](https://app.bitrise.io/app/716921b669780314)

Maccy is a lightweight clipboard manager for macOS. It keeps the history of what you copy
and lets you quickly navigate, search, and use previous clipboard contents.

Maccy works on macOS Sonoma 14 or higher.

Looking for a Linux version? Try [Laccy](https://github.com/mlkonrad/laccy), a clipboard manager for GNOME, Sway, Hyprland and Niri.

<!-- vim-markdown-toc GFM -->

* [Features](#features)
* [Install](#install)
* [Usage](#usage)
* [Advanced](#advanced)
  * [Ignore Copied Items](#ignore-copied-items)
  * [Ignore Custom Copy Types](#ignore-custom-copy-types)
  * [Speed up Clipboard Check Interval](#speed-up-clipboard-check-interval)
* [FAQ](#faq)
  * [Why doesn't it paste when I select an item in history?](#why-doesnt-it-paste-when-i-select-an-item-in-history)
  * [When assigning a hotkey to open Maccy, it says that this hotkey is already used in some system setting.](#when-assigning-a-hotkey-to-open-maccy-it-says-that-this-hotkey-is-already-used-in-some-system-setting)
  * [How to restore hidden footer?](#how-to-restore-hidden-footer)
  * [How to ignore copies from Universal Clipboard?](#how-to-ignore-copies-from-universal-clipboard)
  * [My keyboard shortcut stopped working in password fields. How do I fix this?](#my-keyboard-shortcut-stopped-working-in-password-fields-how-do-i-fix-this)
* [Translations](#translations)
* [Motivation](#motivation)
* [License](#license)

<!-- vim-markdown-toc -->

## Features

* Lightweight and fast
* Keyboard-first
* Secure and private
* Native UI
* Open source and free

## Install

Download the latest version from the [releases](https://github.com/p0deje/Maccy/releases/latest) page, or use [Homebrew](https://brew.sh/):

```sh
brew install maccy
```

## Usage

1. <kbd>SHIFT (⇧)</kbd> + <kbd>COMMAND (⌘)</kbd> + <kbd>C</kbd> to popup Maccy or click on its icon in the menu bar.
2. Type what you want to find.
3. To select the history item you wish to copy, press <kbd>ENTER</kbd>, or click the item, or use <kbd>COMMAND (⌘)</kbd> + `n` shortcut.
4. To choose the history item and paste, press <kbd>OPTION (⌥)</kbd> + <kbd>ENTER</kbd>, or <kbd>OPTION (⌥)</kbd> + <kbd>CLICK</kbd> the item, or use <kbd>OPTION (⌥)</kbd> + `n` shortcut.
5. To choose the history item and paste without formatting, press <kbd>OPTION (⌥)</kbd> + <kbd>SHIFT (⇧)</kbd> + <kbd>ENTER</kbd>, or <kbd>OPTION (⌥)</kbd> + <kbd>SHIFT (⇧)</kbd> + <kbd>CLICK</kbd> the item, or use <kbd>OPTION (⌥)</kbd> + <kbd>SHIFT (⇧)</kbd> + `n` shortcut.
6. To delete the history item, press <kbd>OPTION (⌥)</kbd> + <kbd>DELETE (⌫)</kbd>.
7. To see the full text of the history item, wait a couple of seconds for tooltip.
8. To pin the history item so that it remains on top of the list, press <kbd>OPTION (⌥)</kbd> + <kbd>P</kbd>. The item will be moved to the top with a random but permanent keyboard shortcut. To unpin it, press <kbd>OPTION (⌥)</kbd> + <kbd>P</kbd> again.
9. To clear all unpinned items, select _Clear_ in the menu, or press <kbd>OPTION (⌥)</kbd> + <kbd>COMMAND (⌘)</kbd> + <kbd>DELETE (⌫)</kbd>. To clear all items including pinned, select _Clear_ in the menu with  <kbd>OPTION (⌥)</kbd> pressed, or press <kbd>SHIFT (⇧)</kbd> + <kbd>OPTION (⌥)</kbd> + <kbd>COMMAND (⌘)</kbd> + <kbd>DELETE (⌫)</kbd>.
10. To disable Maccy and ignore new copies, click on the menu icon with <kbd>OPTION (⌥)</kbd> pressed.
11. To ignore only the next copy, click on the menu icon with <kbd>OPTION (⌥)</kbd> + <kbd>SHIFT (⇧)</kbd> pressed.
12. To customize the behavior, check "Preferences…" window, or press <kbd>COMMAND (⌘)</kbd> + <kbd>,</kbd>.

## Advanced

### Ignore Copied Items

You can tell Maccy to ignore all copied items:

```sh
defaults write org.p0deje.Maccy ignoreEvents true # default is false
```

This is useful if you have some workflow for copying sensitive data. You can set `ignoreEvents` to true, copy the data and set `ignoreEvents` back to false.

You can also click the menu icon with <kbd>OPTION (⌥)</kbd> pressed. To ignore only the next copy, click with <kbd>OPTION (⌥)</kbd> + <kbd>SHIFT (⇧)</kbd> pressed.

### Ignore Custom Copy Types

By default Maccy will ignore certain copy types that are considered to be confidential
or temporary. The default list always include the following types:

* `org.nspasteboard.TransientType`
* `org.nspasteboard.ConcealedType`
* `org.nspasteboard.AutoGeneratedType`

Also, default configuration includes the following types but they can be removed
or overwritten:

* `com.agilebits.onepassword`
* `com.typeit4me.clipping`
* `de.petermaurer.TransientPasteboardType`
* `Pasteboard generator type`
* `net.antelle.keeweb`

You can add additional custom types using settings.
To find what custom types are used by an application, you can use
free application [Pasteboard-Viewer](https://github.com/sindresorhus/Pasteboard-Viewer).
Simply download the application, open it, copy something from the application you
want to ignore and look for any custom types in the left sidebar. [Here is an example
of using this approach to ignore Adobe InDesign](https://github.com/p0deje/Maccy/issues/125).

### Speed up Clipboard Check Interval

By default, Maccy checks clipboard every 500 ms, which should be enough for most users. If you want
to speed it up, you can change it with `defaults`:

```sh
defaults write org.p0deje.Maccy clipboardCheckInterval 0.1 # 100 ms
```

## FAQ

### Why doesn't it paste when I select an item in history?

1. Make sure you have "Paste automatically" enabled in Preferences.
2. Make sure "Maccy" is added to System Settings -> Privacy & Security -> Accessibility.

### When assigning a hotkey to open Maccy, it says that this hotkey is already used in some system setting.

1. Open System settings -> Keyboard -> Keyboard Shortcuts.
2. Find where that hotkey is used. For example, "Convert text to simplified Chinese" is under Services -> Text.
3. Disable that hotkey or remove assigned combination ([screenshot](https://github.com/p0deje/Maccy/assets/576152/446719e6-c3e5-4eb0-95fb-5a811066487f)).
4. Restart Maccy.
5. Assign hotkey in Maccy settings.

### How to restore hidden footer?

1. Open Maccy window.
2. Press <kbd>COMMAND (⌘)</kbd> + <kbd>,</kbd> to open preferences.
3. Enable footer in Appearance section.

If for some reason it doesn't work, run the following command in Terminal.app:

```sh
defaults write org.p0deje.Maccy showFooter 1
```

### How to ignore copies from [Universal Clipboard](https://support.apple.com/en-us/102430)?

1. Open Preferences -> Ignore -> Pasteboard Types.
2. Add `com.apple.is-remote-clipboard`.

### My keyboard shortcut stopped working in password fields. How do I fix this?

If your shortcut produces a character (like `Option+C` → "ç"), macOS security may block it in password fields. Use [Karabiner-Elements](https://karabiner-elements.pqrs.org/) to remap your shortcut to a different combination like `Cmd+Shift+C`. [See detailed solution](docs/keyboard-shortcut-password-fields.md).

## Translations

The translations are hosted in [Weblate](https://hosted.weblate.org/engage/maccy/).
You can use it to suggest changes in translations and localize the application to a new language.

[![Translation status](https://hosted.weblate.org/widget/maccy/multi-auto.svg)](https://hosted.weblate.org/engage/maccy/)

## Motivation

There are dozens of similar applications out there, so why build another?
Over the past years since I moved from Linux to macOS, I struggled to find
a clipboard manager that is as free and simple as [Parcellite](http://parcellite.sourceforge.net),
but I couldn't. So I've decided to build one.

Also, I wanted to learn Swift and get acquainted with macOS application development.

## License

[MIT](./LICENSE)
