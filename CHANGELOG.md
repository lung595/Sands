# Changelog

All notable changes to Sands are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow [Semantic Versioning](https://semver.org/).

## 3.3.0 - 2026-12-25

### Changed

- **The *Timers* row of Spotlight moves and lines up like DMS's own carousel.** The cards next to an open one take its height, with the hourglass on top and the name, time and end time at the foot; DMS's small end item shows a whole hourglass, at both ends once DMS tells a card which part of it is in view. On the narrowest cards *Undo* is its icon alone, so it is no longer cut. In the open card the time is larger and the name sits above it. One hourglass is shared by the closed and the open card and grows with the launcher's resize, on DMS's curves and durations, while the new content fades in; *Reduce motion* makes it instant. The card no longer animates its own height, and gets the launcher's controller from DMS instead of looking for it.

### Fixed

- **A second click closes the open card.** An open card kept every click, so only its arrow or <kbd>Esc</kbd> closed it. A click on the hourglass, the time, the info line or the background now closes it; the name, the chips, the buttons and *Other timers* keep their own action. While you rename, the first click keeps the name and the next one closes. A ringing card closes without stopping its alarm.
- **The outline and the open card stay together.** With a card open, the arrows and the wheel went onto a ringing card without opening it: the outline was on one card, another stayed open and could be cut at the end of the row. The ringing card now opens like the others, and <kbd>Enter</kbd> still stops it. A timer that rings while its card is open keeps the card open, and so does a ringing card when another timer rings.
- **The row no longer jumps while a card opens.** The open card went through its narrow layout, which is higher, on its way to its full width.

## 3.2.0 - 2026-12-09

### Changed

- **The end notification is off by default.** DMS shows a critical notification in the Island even while the sand pours from it, so it could cut the alert short. The dune and the Island sheet already carry *Stop* and *+5 min*; turn **Notification when done** on in Alerts & sounds to get it back. A setting you saved yourself is kept.
- **Sands needs DankMaterialShell 2.0.0 or newer.** Icons are drawn with `DIcon` (`qs.DCommon.Widgets`), which DMS 2.0.0 brought, in place of `DankIcon`, which DMS now warns will be removed.

## 3.1.1 - 2026-12-09

### Fixed

- **Settings stay where you were when you change one.** DMS reloads a launcher plugin at every saved setting, which built the settings page again on its first section, scrolled to the top. The page now keeps its section and scroll in the plugin state when it goes, and a page built within 5 s comes back there. Covered by `tests/qml-page/tst_settingsReturn.qml`.
- **Launcher cards look like the launcher's own.** Sands' cards no longer paint their own surface and selection ring over the launcher's: the launcher draws both.

## 3.1.0 - 2026-12-04

### Added

- **Sand behind windows** (Alerts & sounds, under the Island pour). The sand's window goes between the wallpaper and your windows instead of over them; the Island and its buttons are the bar's and stay on top. Off by default: a maximized window hides most of the sand.

### Changed

- **The Island pour is drawn on the GPU.** The dune, the threads, the glow and the 580 loose grains are shaders (`components/alert/shaders/`, rebuilt with `build.sh`) fed a handful of numbers a frame, in place of three canvases redrawn in JS. The clock steps once per frame of the screen (`FrameAnimation`), so the fall stays smooth on a fast screen.
- **The Flat wave dune is drawn on the GPU.** The ridge, its rim, the base line and the specks are a shader (`shaders/wave_body.*`) fed the 24 column heights of each step, and the loose grains are plain rectangles, in place of a canvas redrawn in JS 30 times a second. Same picture; an alert costs about a quarter of the CPU it did, the same on any screen width.
- **The Last grains and Wind dunes are drawn on the GPU.** Their sand is one shader (`components/alert/shaders/dune_sand.frag`) fed the 24 column heights of each step, in place of a canvas that redrew about 6,700 rectangles in JS 30 times a second. An alert on a 2560 px screen now costs about 0.2 s of CPU instead of 2.7 s, and the dune rises at its designed pace on a wide screen instead of in slow motion. The layers of the sand now follow its skin, without steps every 4 px.
- **The sand's chamber in the Island sheet is drawn on the GPU too.** One shader (`pour_chamber.frag`) draws the sheet, the glass, its hairline and glint, the sand and the glass's mask, in place of three canvases repainted in JS every frame; the same blur as before (`MultiEffect`) frosts the sand behind the glass. It looks the same, except that the specks in the sand now spread one per column of the chamber instead of at random; an alert costs about 1.3 s less CPU.
- **Warmer and more alive.** The sand is the theme's primary pushed toward amber (`SandTint.warm`): a blue theme gives a rose sand, never a teal one. A warm glow where the thread lands, grains and specks of the dune that catch the light, a thread that climbs back turning round itself after Stop, and a dune that breathes while it waits, at 20 frames a second.

### Fixed

- **No thread left on screen as the sand goes back up.** The canvas at the bottom stopped redrawing once the dune was gone, with the climbing thread and grains still in it, until the window went.

## 3.0.2 - 2026-12-01

### Fixed

- **The widget loads again on every Qt version** (#43). The `+1` / `+5` chips had a property named `short`, a word some Qt versions reserve: the file failed to parse and the whole bar widget with it. It is now `compact`. `tests/reserved-words.test.js` keeps reserved words out of every QML property, signal and function name.

## 3.0.1 - 2026-12-01

### Changed

- **The Island's sheet narrows as it folds.** Once the sand is out, the sheet goes from 432 × 264 px to 302 × 172 in one move: the three buttons with 18 px on each side, the margin the name's row already had, and still never narrower than the Island at rest. Both sizes are given to the Island at the same moment and it moves them on its one spring, so the width and the height leave and arrive together. The name and the buttons are laid out at the folded width from the ring and do not move while the Island opens, folds and closes round them; a long name is cut at that width from the start. Sizes in `PourScene.sheet` (`slimW`); covered by `tests/qml/tst_pourAlert.qml`.

### Fixed

- **The glass no longer jumps as the sheet folds.** The chamber took the folded size in one frame while the Island was still on its way; it now follows the Island down and in, 6 px from its edges all the way, its corners concentric. The Island gives no progress, so the fold is read from its live width (`PourMotion.folded`); covered by `tests/pour-motion.test.js`.
- Preview: the stand-in Island of `scripts/preview/pour.qml` moves on the real Island's spring (stiffness 560, damping 37) in place of a 300 ms ease, and holds the sheet still while it moves. Its size is worked out from the moment of the picture, not from timers that fire late under load, so every run draws the same Island and the pictures of a film are evenly spaced. `docs/images/pour.gif` is made again.

## 3.0.0 - 2026-12-01

### Changed

- **The Island opens at the ring only.** It no longer opens halfway for the last 10 seconds: no countdown, no grains falling one by one before the ring. The help line of **Pour out of the Island** and the guide say so.
- **The open Island is narrower**: 432 px wide in place of 640 (264 px tall with the sand, 172 once it is out), and never narrower than the Island at rest. The timer's name sits centred on top with its badge, the three buttons, unchanged, centred under it. A long name stays on one line and ends in an ellipsis; it used to wrap over the sand.
- **The sand sits behind frosted glass.** The chamber is cut out of the sheet, so the Island's own see-through and blur show through it, and the sand behind is softly blurred. The glass has one fine line in your accent colour, strongest at the top and open over the drain, a frost that takes the same colour towards the floor, and a short glint in the top left corner. The line's foot brightens while the sand runs. Painted by `components/alert/PourChambers.js`; covered by `tests/pour-chambers.test.js`.
- **No notification while the sand pours from the Island.** The sheet has the same buttons, and the notification used to take the Island from it for half a second at the ring, then show again after **Stop**. It is still sent when the dune is drawn in its place (no Island, full screen, alert off). The help line of **Notification when done** says so. The daemon reads `RingAlert.inIsland` after `rang`; covered by `tests/dune-styles.test.js`.

### Removed

- The last-seconds sheet and everything that only served it: `Lifecycle.closing`, `DuneAlert.peek`, the early opening in `RingAlert`, the countdown row of `PourFace`, and in `PourMotion` the single grains (`leakAt`, `LEAKS`, `PEEK_S`) and the half-open state. `PourMotion.stateAt` now counts from the ring: `stateAt(t, stopAt, fall)`.

## 2.1.0 - 2026-11-30

### Changed

- **The Island pour now opens the real DMS Island** instead of drawing a copy over it. The sheet takes the Island's own colour, blur, shadow, corners and notch, whatever the theme. DMS 2.1 has no plugin interface for the Island, so, like Shelf, Sands lends its face to the Island's power menu slot for the length of the alert and gives it back afterwards. Every internal it uses is checked first; a DMS that renames one keeps the plain dune. The sheet stays open until **Stop**, **+1 min** or **+5 min**: an outside click does not close it, and it opens again once the Island is free if something else took it. The glass chamber now sits an even 6 px from the sides and the bottom, its corners following the sheet's. DMS 2.2 brings an official interface (see ROADMAP). Face in `components/alert/PourFace.qml`, lend and give back in `DuneWindows.qml`, lookup in `RingAlert._island`; covered by `tests/qml/tst_pourAlert.qml`, preview `scripts/preview/pour.qml`.

### Added

- Settings, *Alerts & sounds*: **Sheet opacity**, under **Pour out of the Island** and shown while it is on (`pourOpacity`, 40 to 100 %, default 95). The top of the open Island keeps its own look; the sheet turns this solid above the sand. Found by the search ("opacity", "opacité") and reported in the diagnostic report. Rule in `DuneStyles.sheetAlpha`; covered by `tests/dune-styles.test.js`, `tests/settings-search.test.js`, `tests/settings-sections.test.js` and `tests/qml-page/tst_alertRows.qml`.

## 2.0.0 - 2026-11-30

### Added

- **Last grains pours out of the Island.** On a screen with an Island on its top edge, the Island opens halfway for the last 10 seconds (a large countdown, the timer's name, grains falling one by one), then opens at the ring: its sand runs through its bottom edge down the whole screen and heaps into the dune, and the emptied sheet folds down to the name and three buttons, **+1 min**, **+5 min** and **Stop**. Stopping, or adding time, sends the sand back up and closes the Island. DMS has no plugin interface for the Island, so Sands draws its own sheet over it from the Island's place, size and colour, read through DMS internals that are each checked first: a DMS that renames one, a screen without an Island, an Island already open or on another edge, and Reduce motion all keep the plain dune. Pure motion in `components/alert/PourMotion.js`, view in `PourScene.qml`, windows in `DuneWindows.qml`; covered by `tests/pour-motion.test.js`, `tests/qml/tst_pourAlert.qml` and `tests/lifecycle.test.js`; preview `scripts/preview/pour.qml`.
- Settings, *Alerts & sounds*: **Pour out of the Island**, a switch under the **Last grains** card, on by default so nothing changes for a saved setup (`pourFromIsland`). Its help line says when the sand pours (a DMS Island on the top edge of the screen, open halfway for the last 10 seconds). Off: the plain dune, and the Island does not open before the ring. Under DMS's *Reduce motion* the line says the plain dune is drawn. Shown only with Rising dune and Last grains; **Test the alarm** shows the pour. The card itself is back to one short line, like the two others. Found by searching "island", "pour" or "île", and reported in the diagnostic report. Rule in `DuneStyles.pours`, text in `DuneStyles.pourNote`; covered by `tests/dune-styles.test.js`, `tests/settings-search.test.js`, `tests/settings-sections.test.js` and `tests/qml-page/tst_alertRows.qml`.
- Settings, *Appearance*: **Time journal** (Strata or Threads) and **Favourites** (Three glasses or Rows) choose the two looks of the panel, which existed without a way to pick them. Saved as `journalLook` and `favouritesLook`; the defaults stay Strata and Three glasses. The daemon reads them live, as it reads the hourglass style, and the panel hands them to its views, so a choice shows without a restart; a damaged value draws the default (`Variants.clean`). Found by the search ("strata", "threads", "rows", "semaine", "épinglés") and reported in the diagnostic report. The pending *Look* preset row is dropped from `Sections.js`: these two lists are its "own mix". Covered by `tests/qml-page/tst_panelLooks.qml` (from the row to the view), `tests/settings-sections.test.js` and `tests/settings-search.test.js`.

### Changed

- Settings: **Automatic detection** and **Prefix** moved from *Timers* to **Launcher**, above the switches of the Timers row: everything about the launcher is in one section. *Timers* had nothing else, so it leaves the rail until a timer setting lands; the page now opens on *Launcher*. **Animate the sand** hides with the other row switches while *Timers in the launcher* is off (it only animates the cards of the row), and *Timers in the launcher* says it needs a DMS with live launcher sections. Saved keys, values and defaults unchanged. A test now fails when the rows of a section are not in the order of the table in `Sections.js`; the overlap scene also measures *Getting started* and *Launcher*.
- Settings, *Alerts & sounds*: the rows are sorted into three titled groups, with **Test the alarm** above them so a choice can be tried without scrolling. **On screen**: Visual alert, Rising dune style, Pour out of the Island, Show on, Show the visual alert, Show above full screen, Notification when done. **Sound**: Sound, Sound file, Play sound, Volume, Gentle alarm, Alarm duration, Final countdown ticks. **Special cases**: Respect Do Not Disturb, Ring after sleep. The style cards now sit right under the kind cards. Two help lines are plainer (*Show the visual alert*, *Ring after sleep*), and the search no longer reads "Wind dune and Flat wave are not available yet" for *Rising dune style*. Saved keys, values and defaults unchanged. New `components/settings/GroupTitle.qml`; covered by `tests/qml-page/tst_alertRows.qml` (every row sits in the order of the table, under its title) and `tests/settings-sections.test.js`.
- Guide and README: the settings tables follow the page, one per section with the rows in page order and the conditions that show or hide a row; the visual alert rows, which the guide table lacked, are in it.
- Settings: the *Advanced* section is now **History**. It holds one thing, the button that erases the journal and the favourites, and nothing advanced. Same place in the rail, same logo, same row.
- Settings, *Alerts & sounds*: the **Preview** button under *Sound* is now **Play sound**, which says what it does next to *Test the alarm* (the sound and the visual alert). It has a name for screen readers, and the search finds the *Sound* row under "play sound", "listen", "écouter" and still "preview".

## 1.7.1 - 2026-11-26

### Fixed

- **Each ring leaked a process when `notify-send` is missing.** A helper that never starts sends neither *started* nor *exited*, so the notification `Process` was never freed; it now is.
- Two tests could not fail: the motion checks passed on `NaN`, and the `markNotified` check never tried a list that already held the id.

### Changed

- A cleanup pass over the whole repository, with no change to behaviour or looks: unused code, ids, options and helpers removed (about 650 lines fewer), the tests share the harness helpers instead of their own copies, and comments and docs brought up to date.

## 1.7.0 - 2026-11-20

### Added

- Settings, *Alerts & sounds*: **Ring after sleep**, a list of the choices Never, 1, 5, 15 and 60 min, default 5 (`wakeRingMinutes`). Found by searching "sleep" or "veille". Covered by `tests/qml-page/tst_alertRows.qml` and `tests/settings-search.test.js`.
- The *Timers* row of Spotlight (Super+Space), logic and wiring: `"launcherSection": true` in `plugin.json` (DMS floor unchanged; a DMS without live launcher sections ignores it and nothing changes) and `getSectionItems(query)` in `TimerLauncher.qml` with its header (« Minuteurs » / « Timers » by the DMS language, Material `timer` icon, « Minuteurs · N » once timers are hidden), priority 1.5 and a first card. The pure rules are in `components/launcher/Section.js`: ringing, then running by nearest end, then paused, then favourites; 4 places then a « +N » card counting only the hidden timers (it opens the 5th); favourites fill the free places, at most 3, never one already running; the ringing card takes the selection with an empty query only; the order only changes when a timer appears, disappears or changes state. The daemon asks DMS to refresh the row on `timersChanged` (never from the clock), and only once DMS has called `getSectionItems`: every DMS declares `requestLauncherUpdate`, and one without live sections would run the open search again, so there it is never fired; favourites are read from the history after a change, never per query. Without the timer service the row stays hidden and `SND-W012` is written once, which `scripts/diagnose.sh` prints on its own line. New settings section **Launcher**: Timers in the launcher, While searching, Favourites in the row, Animate the sand (all on, found by the search in English and French, reported in the diagnostic report). Covered by `tests/launcher-section.test.js`, `tests/qml-page/tst_launcherSection.qml`, a fourth check of `tests/qml-daemon` (no refresh before the row is asked for, then one per list change), `tests/diagnose.test.sh` and the settings tests.
- The cards of the *Timers* row of Spotlight (`components/launcher/`). Collapsed: a small hourglass of the panel (no halo, no shadow, no frost), « Pâtes — 12:34 » in tabular digits, then the end time (DMS 12/24 h setting) or a pause icon; a favourite is a full, still hourglass with its duration, dimmed, and Enter starts it; « +N » opens the 5th timer. Ringing: an empty top bulb, the overrun « +0:42 » in red, one soft pulse, a stop button (Enter stops, a click opens). Open (Enter or a click): a large hourglass, the name and time, icons for the end, the duration, the notice and the sound (a click mutes or unmutes the timer), round icon buttons pause / restart / stop, −1 / +1 / +5 chips, or when ringing stop, three snooze chips (the last used first) and restart; the name is renamed by a click or F2 (Enter or a click elsewhere keeps it, Esc cancels, emoji dropped, an empty name refused); « Autres minuteurs » lists the other timers as mini-cards, a click opens one. A stopped timer stays in place for 5 s as « Stopped · Undo » (Enter undoes); if the launcher closes first, a DMS toast shows `dms ipc call smartTimer undo`. Keys from the search field: Tab enters the controls, Space pauses only from the controls, Esc stays DMS's. Every control has a tooltip and a name for screen readers; chips can now take the keyboard focus. The open card grows with a small spring overshoot, the hourglass turns over on a restart and on added time, and the sand flows while the launcher shows; Reduce motion or *Animate the sand* off freezes it all and stops the hourglass clock. Covered by `tests/launcher-card.test.js` and `tests/qml-page/tst_launcherCard.qml`; preview `scripts/preview/launcher-section.qml` (was `launcher-section-shot.qml`) with variants.
- `Strings.js`, the groundwork of a French and English interface, not wired in the views yet: every sentence of the pure modules under one key in an English and a French table, `tr(key, lang, ...args)` with `%1` templates and an English fallback, and `langOf(locale)` (`fr_FR`, `fr-CA` → French; anything else → English), the language DMS uses. `Preview`, `Guide`, `Commands` (its preview words leave `lang/*.js`), `KnownDurations`, `Retired`, `Notifications` and `IpcReplies` read their words from it and take the language as an optional last argument, so the English they give today is unchanged. Covered by `tests/strings.test.js` (same keys and placeholders in both languages, no emoji, every key asked for exists) and French cases in the module tests.
- Natural language: fractions of an hour (`dans 1/4 d'heure`, `1/2 h`, `3/4 of an hour`), approximations dropped next to the time (`dans 1h à peu près`, `about 20 min`, `20 min-ish`, `environ`), `6:15 p.m.`, punctuation trimmed from the ends of a name (`Timer: 10 min, pâtes !` is *pâtes*) and emoji removed from it. `TimeParser.parse()` is now a list of named stages, and its words live in the language packs `lang/en.js` and `lang/fr.js`, whose union builds the regexes. `dans 1/2 heure` no longer reads as two hours. Covered by `tests/parser.test.js`, which also runs its cases with each pack alone.
- Known durations for a name typed without a number, not wired yet: `KnownDurations.suggest("timer pâtes", { recents, history, entries, lang })` gives `{ ms, source, name, icon, text }`, « Pâtes — 10 min (durée habituelle) » / « Pasta — 10 min (usual time) ». The user's latest duration for that name (the recents, which hold what the user typed, else the history, a snooze record never counting) comes first (`source: "mine"`), then their own entries, then the built-in table (`"table"`). Accents, case, emoji and plurals (« pâte », « oeufs durs ») are ignored; the trigger word sets the language when none is given. Covered by `tests/known-durations.test.js`.
- `Commands.js`, the launcher commands on running timers, not wired yet: `parseCommand` (`timer +5`, `timer -2 pâtes`, `pâtes +1h30`, `pause pâtes`, `reprendre`, `resume tea`, `snooze 10`, `renomme pâtes en riz`, `rename tea to infusion`, `thé = infusion`), `resolveTarget` (no name: the ringing timer, else the one ending first; a name: that one) and `previewCommand` (« +5 min à Pâtes (finit à 18:47) », with the 10 s floor). Covered by `tests/commands.test.js`.
- Daemon calls for the launcher card: `pauseAll` / `resumeAll` (one save for every timer; `dms ipc call smartTimer pause` and `resume` use them), `rename(id, name)` (emoji dropped, cut to 60 characters, an empty name refused), `toggleMute(id)` (saved with the timer: a muted timer still rings with its dune and notification, without sound; with the alert set to "only when muted", its dune shows), and `undoRemove(id)`: a stopped timer that was running or paused can be brought back for 5 s, also with the new `dms ipc call smartTimer undo`. The `timersChanged` signal of the timer list (only on a change, never from the clock) and `removedChanged` are the launcher's cues. `Timers.stripEmoji` / `cleanName` remove emoji from a name (a name of emoji only becomes « Minuteur » / « Timer »). Covered by `tests/lifecycle.test.js`, `tests/timers.test.js`, `tests/daemon-text.test.js` and a third run of `tests/qml-daemon` (muted ring, rename, undo within and after 5 s, pause all, one list change per action).
- Settings: a **Getting started** section, first in the rail, as in Orbit. It says the widget must be in a bar to see any timer (a red-edged callout, or a check once a bar holds Sands), then four steps: add the widget, start a timer, watch the pill, click it; and a button to the full guide. The page opens on it while the widget is in no bar (`components/settings/Placement.js`, read only from `SettingsData.barConfigs`), else on Timers. Search finds it under « add widget », « tutorial », « ajouter barre »… The README now names DMS 2.x's **Bar widgets** page. Covered by `tests/settings-sections.test.js`, `tests/settings-search.test.js` and `tests/qml-page/tst_sections.qml`.
- Diagnostics wiring: `dms ipc call smartTimer diagnostics` (report on request, CPU measured only then), the "Copy report" row in Help (`wl-copy --sensitive` through stdin, fallback `dms clipboard copy`, guided message when neither exists) with a GitHub mark that opens a new issue on click only (constant address, nothing prefilled), `scripts/diagnose.sh`, the `bug.yml` issue form, and event codes logged on a failed ring sound, a failed notification helper, unreadable saved timers and an unparsed IPC text. Covered by `tests/report-row.test.js`, `tests/diagnose.test.sh`, `tests/qml-page/tst_copyReportMark.qml`, `tests/qml/tst_reportCopy.qml` (fake `wl-copy` and `dms` on PATH: text on standard input and never in the arguments, fallback, one hand-over) and the overlap scene (copied, guided message and mark label states). The guided message reuses `HelpNote`, now keyboard reachable. After review: a tool that hangs is stopped after 4 s, an unreadable CPU file no longer blocks the report, the row says when the report was left in the DMS clipboard history, the login and the folders under `/run/media` are hidden, a `key = value` secret is hidden in `scripts/diagnose.sh`, the picture scale mark rule (`icon@2x.png`) is limited to picture extensions, and `scripts/preview/report.qml` is the bench scene of the report service (idle and collecting). Second review: the journal is read with `-o cat` and a line that still has its prefix loses it whatever the language of the date (French and Japanese dates tested), `scripts/diagnose.sh` applies the rules of `diagnostics/Redact.js` in the same order, a host name of two characters is hidden as a whole word, a press on the button during an IPC collection gets that report copied too, and a later press no longer clears the report that waits for the IPC call.
- Settings, *Alerts & sounds*: "Show on" chooses which screen shows the visual alert, dune and halo alike, also for "Test the alarm": All screens (default, as before), Active screen (the one with the focus when the timer ends, asked from the DMS `CompositorService`) or one screen by name. Saved as `alertScreen` (`all`, `focused` or an output name such as `DP-2`); a screen that is unplugged, or a focus the compositor does not report, gives all screens, never none (`AlertPolicy.screensFor`). Found by the search ("screen", "monitor", "écran"). Covered by `tests/alert-policy.test.js` and `tests/qml-page/tst_alertRows.qml`; the layer-shell windows themselves are not covered by a test.
- Settings, *Alerts & sounds*: the visual alert can be chosen. Three cards for the kind (Rising dune, Edge halo, None; Edge halo is greyed with a note and the GitHub mark to the guide when the session has no layer shell), one card per Rising dune style (Last grains, Wind dune, Flat wave), a "Show above full screen" switch for the dune, "Show the visual alert" (Every time, the default, or When sound is off) and a "Test the alarm" button that plays the sound and asks the daemon for one test alert (fake name "Pasta", stops by itself or on a click). The rows save the keys the daemon already read (`alertKind`, `duneStyle`, `duneOverFullscreen`, `alertWhen`), and `RingAlert` reads them again when the plugin data changes, so a choice applies to the next ring. All five rows are found by the search. Covered by `tests/qml-page/tst_alertRows.qml`, `tests/dune-styles.test.js`, `tests/settings-search.test.js` and `tests/settings-sections.test.js`; the layer-shell windows themselves are not covered by a test.
- Settings: an Erase history button.
- Pinned favourites in the panel: the three named timers started at least twice and most often, as "Three glasses" tiles (default) or "Rows", one click or Enter starts one again with the same name and duration; read from the journal when the panel opens only, one `Loader` for the look, the glass turns once (300 ms, none with Reduce motion). The look follows `Variants.js`; the settings rows come later. `History.favourites` also returns the duration of the latest start. A start the daemon refuses is not shown as started; the preview scene is `scripts/preview/favourites-shot.qml`. Covered by `tests/pins.test.js` and `tests/qml-page/tst_favourites.qml`.
- Settings page with a left section rail (option A "Dune"): Timers, Appearance, Alerts & sounds and Help (the launcher examples and the command line moved there from Timers), one section shown at a time, all built with the page, a search bar on top (names, help, synonyms in English and French, typos forgiven; Enter opens the first hit, Esc clears, Ctrl+F or / focuses) that opens the found setting's section and fades a highlight over its row once (150 ms with Reduce motion). The rail becomes a stack under 400 px. Saved keys, values and defaults unchanged. Section logos are drawn as stroked shapes in the theme colour. Not yet: the settings still pending. A pick whose row is hidden by the current state (Prefix, Sound file) highlights the row it depends on, and "Examples and commands" highlights the Help block; the page scrolls the found row into view when it sits in a flickable; Esc only clears a non-empty query and Ctrl+F and / are window shortcuts active while the Sands page is shown (/ is ignored while a text field has the focus). `scripts/preview/rail-scenes.sh` renders the scenes (default, result, no result, narrow, light, dark, Reduce motion).
- Pure logic for the visual alert (`components/alert/AlertPolicy.js`, `HaloMotion.js`): which alert to draw (dune, Edge halo, none) and when (when the sound is off, or every time; hidden over full screen unless allowed), and the finite steps of the Edge halo (rise, 3 beats at 30 Hz, rest; Reduce motion shows the posed rim only). Covered by `tests/alert-policy.test.js` and `tests/halo-motion.test.js`.
- The time journal in the panel: a "This week" screen with the week's time per name, as Strata layers in a glass (default) or Threads bars, one `Loader` so only the chosen look exists, read from the daemon only when the screen opens. Pure logic in `components/journal/Journal.js`, covered by `tests/journal.test.js` and the offscreen layout test `tests/journal-layout.sh` (empty, one, many and very long names, narrow and wide, light and dark, Reduce motion).
- Edge halo scene and alert host (`components/alert/HaloScene.qml`, `DuneAlert.qml`): a 4 px primary rim in 200 ms, 3 beats, then still until dismissed, on every screen through layer shell; the host reads the kind and moment through `AlertPolicy`, holds one scene in a `Loader` that exists only while the alert shows, and offers `ring()`, `dismiss()` and `test()` (fake name "Pasta"). Covered by `tests/qml/run.sh` and `tests/halo-contrast.test.js` (legend contrast 9.5:1 or more on every stock theme).
- Rising dune, style "Wind dune" (`components/alert/WindScene.qml`): the same matte sand as Last grains, blown in from the left edge with a travelling crest and grains that hop on the sand, a 1 px lit edge on the windward slope once settled, hard stop at 2.6 s; the legend shows once sand is behind all of it. Drawn for the saved value `wind`; a style picked while the alert shows starts its own run. `scripts/preview/dune.qml` takes `style=`. Covered by `tests/dune-motion.test.js` and `tests/qml-dune/run.sh` (each style loads its own scene, ends by itself, then no repaint; Reduce motion; 360 px).
- Rising dune, style "Flat wave" (`components/alert/WaveScene.qml`): one flat ridge in the primary colour that springs up past its height and thuds three times, with a rim along the crest, a base line, sand specks, eight round grains and fine sand thrown at each thud, hard stop at 2.4 s; the rim tint is raised until it reaches 3:1 against the primary (`SandTint.cel`). Drawn for the saved value `wave`. Covered by `tests/sand-tint.test.js` and `tests/qml-dune/run.sh`.
- Rising dune scene, default "Last grains", and the wiring of the alert host to the timer engine (`components/alert/RingAlert.qml`, `DuneWindows.qml`, `DuneBand.qml`, `GrainsScene.qml`, `SandTint.js`): when a timer rings, every time by default (the saved moment can limit it to when the sound cannot be heard), a 200 px band of sand rises along the bottom edge of every screen with the name of the timer, a click on the legend stops the ring, and nothing exists at rest. Several timers ending together share one dune named after the last one. Covered by `tests/sand-tint.test.js`, `tests/alert-policy.test.js` and `tests/qml-dune/run.sh`.
- The daemon raises a `noticeDue(id)` signal once per timer shortly before it ends (`components/daemon/NoticeRunner.qml`): one single-shot wake-up armed at `Notice.nextDueAt`, re-armed only when the timer list changes (the `noticeMinutes` setting is read then), nothing armed without an eligible timer. Default 2 min, 0 turns it off, silent; nothing is shown yet. Covered by `tests/qml/run.sh`.
- Pure logic for the three look choices (`components/settings/Variants.js`): the journal, favourites and notice looks, with their keys, allowed values, defaults, English labels and `clean(key, value)`. Covered by `tests/variants.test.js`.
- The daemon keeps each timer that rings in the private history (`HistoryStore`): one record at the ring through `History.js`, nothing while a timer runs or at rest; stopped timers are not kept. Read side on demand only (`historyThisWeek`, `historyFavourites`), `eraseHistory`, and the file and its folder are removed when the plugin is uninstalled (`HistorySweep`, a detached removal once the manifest is gone). Covered by `tests/qml/run.sh` and `tests/history.test.js`.
- "Rising dune" motion model: three sand styles (`grains` default, `wind`, `wave`) with a fallback for unknown values, seeded 30 Hz steps that end by themselves, and the full-screen rule. Approved mockup in `docs/design/rising-dune/`.

### Changed

- The formatting functions (`formatClock`, `formatHuman`, `formatRelative`, `formatTimeOfDay`, `isTomorrow`, `widthTemplate`) moved from `TimeParser.js` to `TimeFormat.js`, which also gets `use24h(setting)` for the DMS 12/24 h choice; `TimeParser.js` re-exports them for now, so nothing changes for its callers. `Plans.js` uses the parser's `normalize` instead of its own copy. Covered by `tests/time-format.test.js`.
- The offscreen renders are no longer in git: `out/` is ignored, and `scripts/preview/shots.sh` writes there by default from any folder. Covered by `tests/preview-out.test.sh`.
- Taking time off a timer stops at 0:10 instead of being refused below one second: « pasta −5 » with 3 min left gives 0:10, and the −1 min button and the panel wheel work until 0:10.
- Docs: README and GUIDE share one *Privacy* list naming every program Sands starts, checked against the code by `tests/docs-privacy.test.js`; the launcher *Timers* row, its settings and its DMS requirement are documented.

### Fixed

- A timer that rang long before was written again to the journal and notified again each time another one ended, when its notification had been closed or notifications were off. The engine now names the timers that have just rung (`Lifecycle.expire` gives their ids) and only those are journaled and notified. Covered by `tests/lifecycle.test.js`.
- A second timer ending while the first one rang raised no dune. The daemon now emits `rang(ids)` for each new ring and the dune (or the halo) rises again with the latest name; the end of the ring still takes it down. Covered by `tests/qml/tst_haloAlert.qml` and `tests/qml-daemon/run.sh`.
- A timer that ended during sleep or while the shell was off follows one rule, at startup and on wake (`Lifecycle.settle`): if it ended less than *Ring after sleep* ago it rings as usual, otherwise it gets no sound and no dune, only a notification ("Pasta finished at 02:14") and its journal line; it stays in the list as done. Before, such a timer stayed ringing silently and was never written to the journal. The state is saved as soon as a restart finds one ended, so a second restart neither journals nor announces it again. Covered by `tests/lifecycle.test.js` (an 8 h jump) and `tests/qml-daemon/run.sh`.
- A timer named in lower case (« thé », from the IPC or the panel) showed « thé — 3:35 » on its Spotlight card while the rows under it wrote « Thé · 4 min ». A timer's name is now shown with a first capital everywhere it is written (`Timers.displayLabel`: cards, bar, panel, notifications, `list`, status), and a favourite card does the same. The history still keeps the name as typed (`Timers.savedName`), so a « thé » saved before and after this stays one favourite and one line in the week. Covered by `tests/timers.test.js`, `tests/history.test.js`, `tests/launcher-section.test.js` and `tests/launcher-card.test.js`; the `four` variant of `scripts/preview/launcher-section.qml` now types its names in lower case.
- The manual install cloned into a folder DMS does not read (the old shell folder, named after the display name): the README and CONTRIBUTING now clone into `~/.config/dms/plugins/smartTimer`, the folder named after the plugin id. `tests/docs-paths.test.js` fails on any other plugin install path in the docs and the scripts.
- Quickshell crashed when the settings page switched to "Alerts & sounds". The page no longer builds a section on demand: all five are built with the page and only shown or hidden, as before the rail. Cause not proven (a `Loader` with a deferred Popup is suspected); covered by `tests/qml-page/tst_sections.qml`.

### Removed

- The Alex integration: Sands no longer publishes a `timerFinished` event when a timer ends (added in 1.6.0) and no longer reads or changes the end mode of another plugin. A timer always ends the same way: sound, visual alert and notification, each as its own switch in *Alerts & sounds* says. The end-of-timer mode is gone from the look choices; an `endMode` or `timerEndMode` key saved by an older Sands is dropped silently at start (`components/daemon/Retired.js`), so the default applies. The 1.6.0 mockup in `docs/design/alex-row/` goes too. Covered by `tests/retired.test.js`, `tests/variants.test.js` and `tests/qml-daemon/run.sh`.
- The end actions and their launcher words (Power off, Sleep, Stop the music, your own commands, « 45m film off »): nothing ever ran them, so they go instead of staying a promise. `EndActions.js`, `LauncherWords.js` and their rows in *Timers* are gone, and nothing replaces them: the search no longer finds them. At the first start of 1.7.0 the saved `personalActions` and `actionWords` keys are erased, a saved timer that carried an end action ends as any other, and one toast, « End actions removed » (« Actions de fin retirées » in French), says so only if you had some; it never shows again (`endActionsRetired` in the plugin state). Covered by `tests/retired.test.js`, `tests/settings-search.test.js`, `tests/settings-sections.test.js` and `tests/qml-daemon/run.sh`.

## 1.6.0 - 2026-10-11

### Added

- `dms ipc call smartTimer snooze <minutes>`: restarts the first ringing timer for 1 to 120 minutes (0: 5 minutes, like the notification button; out-of-range values are clamped). Always answers JSON, `{"snoozed":false,...}` when nothing rings, with no state change. `Snooze.forIpc`, covered by `tests/snooze.test.js`.
- One "timer finished" event for Alex at the ring (`AlexBridge.js`): published once per ended timer through `PluginService.setGlobalVar` (key `timerFinished`, fields `kind: "timerFinished"`, id, label capped at 60 characters, end time) and only when Alex is loaded; without Alex nothing is called and nothing changes. Sands keeps showing its own alarm, sound and bar pill. Several timers ending in the same tick write the key once each (a late reader sees the last). Covered by `tests/alex-bridge.test.js`.
- Pure parser for focus-cycle and chained-timer phrases (`Plans.js`). Not wired to any view yet; covered by `tests/plans.test.js`.
- Pure logic for the end-of-timer actions and the free launcher words (`EndActions.js`, `LauncherWords.js`). Never wired, removed in the next version; covered by `tests/end-actions.test.js` and `tests/launcher-words.test.js`.
- Pure logic for the time journal and the favourites (`History.js`). Not wired to any view in this version; covered by `tests/history.test.js`.
- History file store (`components/daemon/HistoryStore.qml`): one private file (0600 in a 0700 folder), written only when a timer ends, erasable, removable at uninstall. Not wired in this version; covered by the offscreen test `tests/qml/run.sh`.
- Pure logic for known durations: the built-in table and the user's own durations (`KnownDurations.js`). Not wired to any view yet; covered by `tests/known-durations.test.js`.
- Pure logic for the notice before the end and the snooze choices (`components/daemon/Notice.js`, `components/daemon/Snooze.js`). Not wired to any view in this version; covered by `tests/notice.test.js` and `tests/snooze.test.js`.
- `dms ipc call smartTimer status` prints the timers as JSON for scripts (remaining seconds, phase), built on call only (`components/daemon/Status.js`). Covered by `tests/status.test.js` and `tests/daemon-surface.test.js`.
- Anonymous diagnostics module: an in-memory log of codes and an allowlisted report, with no name, path or command line, written to nothing on disk (`diagnostics/`). Not wired to any view in this version; covered by `tests/diagnostics.test.js`.
- Pure sections table and search index for the settings page (`components/settings/Sections.js` and `Search.js`). Not wired to any view in this version; covered by `tests/settings-sections.test.js` and `tests/settings-search.test.js`.
- Design mockup and spec of the "Copy report" row in the settings Help section, with a GitHub mark that opens a new issue (`docs/design/copy-report.md` and `docs/design/copy-report/`). Design only: no code change.
- Design mockup of the "when a timer ends" row in Sands settings: three choices, greyed without Alex, narrow form (`docs/design/alex-row/index.html`). Design only: no code change.

### Changed

- Settings page: Sands' own switch and list rows (`components/settings/`) replace the DMS ones, so titles and descriptions wrap before the control and nothing is drawn under it at the narrowest real width. Saved keys, values and defaults are unchanged; `scripts/preview/settings-overlap.qml` fails on any overlap. A list row (Hourglass, Sound) now always puts its list under the title at full width, where DMS put a 200 px list beside the title on a wide page.

### Fixed

- No em dash in the timer-finished notification title and in the IPC replies: a plain hyphen with spaces instead (`components/daemon/Notifications.js`, `components/daemon/IpcReplies.js`, `components/daemon/PlainText.js`). The dash scan covers every `components/` file and the `list` reply. Covered by `tests/daemon-text.test.js`.

## 1.5.1 - 2026-10-09

### Changed

- The bar pill's final-countdown beat now ticks at 30 Hz instead of 60 Hz (the bell swing keeps 60 Hz): half the bar redraws during the last ten seconds, same beat. Offscreen bench, pill in its final countdown: 0.36 % → 0.21 % of one core (below the noise of this bench). Nothing animates while idle.

### Fixed

- 1.5.0 was published without the idle-timer change (the pill's final-countdown beat stayed at 60 Hz). 1.5.1 ships it; the rest is documentation (launcher picture, test counts).

## 1.5.0 - 2026-10-09

### Added

- **A more natural launcher** (Win + Space), in English and French, nothing sent anywhere:
  - **Natural durations**: `timer 20m pâtes`, `timer 1h30 réunion`, context words kept in the name (`timer cooked 25m`), and a bare number after a word as minutes up to 180 (`pasta 12`). A bare number alone is never a timer. A unit one letter off is read (`20 mni`, `1 heur`, `20 minuts pasta`); names are never corrected, and real words (`3 jours`, `2 hors`) stay words.
  - **Natural clock times**: `wake me up at 7`, `réveille-moi à 7h`, `until 6pm`, `tonight at 9`, `ce soir à 9h`, `tomorrow at 8`, `demain 8h`, `noon`, `midi`, `minuit`, `7 du soir`, `7 in the morning`. A bare hour after `at` / `à` is the next occurrence within 24 h; `tomorrow` is the next calendar day. `8h` alone lists both readings (8 h timer, then 08:00) and nothing starts before Enter.
  - **One-line preview** under what you type: `Pasta · 12 min · ends 12:42`, `Wake up · at 07:00 tomorrow`, `Timer · 12 min · ends 12:42` (no name), with `Rings in/at …` below.
  - **Unknown words**: a timer keyword with nothing readable shows `Unknown word « … »` and Enter opens the guide.
  - Documented in the new guide sections *Natural phrases* and *What the launcher shows*, and in the README *Launcher syntax*. Per-keystroke cost of the parser: not measured.
  - Delivered in four parts: durations, clock times, preview and documentation.
- `sounds/` with the two rings (41 KB), and `tools/sounds/`, the script that renders Hourglass bit for bit (python3 and ffmpeg).
- Offscreen preview scenes in `scripts/preview/` (pill, panel, hourglass, four timers) rendered from made-up timers, with reference pictures and a compare script, so refactors can be proven pixel-identical. Development tooling only: the plugin loads nothing from it and nothing changes for users. See *Offscreen previews and bench* in `CONTRIBUTING.md`.

### Changed

- The panel code is split by role (hourglass and gestures, clock, controls, other timers, frost): no change in look or behavior, checked pixel for pixel against the offscreen references. The frost layers and the list of other timers are now built only while they are visible.
- Internal: `components/Hourglass.qml` (33 KB) is split into short single-role files in `components/hourglass/` (geometry and frost shapes in tested `.js`, one canvas per layer, the two Glass of Time layers loaded only in that style, one clock Timer). No visible change: all offscreen preview scenes match their references pixel for pixel, and no animation loop was added.
- Internal only: `TimerWidget.qml` (19 KB) is split by role into small files in `components/` (horizontal and vertical pill, glyph, name, time, badge, motion clock, hover, clicks). The pill scenes are byte-identical to their reference pictures (panel scenes within their tolerance), and the pill's timers and animations are unchanged (nothing runs at rest). See *Project layout* in `CONTRIBUTING.md`.
- The default alarm is now **Hourglass**, a soft four-note glass ring made for Sands, instead of the freedesktop alarm clock. **Silt Chime**, a short bell (CC0), is the second choice in *Sound*.
- The former default is now a normal entry in the list of installed sounds. A sound you picked yourself keeps playing; only an unset *Sound* (or the former "Alarm clock (default)") now plays Hourglass.
- A lighter download: the README and guide images weigh 1.62 MB instead of 1.97 MB (-18 %). PNGs are recompressed without any pixel change; the two animations (`freeze.gif`, `flip.gif`) use a light lossy GIF pass whose largest per-frame difference is invisible (worst frame 49.8 dB PSNR). Names, sizes, frame counts, delays and looping are unchanged.
- Internal: `TimerDaemon.qml` (27 KB) is split by role into `components/daemon/` (persistence, sounds, end notification, `dms ipc` commands) with its pure rules in tested `.js` files. Behaviour is unchanged: same IPC answers, alarm, notification and saved state, and nothing new runs at rest. A small test (`tests/daemon-surface.test.js`) checks that every daemon member the views read is still declared.

## 1.4.3 - 2026-10-03

### Changed

- When something can't be done, Sands says why in a short note at the top of the open panel (or a DMS toast when the panel is closed), with a GitHub mark that opens the matching section of the guide. The note fades after 4 seconds, and no timer runs while it is hidden.
  - `4x 1h` with fewer free places starts what fits and says *Started 2 of 4*.
  - An alarm that made no sound says *The alarm made no sound* and points to the new guide section *If the alarm makes no sound*.
  - A sound preview that fails says *Could not play this sound*.
- `dms ipc call smartTimer start` answers how many timers started (`Started: 10 of 20 × …`) and why none did (`Not started: …`).

### Fixed

- The alarm was silent with the default sound: the settings dropdown saved its label (`Default (alarm clock)`) instead of an empty value, and Sands tried to play a file by that name. Any value that is not a full path now plays the default alarm.

## 1.4.2 - 2026-10-02

### Security

- At most 50 timers run together, and `4x 1h` is saved in a single write instead of one per timer.
- `dms ipc call smartTimer add` can no longer push a timer past 100 hours.
- `pw-play` gets `--` before the sound path.
- A query longer than 200 characters is answered at once with a short note instead of being parsed (a 20,000-character text took 165 ms before, 0 ms now), and a label keeps its first 60 characters.

### Changed

- Nothing is refused silently: a launcher query Sands can't read, `99x` (now clamped to 20), a full timer list or an out-of-range `add` show a short message with a link to the *Syntax* section of the guide.

### Fixed

- The pill stops moving while the session is locked or the screens are off; the alarm sound still rings.

## 1.4.1 - 2026-10-02

### Changed

- The timer logic (time left, progress, recents ranking) moved out of the daemon into `Timers.js`, with 25 tests; nothing changes on screen.
- Documentation split into `README.md`, `docs/GUIDE.md`, `CHANGELOG.md`, `ROADMAP.md` and `CONTRIBUTING.md`.

### Fixed

- `Space` really pauses and resumes the timer shown in the panel. It is a window shortcut now: DMS gives the keyboard focus to its own popout container, an ancestor of the panel, and a key event only travels upwards, so a `Keys` handler on the panel never saw it.

## 1.4.0 - 2026-10-01

### Added

- Repeat a duration: `4x 1h`, `4* 1h`, `1h x4` start four timers (up to 20) and count once in your recents.
- `timer stop` in the launcher cancels directly, or asks which timer when there are several.
- `Space` pauses and resumes the timer shown in the panel.

### Changed

- Clicking the hourglass plays a spin-and-hop animation instead of restarting the timer. Restart stays on its button.
- A ringing alarm nobody answers stops moving after the *Alarm duration*, like its sound: the pill stays red but no longer redraws the bar.
- The panel follows the theme more closely (text on the main button, frost color and crystals, clock and icon sizes). The frost stays an ice blue, but darker on a light theme.
- Declared dependencies: `pw-play`, `libnotify`, `glib2`.

### Fixed

- The *Stop* button text uses the theme's `onError` color (it was an unknown token).

## 1.3.0 - 2026-09-26

### Changed

- Ultra light: the open panel no longer makes the whole shell redraw at the display rate. Open panel 87 % → 6.5 % of one CPU core, paused panel 105 % → 3.9 %. Same motion as before.
- A ringing alarm left alone no longer keeps the shell busy: the pill breathes at 30 fps and redraws only the bar.
- The settings examples show both input languages.
- With *Reduce motion*, the frozen aura no longer breathes.

### Removed

- The *Language* setting and the `lang` command: the interface is in English only. The launcher still understands English and French.

## 1.2.1 - 2026-09-26

### Changed

- *Reduce motion* is honored everywhere: no beat or bell shake in the pill, still frost crystals, and no frames at all while a paused hourglass stands still.
- Code comments and test output in English only.

### Added

- A *Privacy* section in the documentation.

## 1.2.0 - 2026-09-26

### Added

- *Hourglass* setting: *Classic*, or *Glass of Time* (a nod to Steven Universe). Sand, freeze and flip behave the same.

## 1.1.0 - 2026-09-24

### Added

- First release: natural-language timers in French and English from the launcher, the bar pill with its ring, the floating hourglass that freezes when paused and flips on restart, several named timers with their own theme color, timers that survive a restart.
- Progressive ringing, a final tick, Do Not Disturb, a notification with Stop and +5 min, `dms ipc call smartTimer …` commands.
