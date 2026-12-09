<div align="center">

<img src="docs/images/cover.png" alt="Sands, a plugin for DankMaterialShell: the bar pill with 12:34 left, and below it the panel with a sand hourglass, the Pasta timer, its controls, three favourite timers and a second timer, Laundry" width="100%">

**A floating hourglass timer for [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell).**

Type `timer 20 min pasta` in the launcher. Watch the sand fall in your bar.
Pause it and the whole thing freezes over.

[Getting started](#getting-started) · [Usage](#usage) · [Settings](#settings) · [Troubleshooting](#troubleshooting) · [User guide](docs/GUIDE.md) · [Changelog](CHANGELOG.md)

</div>

## Getting started

### Requirements

| Dependency | Version | Needed for |
| --- | --- | --- |
| DankMaterialShell | 2.0.0 or newer | Everything |
| `pw-play` (PipeWire) | Any | The alarm sound (`paplay` is used as a fallback) |
| `notify-send` (libnotify), `gdbus` (glib2) | Any | Notifications and Do Not Disturb |

### 1. Install

From the plugin browser: **Settings → Plugins**, search for **Sands**, click *Install*. Or from a terminal:

```sh
dms plugins install smartTimer
```

<details>
<summary>Manual install</summary>

```sh
git clone https://github.com/lung595/Sands ~/.config/dms/plugins/smartTimer
```

Then click **Settings → Plugins → *Scan for plugins***.
</details>

> [!NOTE]
> The plugin id is `smartTimer` (install command, plugin folder, IPC, settings); the display name is **Sands**.

### 2. Enable

In **Settings → Plugins**, turn **Sands** on. The launcher now understands durations.

### 3. Add a widget

> [!IMPORTANT]
> **Enabling Sands is not enough to see your timers.** The bar pill and the hourglass panel only exist once you **add the Sands widget to your bar** yourself.

| Where | How to add it |
| --- | --- |
| **Bar** | **Settings → Bar widgets → Add**, pick **Sands** (the center looks best) |

The pill only shows while you have a timer (running, paused or ringing), so an empty bar right after adding it is normal. The plugin settings open on **Getting started** with these steps while the widget is in no bar.

### 4. First steps

1. **Open the launcher and type a duration**, with an optional name: `timer 20 min pasta`, `1h30 oven`, `at 6pm`.
2. **Watch the pill** in the bar: a ring drains until it rings.
3. **Click the pill** for the floating hourglass: pause freezes it, the restart button flips it over, <kbd>Space</kbd> freezes and resumes it, <kbd>Esc</kbd> closes the panel.

## Features

| Pause → freeze → thaw | Restart → flip |
| --- | --- |
| ![freeze](docs/images/freeze.gif) | ![flip](docs/images/flip.gif) |

| Ring → the sand pours out of the Island |
| --- |
| ![The Island opens on the Pasta timer with +1 min, +5 min and Stop over frosted glass, the sand runs down the screen into a glowing dune, then Stop sends it back up in a swirl](docs/images/pour.gif) |

- **Rings from your Island**: with a DMS Island on top, the sand pours out of it into a dune, behind frosted glass, with *Stop*, *+1 min* and *+5 min* on the sheet. The sand takes a warm shade of your theme, glows where it lands and swirls back up on *Stop*; it can pour over your windows or behind them.
- **Light on your machine**: the falling sand is drawn on the GPU, and nothing is redrawn while it sits still.
- **Zero forms**: one line in the launcher starts a timer, in English or French.
- **Zero clutter**: the bar pill only exists while you have a timer.
- **Sand synced by volume** to the real remaining time.
- **Several named timers** at once, each with its own color.
- **A time journal**: the "This week" link under the hourglass shows the time per name, as layers in a glass or as threads. It is read only when you open it.
- **Survives a restart**: timers are stored as end times.
- **Matches your theme**, static or generated from your wallpaper.
- **Lightweight and private**: a few percent of CPU with the panel open, no network.

## Usage

### Launcher syntax

| Input | Result |
| --- | --- |
| `20 min`, `20m`, `timer 20` | 20 minutes |
| `1h30`, `1.5h`, `90 min`, `1:30:00` | 1 hour 30 |
| `half an hour`, `une demi-heure` | Spelled-out durations |
| `12 min pasta`, `pasta for 12 min` | A named timer |
| `4x 1h`, `1h x4` | Four timers of one hour (up to 20) |
| `at 18:30`, `at 6pm`, `à 18h` | An alarm at a time of day |
| `wake me up at 7`, `tonight at 9`, `demain 8h`, `midi` | Natural clock times, English or French |
| `pasta 12`, `timer 20m pâtes` | Without `timer`, a bare number after a word is minutes (up to 180) |
| `timer 8h` | Ambiguous: both readings are listed, nothing starts before Enter |

A preview line shows what Enter will create (`Pasta · 12 min · ends 12:42`). Unit typos are tolerated, names never. Type `timer` alone to get your most used timers; `timer stop` cancels one from the keyboard. All phrases: [Natural phrases](docs/GUIDE.md#natural-phrases).

### Timers in the launcher

Open the launcher (Spotlight, Super+Space, or the island launcher): your timers sit on top as a row of cards.

![An open timer card in the launcher](docs/images/launcher-card.png)

| Card | Shows | Keys |
| --- | --- | --- |
| Running or paused | Hourglass, name, time left, end time | <kbd>Enter</kbd> or click: expand (pause, restart, stop, ±1 / +5 min, rename, mute) |
| Ringing | Empty glass, time past the end, stop button | <kbd>Enter</kbd>: stop · click: expand (snooze) |
| Favourite | Full glass, name, duration | <kbd>Enter</kbd> or click: start it |
| +N | Timers that do not fit | <kbd>Enter</kbd>: open the next one |

<kbd>←</kbd> <kbd>→</kbd> move between cards, <kbd>Esc</kbd> folds the open card, then closes the launcher. Four cards at most; favourites fill the free places. Settings: **Launcher** section (Timers in the launcher, While searching, Favourites in the row, Animate the sand).

The row needs a DMS with *live launcher sections*: a DMS release that includes them (proposed upstream, not merged yet), or the local `dms-launcher-patch` tool, see [The Timers row](docs/GUIDE.md#the-timers-row). Without it, nothing changes: the launcher works as before.

### Gestures

| On the pill | Action |
| --- | --- |
| Left click | Open the panel (silences the alarm) |
| Right click | Pause / resume, or stop the alarm |
| Scroll | ±1 minute |
| Middle click | Cancel |

| On the hourglass | Action |
| --- | --- |
| Click | A spin and hop, just for fun (the timer is untouched) |
| Restart button (↻) | Turns the hourglass over and starts again |
| Scroll | ±1 minute |
| Swipe / horizontal scroll | Next or previous timer |
| <kbd>Space</kbd> / <kbd>Esc</kbd> | Pause–resume the shown timer / close the panel |

📖 The full syntax, every state of the pill and panel, and the *Glass of Time* hourglass are in the **[user guide](docs/GUIDE.md)**.

## Settings

**Settings → Plugins → Sands.** A left rail lists the sections; the search bar on top finds any setting by name, help or synonym (**Ctrl+F** or **/** to focus, **Enter** to jump, **Esc** to clear).

The sections of the rail, each with its settings in page order:

| Section | Setting | Default |
| --- | --- | --- |
| Launcher | Automatic detection, or a prefix | Automatic detection |
| | Timers in the launcher (Super+Space): a *Timers* row of cards on top, also while searching, with favourites in the free places, animated sand. Needs a DMS with live launcher sections (not released yet); elsewhere nothing changes | On |
| Appearance | Hourglass: Classic or Glass of Time | Classic |
| | Time journal: Strata or Threads | Strata |
| | Favourites: Three glasses or Rows | Three glasses |
| Alerts & sounds | Test the alarm: plays the sound and shows the chosen alert once | Button |
| *On screen* | Visual alert: Rising dune, Edge halo or None | Rising dune |
| | Rising dune style: Last grains, Wind dune or Flat wave | Last grains |
| | Pour out of the Island (Last grains only): the sand leaves from a DMS Island on the top edge of the screen | On |
| | Sheet opacity (with the pour): how solid the open sheet turns above the sand; its top keeps the Island's look | 95 % |
| | Sand behind windows (with the pour): the sand pours behind your windows instead of over them; the Island stays on top | Off |
| | Show on: all screens, the active screen, or one screen by name | All screens |
| | Show the visual alert: every time, or when sound is off | Every time |
| | Show above full screen (Rising dune only) | Off |
| | Notification when done (*Stop*, *+5 min*); not sent while the sand pours from the Island, which has the same buttons | Off |
| *Sound* | Sound: Hourglass, Silt Chime, a system sound or your own file | Hourglass |
| | Volume | 80 % |
| | Gentle alarm (rises from 30 %) | On |
| | Alarm duration | 60 s |
| | Final countdown ticks | Off |
| *Special cases* | Respect Do Not Disturb | On |
| | Ring after sleep: a timer that ended during sleep rings if it ended less than 1, 5, 15 or 60 min ago, or never | 5 min |
| History | Erase history | Button |
| Help | *Copy report* (anonymous diagnostic report to the clipboard) and a GitHub mark that opens a new issue | - |

## Command line and keybindings

```sh
dms ipc call smartTimer start "12 min pasta"   # same syntax as the launcher
dms ipc call smartTimer toggle                 # pause/resume the next timer, or stop the alarm
dms ipc call smartTimer pause                  # pause every running timer
dms ipc call smartTimer resume                 # resume every paused timer
dms ipc call smartTimer stop                   # stop the alarm, or cancel the next timer
dms ipc call smartTimer undo                   # bring back the timer cancelled in the last 5 s
dms ipc call smartTimer add 5                  # +5 min to the next timer (add -5: never below 0:10)
dms ipc call smartTimer snooze 10              # snooze the ringing timer 10 min (0: 5 min), JSON answer
dms ipc call smartTimer list                   # list running timers
dms ipc call smartTimer status                 # timers as JSON for scripts (remaining seconds, phase)
dms ipc call smartTimer clear                  # cancel every timer
dms ipc call smartTimer diagnostics            # the anonymous report (CPU measured now, only on request)
dms ipc call smartTimer panel                  # open/close the panel (needs the bar widget)
dms ipc call launcher openQuery "timer "       # launcher pre-filled with "timer "
```

**niri** (`~/.config/niri/config.kdl`):

```kdl
binds {
    Mod+T       { spawn "dms" "ipc" "call" "launcher" "openQuery" "timer "; }
    Mod+Shift+T { spawn "dms" "ipc" "call" "smartTimer" "panel"; }
}
```

**Hyprland**:

```ini
bind = SUPER, T, exec, dms ipc call launcher openQuery "timer "
bind = SUPER SHIFT, T, exec, dms ipc call smartTimer panel
```

## Troubleshooting

| Problem | Solution |
| --- | --- |
| A timer runs but nothing shows in the bar | Add the widget, see [Add a widget](#3-add-a-widget) |
| The launcher does not suggest a timer | Type a duration (`20 min`); if *Automatic detection* is off, type your prefix first |
| `~/.local/state/sands` is still there after removing Sands | The plugin was deleted while the shell was off: run `rm -rf ~/.local/state/sands` |
| The alarm makes no sound | Pick another sound in *Sound*, check the volume and Do Not Disturb: see [If the alarm makes no sound](docs/GUIDE.md#if-the-alarm-makes-no-sound) |

## Privacy

- **No network access, no telemetry.** The guide and GitHub links open in your browser only when you click them.
- **Tools Sands runs**, short-lived and local, each with a fixed list of arguments:
  - to ring: `pw-play`, with `paplay` as fallback;
  - for the notification: `notify-send`, and `gdbus` to close it;
  - for the history file: `sh` with `cat`, `mkdir`, `chmod`, `mv`, `rm` and `rmdir`;
  - while the settings page is open: `sh` with `find` and `sort`, to list the system sounds;
  - for the report, only when you ask: `dms`, `quickshell`, `niri`, `rpm`, `cat` and `journalctl` to read versions and error codes, then `wl-copy` or `dms clipboard copy` to copy it.
- **Written to disk** by DMS, on this machine only: your running timers (end times and labels), your recent timers and your settings.
- **Private history**: when a timer rings, its name and times are kept in `~/.local/state/sands/history.json`, readable by you only (mode 0600 in a 0700 folder), 12 months at most. It is written at the ring only, never while a timer runs or at rest. **Erase history** in the settings deletes it at once; uninstalling Sands removes the file and its folder.
- **Nothing shared**: Sands publishes nothing to other plugins.

In detail: [Privacy](docs/GUIDE.md#privacy) in the user guide.

The anonymous report ([Report a problem](docs/GUIDE.md#report-a-problem)) is built only when you ask, lives in memory, and is copied with `wl-copy --sensitive` (or `dms clipboard copy`). `--sensitive` asks clipboard managers not to keep it, and needs a wl-clipboard that knows the option (see `wl-copy --help`). The `dms clipboard copy` fallback leaves the report in the DMS clipboard history: the row says so, delete it there once pasted. The GitHub mark beside the button opens the new-issue page on click only, with a constant address and nothing prefilled.

## Documentation

| File | Content |
| --- | --- |
| [docs/GUIDE.md](docs/GUIDE.md) | Full user guide |
| [CHANGELOG.md](CHANGELOG.md) | What changed in each version |
| [ROADMAP.md](ROADMAP.md) | Ideas for the future |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Architecture, tests and release process, for anyone working on the code |

## Credits

*Glass of Time* is a nod to *Steven Universe*, drawn from scratch. The default ring, *Hourglass*, is synthesised by [`tools/sounds/`](tools/sounds). *Silt Chime* is "Pleasing Bell Sound Effect" by Spring Spring, released under [CC0](https://creativecommons.org/publicdomain/zero/1.0/) and found on [OpenGameArt](https://opengameart.org/content/pleasing-bell-sound-effect): thank you. Sands only struck it twice, faded it and re-encoded it (full sha256 of the shipped files in [`tools/sounds/README.md`](tools/sounds/README.md)). Built on [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell) and [Quickshell](https://quickshell.org).

## License

[MIT](LICENSE) © lung595
