# Sands: user guide

Everything Sands can do, in detail. To install it and add the widget, see the [README](../README.md#getting-started).

## Contents

- [Use cases](#use-cases)
- [The bar pill](#the-bar-pill)
- [The hourglass panel](#the-hourglass-panel)
- [The time journal](#the-time-journal)
- [Pinned favourites](#pinned-favourites)
- [The launcher](#the-launcher) · [The Timers row](#the-timers-row)
- [Syntax](#syntax) · [Natural phrases](#natural-phrases) · [What the launcher shows](#what-the-launcher-shows)
- [Snoozing from a keybind](#snoozing-from-a-keybind) · [Undoing a stop](#undoing-a-stop)
- [Reading the timers from a script](#reading-the-timers-from-a-script)
- [Settings](#settings) · [Sound](#sound) · [If the alarm makes no sound](#if-the-alarm-makes-no-sound)
- [Report a problem](#report-a-problem)
- [Privacy](#privacy)
- [Performance](#performance)

## Use cases

| When you… | Type |
| --- | --- |
| boil pasta, steep tea, bake | `timer 11 min pasta`, `4m tea`, `45 min oven` |
| focus in blocks | `25m focus`, then `5m break` from the recents |
| need to leave at a given time | `at 18:30 train`, `timer 7am wake up` |
| run several things at once | start as many as you want: each gets its own color |
| cook with the laundry going | `1h laundry` + `12m pasta`: the pill shows the next one, `+1` for the rest |
| want a timer without the mouse | bind a key to open the launcher pre-filled with `timer ` |

## The bar pill

| | |
| --- | --- |
| ![running](images/pill.png) | **Running**: a ring drains, digits never jitter (tabular figures, fixed width). `+1` means another timer is running. |
| ![label](images/pill-label.png) | **Name on demand**: shown for two seconds when a timer starts, and whenever you hover. Hovering never opens anything. |
| ![done](images/pill-done.png) | **Done**: the pill grows red and breathes, the alarm loops, a notification offers *Stop* and *+5 min*. When the sand pours from the Island, its sheet offers them instead and no notification is sent. |

The ring turns amber during the last minute and beats during the last ten seconds.

| Gesture on the pill | Action |
| --- | --- |
| Left click | Open the panel (silences the alarm) |
| Right click | Pause / resume, or stop the alarm |
| Scroll | ±1 minute (scroll up on a finished timer = snooze 1 min) |
| Middle click | Cancel |

## The hourglass panel

<table>
<tr>
<td align="center"><img src="images/hero.png" width="300" alt="Running"><br><b>Running</b></td>
<td align="center"><img src="images/frozen.png" width="300" alt="Paused, frozen"><br><b>Paused, frozen</b></td>
</tr>
<tr>
<td align="center"><img src="images/ringing.png" width="300" alt="Done"><br><b>Done</b></td>
<td align="center"><img src="images/tea.png" width="300" alt="Every timer has its color"><br><b>Every timer has its color</b></td>
</tr>
</table>

- **A floating hourglass.** It levitates, tilts and casts a breathing shadow.
- **Sand synced by volume.** The bulbs' profile is integrated, so at half time exactly half the sand is left on top.
- **Freeze on pause.** Time slows to a stop, grains hang mid-air, frost settles on the glass, the digits turn ice-blue. It thaws just as smoothly.
- **Flip to restart.** The restart button turns the hourglass over and starts again.
- **A click is just for fun.** Click the hourglass: it spins twice and hops. Nothing about your timer changes, so you can never restart one by accident (with *Reduce motion*, it stays still).
- **Colors follow your theme.** The first timer uses your accent color; each additional timer gets a harmonious hue derived from it. Alerts use the theme's warning (last minute) and error (done) colors.

| Gesture on the hourglass | Action |
| --- | --- |
| Click | A spin and hop, just for fun (the timer is untouched) |
| Scroll | ±1 minute |
| Swipe / horizontal scroll | Next or previous timer (dots show where you are) |
| <kbd>Space</kbd> / <kbd>Esc</kbd> | Pause–resume / close |
| Restart button (↻) | Turns the hourglass over and starts again |

**Two hourglasses.** The classic one, or **Glass of Time**, a nod to *Steven Universe*: the glass floats in a cyan sphere with a gold ring around its waist. Only the frame changes.

![Glass of Time, running and frozen](images/glass-of-time.png)

## The time journal

The panel has a second screen, **This week**, that adds up the time of the timers that rang since Monday, name by name. Open it from the link under the hourglass; "Back to timers" returns. Nothing is read or drawn until you open it. It has two looks, chosen in the settings under **Appearance → Time journal**:

- **Strata** (default): the week as a glass filling with layers. The longest name is the bottom layer, each layer has its own texture so it is readable without colour, and the legend gives the time. After five names the rest folds into "N more names".
- **Threads**: one thin bar per name, longest first, up to seven, the rest folded the same way.
- Times read "48 min", "1 h 15" or "6 h". A very long name is cut with an ellipsis, and the full name shows when you hover it.
- With no timer finished this week, the screen says so and shows nothing else.
- **Clear the journal** erases the private history at once. Nothing is sent anywhere: the history stays in the file described under [Privacy](#privacy).
- With Reduce motion on, the glass and the bars appear already full.

## Pinned favourites

Under the buttons of the panel, "Most started" lists the three timers you start most often, each from its second start on. One click (or Enter, or Space on the focused one) starts it again with the same name and duration, and the tile says "Started" once Sands has really started it (nothing changes if it was refused, for example at the timer limit). The list is read from the time journal each time the panel opens, never while it stays open. Until a timer has been started twice, the panel shows "The three timers you start most often will be pinned here." Timers without a name ("Timer", "Alarm") are never pinned. A long name is cut with an ellipsis and shows in full when you hover it. The list hides while the week screen is open.

![Three glasses, one started](images/favourites-glasses.png)

By default each favourite is a tile with a glass (the "Three glasses" look). The "Rows" look is one line per favourite with the number of starts. Choose between them in the settings, under **Appearance → Favourites**. With Reduce motion the glass does not turn over; only the text changes.

![Rows](images/favourites-rows.png)

![Three glasses, light theme](images/favourites-glasses-light.png)

## The launcher

![launcher](images/launcher.png)

No prefix needed: Sands only answers when what you type looks like a duration, and stays silent otherwise. Type `timer` alone to get your most used timers first (frequent *and* recent), then 5, 10 and 25 min, then the running ones.

**Cancel from the keyboard**: type `timer stop` (or `stop timer`, `cancel timer`). With one timer, <kbd>Enter</kbd> cancels it; with several, you pick which one, or *Cancel all*. Anything else you type with `stop` in it is left alone.

### The Timers row

In Spotlight (Super+Space) and in the island launcher, your timers sit on top of the results as one row of cards, under a *Timers* header with the `timer` icon. Not in the app drawer.

| Card | Shows | <kbd>Enter</kbd> | Click |
| --- | --- | --- | --- |
| Running | Sand falling, name, time left, the end time beside an alarm icon | Expand | Expand |
| Paused | Frozen sand, a pause icon | Expand | Expand |
| Ringing | Empty top bulb, time past the end in red, a stop button | Stop | Expand |
| Favourite | Full glass, name, duration, dimmed | Start it | Start it |
| +N | How many timers are hidden | Expand the 5th | Expand the 5th |

- **Order**: ringing, then running (nearest end first), then paused, then favourites. Four places; timers come first and favourites fill the free ones (three at most). The order only changes when a timer appears, ends or changes state, never under the pointer.
- **Expanded card**: a large hourglass, the end time, the duration, the notice and the sound (the sound icon mutes or unmutes that timer), then round buttons pause / resume, restart (the glass turns over), stop, and chips −1 / +1 / +5 min. Click the name (or <kbd>F2</kbd>) to rename it. *Other timers* below scroll sideways; a click opens one. A ringing card shows stop, the snooze choices and restart. A click anywhere else on the card closes it; a ringing card closes too, and the alarm goes on. While you rename, the first click keeps the name and the next one closes the card. The other cards of the row take the height of the open one.
- **Keys**: <kbd>←</kbd> <kbd>→</kbd> between cards, <kbd>↓</kbd> leaves the row, <kbd>Tab</kbd> walks the controls of the open card, <kbd>Space</kbd> pauses, <kbd>Esc</kbd> folds the card, then closes the launcher. While a card is open, the arrows and the wheel open the next one, a ringing one too; <kbd>Enter</kbd> on it stops the alarm. With nothing typed, a ringing card is selected first; once you type, the selection goes back to the first result (`fir` + <kbd>Enter</kbd> still opens Firefox).
- **Stop and undo**: no question asked; the card says *Stopped · Undo* for 5 seconds, and <kbd>Enter</kbd> brings the timer back. Opening the launcher never silences the alarm.
- **Motion**: every glass of the row flows while the launcher is open and stops when it closes. DMS's *Reduce motion*, or *Animate the sand* off, freezes them. When a card opens, its hourglass grows with the launcher's own resize; *Reduce motion* makes it instant.
- **Settings**, section **Launcher**: *Timers in the launcher* (the row itself), then, shown while it is on, *While searching* (the row stays above the results while you type), *Favourites in the row* and *Animate the sand*. All on by default.

**What it needs.** The row uses *live launcher sections*, which DMS has since 2.2.0. On an older DMS, Sands works exactly as before and the row simply does not appear.

## Syntax

Type in English or French, words or digits, in any order:

| Input | Result |
| --- | --- |
| `20 min`, `20m`, `timer 20` | 20 minutes |
| `1h30`, `1h 30`, `1.5h`, `1,5 h`, `90 min` | 1 hour 30 |
| `1h30m20s`, `5m30`, `90s`, `1:30`, `1:02:03` | Exact durations (`1:30` = 1 min 30 s) |
| `half an hour`, `an hour and a half`, `twenty five minutes` | Spelled-out durations |
| `une demi-heure`, `trois quarts d'heure`, `2 heures et quart` | Same in French |
| `dans 1/4 d'heure`, `1/2 h`, `3/4 of an hour` | Fractions of an hour (15, 30, 45 min) |
| `12 min pasta`, `pasta 12 min`, `pasta for 12 min` | A named timer |
| `4x 1h`, `4* 1h`, `1h x4` | Four timers of one hour (up to 20); they count once in your recents |
| `at 18:30`, `at 6pm`, `at noon`, `à 18h` | An alarm at a time of day (tomorrow if already past) |
| `timer 14h30` | Offers both: *alarm at 14:30* first, *14 h 30 timer* second |

**Limits.** A timer lasts between 1 second and 100 hours, `4x` goes up to 20 timers at once (`99x 1h` starts 20 and says so), at most 50 timers run together (`4x 1h` with two places left starts two and says *Started 2 of 4*), a query is read up to 200 characters and a label keeps its first 60. Anything outside these limits, or a query Sands can't read, shows a short message with a link back to this section: nothing is refused silently. `dms ipc call smartTimer add` follows the same 100-hour limit, and taking time off (`add -5`, the −1 min button) stops at 0:10 rather than ending the timer by mistake.

The interface is in English. Want Sands to understand another language? [Open an issue](https://github.com/lung595/Sands/issues).

### Natural phrases

Sands also reads sentences, in English or French. These all work with or without the word `timer` in front.

| You type | Sands understands |
| --- | --- |
| `timer 20m pâtes`, `timer 1h30 réunion` | A timer named *Pâtes* (20 min) or *Réunion* (1 h 30) |
| `timer cooked 25m`, `timer folded 45m` | Context words stay in the name: *Cooked* (25 min), *Folded* (45 min) |
| `remind me to call mum 10` | *Call mum*, 10 minutes |
| `pasta 12`, `pâtes 12` | A bare number closing a word is minutes: *Pasta*, 12 min |
| `wake me up at 7`, `réveille-moi à 7h` | An alarm at 07:00 (the next 07:00 within 24 h) |
| `until 6pm`, `jusqu'à 18h` | An alarm at 18:00 |
| `tonight at 9`, `ce soir à 9h` | An alarm at 21:00 |
| `tomorrow at 8`, `demain 8h` | An alarm at 08:00 on the next calendar day |
| `noon`, `midi`, `midnight`, `minuit` | An alarm at 12:00 or 00:00 |
| `7 du soir`, `7 in the morning`, `9 du matin` | An alarm at 19:00, 07:00, 09:00 |
| `6:15pm`, `ce soir 20h`, `demain 7h` | An alarm at 18:15, 20:00, 07:00 |
| `dans 1h à peu près`, `about 20 min`, `20 min-ish` | The approximation is dropped: 1 h, 20 min |
| `rappelle-moi dans 10 min de sortir le linge` | *Sortir le linge*, 10 minutes |
| `8h`, `timer 14h30` | Ambiguous: both readings are listed (see below) |

**Clock times.** A bare hour after `at` / `à` is the next time that hour comes round within 24 hours: at 21:47, `at 7` is tomorrow 07:00. `tomorrow` always means the next calendar day.

**Both readings, never a guess.** `8h` can be an 8-hour timer or 08:00. Sands lists the two, the likelier first, and nothing starts until you press <kbd>Enter</kbd> on the one you pick.

**Typos.** A unit one letter off is still read: `20 mni`, `1 heur`, `20 minuts pasta`, `10 secnds tea`. Names are never corrected: `20 min pasat` keeps *pasat*. Real words near a unit stay words: `3 jours`, `4 cours` and `2 hors` are not hours. Accents, capitals and punctuation do not matter (`RAPPELLE MOI A 18H`, `Timer: 10 min, pâtes !`), and emoji are left out of the name.

**A bare number.** When you type without the word `timer`, a number counts as minutes only right after a word and up to 180: `pasta 12` is 12 min, `pasta 181` and `12` alone are not timers, and after a preposition (`dans 12`) it is left alone. With `timer` in front the number is yours to give: `timer 12` is 12 min and `timer pasta 181` is 181 min.

**Unknown words.** If you ask for a timer but Sands cannot read it (`timer blorp`), the launcher says *Unknown word « blorp »* instead of staying empty. <kbd>Enter</kbd> opens this guide.

### What the launcher shows

When your text is a timer, the first line says exactly what <kbd>Enter</kbd> will create, and the line below says when it rings:

| Preview | Meaning |
| --- | --- |
| `Pasta · 12 min · ends 12:42` | A named timer |
| `Timer · 12 min · ends 12:42` | No name given |
| `Wake up · at 07:00 tomorrow` | An alarm; *tomorrow* appears when it is not today |
| `Pasta · 4 × 12 min · ends 12:42` | Several timers at once |

Nothing starts before <kbd>Enter</kbd>. Everything is read on your machine; Sands makes no network call.

## Snoozing from a keybind

`dms ipc call smartTimer snooze 10` restarts the ringing timer for 10 minutes. A length outside 1 to 120 minutes is clamped; `0` gives 5 minutes (the length is required: Quickshell has no optional IPC arguments). The answer is always JSON: `{"snoozed":true,"minutes":10}`, or `{"snoozed":false,"reason":"nothing is ringing"}` when no timer rings, in which case nothing changes. `start`, `stop` and `status` cover starting, stopping and reading the time left.

## Undoing a stop

`dms ipc call smartTimer stop` (or the stop button) cancels a timer at once, without asking. For 5 seconds, `dms ipc call smartTimer undo` brings it back exactly as it was, its end time unchanged. A stopped alarm (a timer that was ringing) is not kept: stopping it was the answer.

## Reading the timers from a script

`dms ipc call smartTimer status` prints the running and paused timers as JSON: for each one its label, the seconds left and its phase. It is built only when you call it, so nothing runs in between. `list` gives the same information as plain text.

## Settings

The page has a left rail of sections (Getting started, Launcher, Appearance, Alerts & sounds, History, Help) and a search bar on top; one section is shown at a time. Type a few letters of a name, a help line or a synonym (French works, small typos are forgiven): **Enter** opens the first result, jumps to its section and the setting fades in once. **Esc** clears the search, **Ctrl+F** or **/** focuses it. A setting with a real battery cost carries a chip (*High*, *Some* or *Light on battery*) and a one-line note. Nothing is built until the page opens; then every section is built once and only the current one is shown.

The tables below follow the page: one per section, the rows in the order you see them.

**Launcher**

| Setting | Description | Default |
| --- | --- | --- |
| Automatic detection | Answers any duration you type in the launcher. Off: only after your prefix | On |
| Prefix | The word to type first. Shown while *Automatic detection* is off | `timer` |
| Timers in the launcher | The [Timers row](#the-timers-row) on top of Spotlight and the island launcher. Only on a DMS with live launcher sections; elsewhere nothing changes | On |
| While searching | The row stays above the results while you type | On |
| Favourites in the row | Your most started timers fill the free places | On |
| Animate the sand | The sand of the row falls while the launcher is open | On |

The last three show while *Timers in the launcher* is on.

**Appearance**

| Setting | Description | Default |
| --- | --- | --- |
| Hourglass | Classic or Glass of Time. Only the glass changes: sand, freeze and flip stay the same | Classic |
| Time journal | The look of [This week](#the-time-journal): Strata (layers in a glass) or Threads (one bar per name) | Strata |
| Favourites | The look of the [pinned favourites](#pinned-favourites): Three glasses or Rows | Three glasses |

A look you pick shows the next time the panel draws, without restarting the shell.

**Alerts & sounds**

| Group | Setting | Description | Default |
| --- | --- | --- | --- |
| | Test the alarm | Plays the sound and shows the chosen alert once | Button |
| On screen | Visual alert | Rising dune, Edge halo or None: see [Visual alert](#visual-alert) | Rising dune |
| | Rising dune style | Last grains, Wind dune or Flat wave. Shown with Rising dune | Last grains |
| | Pour out of the Island | With a DMS Island on the top edge of the screen, the sand leaves from it. Shown with Rising dune and Last grains | On |
| | Sheet opacity | The open Island keeps its own look at the top, then turns this solid above the sand. Shown with the pour on | 95 % |
| | Sand behind windows | The sand pours behind your windows instead of over them; the Island and its buttons stay on top. A maximized window hides most of it. Shown with the pour on | Off |
| | Show on | All screens, the active screen or one screen by name. Hidden with None | All screens |
| | Show the visual alert | Every time, or only when the alarm cannot be heard. Hidden with None | Every time |
| | Show above full screen | The dune also rises over a full-screen window. Shown with Rising dune | Off |
| | Notification when done | With *Stop* and *+5 min*. Not sent while the sand pours from the Island, which has the same buttons | Off |
| Sound | Sound | One of the two rings that come with Sands, any installed sound theme file, or your own file: see [Sound](#sound) | Hourglass |
| | Sound file | The path of your own file. Shown with *Custom file…* | Empty |
| | Play sound | Plays the chosen sound, without the visual alert | Button |
| | Volume | | 80 % |
| | Gentle alarm | Starts at 30 %, rises to full volume | On |
| | Alarm duration | The sound stops by itself; the pill keeps pulsing | 60 s |
| | Final countdown ticks | A soft tick on each of the last 10 seconds | Off |
| Special cases | Respect Do Not Disturb | No sound; the pill still pulses | On |
| | Ring after sleep | A timer that ended while the computer slept or the shell was off rings if it ended less than this long ago (Never, 1, 5, 15 or 60 min). Older: no sound, no dune, only a notification such as "Pasta finished at 02:14" and its journal line; it stays in the list as done | 5 min |

**History**

| Setting | Description | Default |
| --- | --- | --- |
| Erase history | Deletes the journal and the favourites at once: see [Erasing the history](#erasing-the-history) | Button |

**Help** has no setting: examples of what the launcher understands, the command line, and *Copy report* (see [Report a problem](#report-a-problem)).

DMS's *Reduce motion* is respected: no floating, no spin or flip animation.

### Erasing the history

In **History**, **Erase history** deletes the file that holds the journal and the favourites, at once and without a question: both then show their empty state. The file is Sands' own, on this machine only; nothing is sent anywhere.

### Sound

The list starts with the two rings that come with Sands, then the sounds installed on the machine, then *Custom file…*. *Play sound* plays the choice shown, at the volume you set.

- **Hourglass** (default): four soft rising glass notes, one grain after the other. Made for Sands.
- **Silt Chime**: a short, soft bell struck twice.
- **A system sound**: any `.oga`, `.ogg`, `.wav`, `.mp3` or `.flac` of the installed sound themes or of `~/.local/share/sounds`. The former default, *Alarm clock elapsed*, is now one of them.
- **Custom file…**: type a full path, or one starting with `~/`, in *Sound file*.

Both rings start within 150 ms and begin and end on silence, so they work with *Gentle alarm* (which starts at 30 %) and loop without a click. An unset *Sound* plays Hourglass; a sound you chose yourself keeps playing as saved.

### Visual alert

*Alerts & sounds* starts with **Test the alarm**: it plays the sound and shows the chosen alert once, with the fake name "Pasta", and stops by itself after a few seconds, or at once with a click on its legend. Then, under *On screen*:

- **Visual alert**, three cards: **Rising dune** (sand rises from the bottom edge, default), **Edge halo** (a rim of light around every screen) and **None**.
- **Rising dune style**, with Rising dune, one card per style: **Last grains** (default, a thread of sand falls and the dune fills up), **Wind dune** (the sand is pushed in from the side) and **Flat wave** (one flat ridge in the theme colour).
- **Show on** picks where it is drawn: "All screens" (default), "Active screen" (the one in use when the timer ends) or one screen by name; if that screen is unplugged, the alert goes to all screens.
- **Show the visual alert** chooses between "Every time" (default) and "When sound is off".
- **Show above full screen** (off by default) lets the dune rise over a full-screen window; it applies to the dune only.

The choices apply to the next ring, without restarting the shell.

![The Island pour: the Island opens on the Pasta timer, the sand runs down the screen into a dune, then Stop sends it back up](images/pour.gif)

**The Island pour.** With an Island on the top edge of a screen, **Last grains** pours out of it instead: at the ring the Island opens on the timer's name and three buttons, **+1 min**, **+5 min** and **Stop**, over the sand, behind frosted glass with a fine line in your accent colour; the sand runs down the screen and heaps into the dune, and the emptied sheet folds, lower and narrower, round the name and the buttons. Stopping, or adding time, sends the sand back up and closes the Island. The Island stays closed until the ring. No notification is sent while the sand pours: the sheet has the same buttons. *Test the alarm* shows it. **Pour out of the Island**, under the style cards, is on by default; switch it off to keep the plain dune and leave the Island closed. The sheet is your DMS Island itself, opened the way DMS opens it, so its colour, blur, shadow, corners and notch are your own. Its top keeps the Island's look, then it turns solid above the sand: **Sheet opacity** sets how solid (95 % by default). **Sand behind windows** pours the sand between your wallpaper and your windows instead of over them; the Island stays on top, so its buttons are always there. It stays open until you press **Stop** or **+1 min** / **+5 min**: a click elsewhere does not close it, and if something else takes the Island (a critical notification, your launcher), the sheet comes back once the Island is free. A screen without an Island, an Island that is already open, an Island on another edge and Reduce motion all keep the plain dune too.

- **Edge halo is greyed**: it is drawn through the Wayland layer shell, which this session does not offer (for example X11). Pick Rising dune, or log in to a Wayland session.

### If the alarm makes no sound

When the alarm cannot play its sound, Sands says so instead of staying quiet: **The alarm made no sound** (in the panel if it is open, otherwise as a DMS notification). **Play sound** in the settings does the same with **Could not play this sound**. The pill still pulses either way.

- **A file of your own**: check the path in *Sound file* (a full path, or one starting with `~/`) and that the file is an `.oga`, `.ogg`, `.wav`, `.mp3` or `.flac` you can open.
- **A sound theme file**: pick another one in *Sound*. Hourglass and Silt Chime are files of Sands itself, so they need nothing else; the system sounds come from your sound theme packages, such as `sound-theme-freedesktop`.
- **No player**: Sands plays with `pw-play` (PipeWire) and falls back to `paplay`. Run `pw-play /usr/share/sounds/freedesktop/stereo/complete.oga` in a terminal: an error there is the same one Sands met.
- **Nothing is wrong but it is silent**: *Volume* is at 0, the output device is muted, or *Respect Do Not Disturb* is on while Do Not Disturb is active (no message then: that silence is on purpose).

## Report a problem

**Settings -> Help -> Copy report** builds an anonymous report (versions, a few settings, counts, the shell's CPU over one second, the last events) and copies it to the clipboard, ready to paste into a GitHub issue. The GitHub mark beside the button opens a new issue for Sands in your browser; it is a plain link, nothing is prefilled and the report is never put in the address.

From a terminal: `dms ipc call smartTimer diagnostics`, or `sh scripts/diagnose.sh`, which also reads the latest Quickshell crash folder with your login removed. If neither `wl-copy` nor `dms clipboard copy` exists, the row says so and tells you what to install. When the copy went through `dms clipboard copy` (no `wl-copy`, or one that does not know `--sensitive`, see `wl-copy --help`), the report stays in the DMS clipboard history: the row says so, delete it there once pasted. What the report holds is listed in [DEBUGGING.md](DEBUGGING.md).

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

## Performance

Sands costs nothing while you are not looking at it. In % of one CPU core for the whole shell, 240 Hz display (DMS alone: about 2 %):

| Situation | 1.3.0 |
| --- | --- |
| Timer running, panel closed | Same as DMS alone (2.1 %) |
| Panel open, sand flowing | 6.5 % |
| Panel open, paused (frozen) | 3.9 % |

How this is achieved is in [CONTRIBUTING.md](../CONTRIBUTING.md#performance-rules).
