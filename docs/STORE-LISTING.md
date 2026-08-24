# Store listing copy

Everything the Partner Center submission form asks for, written to paste
straight in. Field names match the form.

---

## Product name

```
WakeWhile
```

## Short description (up to 100 characters)

```
Keeps Windows awake only while the app you pick is actually working.
```

## Description

```
Windows sleeps on an idle timer, and that timer does not care that you are three hours into a render, halfway through a 40 GB upload, or waiting on a long build.

The usual fix is to turn sleep off entirely. Which means remembering to turn it back on, and paying for it in battery every time you forget.

WakeWhile fixes the remembering. Pick the app you are waiting on from a list of your open windows and press one button. Windows stays awake for as long as that app is genuinely working, and the moment it goes quiet the lock releases itself and normal sleep behaviour resumes. There is no toggle to forget about.

HOW IT DECIDES

WakeWhile watches the app you picked and every process it has spawned, sampling four things once a second:

• CPU, as a share of one core rather than of the whole machine
• Disk read and write throughput
• Network socket traffic
• Memory activity

Any one of them crossing its limit counts as working. Each limit is a slider with the app's live reading printed directly underneath it, so you can see exactly what your app is doing before you commit to anything, and adjust it if your work is quieter or noisier than most.

Because it follows the whole process tree, it works properly with Chrome, Visual Studio Code, Discord and other apps built on Electron, where the window you clicked belongs to a parent process that sits near idle while a child does the real work.

WHAT PEOPLE USE IT FOR

• Renders and exports in Blender, DaVinci Resolve, Premiere Pro, HandBrake
• Long builds and test runs in Visual Studio, IntelliJ, Docker
• Large downloads, uploads, backups and file transfers
• AI coding assistants and agent sessions, which spend most of their time waiting on the network
• Scientific and statistical work in MATLAB, R, Jupyter
• Media server scans and library indexing

IT TELLS YOU WHY

WakeWhile writes a plain text log, one line per second, recording exactly which signal kept the machine awake and what the reading was. The question "why won't my PC go to sleep?" always has an answer you can read.

SMALL AND SELF-CONTAINED

A single executable of about 90 KB, written in C. It runs from the system tray, follows your light or dark theme, and needs no administrator rights.

Free and open source under the MIT licence. The full source, the build script and every release are public on GitHub.
```

## What's new in this version

```
First release.

• Pick any open window; watches the whole process tree
• Four signals: CPU, disk, network and memory, sampled every second
• Adjustable limits with live readings, shown as soon as you select an app
• Adjustable quiet period before the lock is released
• Tray icon shows the state at a glance: an eye, open while holding, closed once released
• Plain text log explaining every decision
• Optional keep-the-screen-on
• Follows the Windows light and dark theme
```

## Search terms (up to 7)

```
keep awake
prevent sleep
no sleep
stay awake
insomnia
caffeine
power management
```

## Category

```
Utilities & tools
```

Secondary, if offered: **Developer tools**

## Copyright and trademark info

```
Copyright (c) 2026 Abdallah Elbatal. MIT licence.
```

## Additional licence terms

```
MIT licence. https://github.com/batalelo/WakeWhile/blob/main/LICENSE
```

## Website

```
https://github.com/batalelo/WakeWhile
```

## Support contact info

```
https://github.com/batalelo/WakeWhile/issues
```

## Privacy policy

WakeWhile collects nothing, sends nothing and has no telemetry, so the answer
to "does this product collect personal information" is no. If the form insists
on a URL anyway:

```
https://github.com/batalelo/WakeWhile#privacy
```

---

## Screenshots

The Store wants at least one, 1366 x 768 or larger, PNG.

| File | Caption |
|---|---|
| `docs/images/wakewhile-keep-windows-awake.png` | Pick the app you are waiting on and WakeWhile watches it |
| `docs/images/wakewhile-tray-states.png` | The tray icon: open eye while holding, closed once released |

Both are in the repository. If the Store rejects them for size, the window is
436 x 691 — pad it onto a 1366 x 768 canvas rather than scaling it up.

---

## Age rating

The IARC questionnaire comes out at 3+ / PEGI 3. Answer no to everything: no
content, no user interaction, no purchases, no data collection, no location,
no network.

## Accessibility

If asked whether the product has been tested for accessibility, answer
honestly. Every control is custom drawn, so screen readers will not describe
it well, and that is worth knowing rather than claiming otherwise.
