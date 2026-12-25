<!-- Records user-visible Trickpad releases in reverse chronological order.
     Entries are written in the imperative, following Keep a Changelog: the
     Added/Changed/Fixed heading supplies the tense, so the bullet does not.
     Entries follow the Google developer documentation style guide. Use clear,
     concise US English for a global audience, with active voice, familiar
     words, and unambiguous sentences. A reader decides from this file whether
     an update affects them, and many do not read English as a first language.

     Lead with what changed for the reader, not with the mechanism behind it.
     Keep the voice neutral: no "you" or "your", and no claim about the state
     of a reader's own Mac, which this file cannot see. -->

# Changelog

## 0.14.3

Released 2027-01-02.

### Added

- Bind a gesture on both Magic Mouse and trackpad with `[SHARED]`, or in one app with `[SHARED."App"]`, and override individual gestures in a device table. Versions before 0.14.3 skip these bindings.

### Changed

- Make the menu bar bindings list shorter and narrower. This list opens from the row that shows how many bindings are loaded. A binding that is the same on both devices appears once, under **Mouse and Trackpad**, and actions line up in their own column. Rows use shorter gesture names, macOS key symbols, and app names for URL bindings, and show the full URL or note when the pointer rests on a row.

### Fixed

- Make one-finger hold-taps and three-finger swipes work the same way on smaller trackpads, such as those in many MacBooks, as on a Magic Trackpad. On a smaller trackpad, hold-taps worked only with the fingers closer together, and a shorter movement could trigger a swipe.
- Shorten the pause after a click on an app that has stopped responding. Trickpad could hold the click for about 1.5 seconds. An app that is slow to respond may get global bindings instead of its own.
- List terminal coding agents under **Manage with Agent** when their folder is added to `PATH` only in `~/.zshrc`, such as the Codex CLI from the ChatGPT app.
- Stop a single-tap binding with `defer = true` from running after **Reload Settings** or **Turn Trickpad Off** while waiting for a second tap.
- Speak the text of a `say:` binding even when it matches a built-in action name. Previously, `say:Next Tab` switched tabs instead.

## 0.14.2

Released 2026-11-30.

### Added

- Add Claude and ChatGPT to **Manage with Agent** when their desktop apps are installed. Each opens a new session with the Trickpad settings folder attached and a starting prompt ready to send.

### Changed

- Group **Manage with Agent** into **Apps** and **Terminal** sections.

### Fixed

- Fix a crash at startup when Trickpad is opened from a terminal that sets `DYLD_LIBRARY_PATH`.
- List terminal coding agents under **Manage with Agent** when they are installed in a folder the login shell does not search.
- Open the "Configure with an agent" section of the documentation from **Read the Setup Guide**, instead of the product homepage.

## 0.14.1

Released 2026-10-10.

### Changed

- Show a popover explaining which binding needs the clipboard when macOS asks whether Trickpad can read it. Click the popover to open the clipboard permissions page in System Settings.
- Show a popover when a URL binding that uses `{{clipboard}}` cannot run because Trickpad's clipboard access is set to Deny. Click the popover to open the clipboard permissions page in System Settings.

### Fixed

- Read the clipboard only for URL bindings that use `{{clipboard}}`. Trickpad read it for other URL bindings too, but never used it.
- Fix a crash that could happen when macOS asks whether Trickpad can read the clipboard.

## 0.14.0

Released 2026-09-23.

### Added

- Add `menu:` bindings. They choose a command from the menu bar of the app under the pointer. Write the full path, such as `menu:File > Save`, or only the title, such as `menu:Save`. With only a title, Trickpad uses the first match. Capitalization and accents do not matter.
- Show a popover below the Trickpad menu bar icon when a binding cannot run. The popover names the binding and the reason. When the fix is in the settings or System Settings, click the popover to open them.
- Suggest the closest menu title when a menu binding has a typo.
- Accept `backslash` as a key name.

### Changed

- Make sound names case-insensitive, like gesture and key names. For example, `sound:glass` plays Glass.
- Play the alert sound when a menu command cannot run. If the command is part of a sequence, skip the steps after it.
- Show a Trickpad popover instead of the macOS dialog when no app can open a URL binding's link.

### Fixed

- Fix three-finger swipe left and right bindings on the trackpad, which did nothing while the pointer was over a Safari or Firefox window.

## 0.13.0

Released 2026-09-02.

### Added

- Add Fn to keyboard shortcut actions. Use `fn`, `function`, or `globe` with another key, such as `fn+space`.

### Changed

- Keep a keystroke bound to a physical click held until the click ends. If the click becomes a drag, then Trickpad releases the keys and restores the native drag.

## 0.12.1

Released 2026-08-23.

### Fixed

- Make apps recognize `middle-click` and `mouse-3` through `mouse-32` actions from physical click gestures regardless of which app opens first. Apps opened after Trickpad could previously miss the remapped click.

## 0.12.0

Released 2026-08-22.

### Added

- Add 30 mouse-button actions, `mouse-3` through `mouse-32`. A tap sends one press and release. A physical click holds the selected button through drags until the click ends. `middle-click` remains an alias for `mouse-3`.
- Add the `fn_` gesture prefix for actions that run only while Fn is held. Use it to add another action to a gesture without replacing its ordinary binding, or to make the gesture available only with Fn.

### Fixed

- Prevent large edge-click regions from taking over space used for ordinary clicks. Edge regions now stop at 0.25 and corners at 0.20. Higher values use the maximum and appear as warnings instead of skipped settings.

## 0.11.0

Released 2026-08-18.

### Added

- Add built-in actions for the system function keys. The new actions are `play-pause`, `next-track`, `previous-track`, `mute`, `volume-up`, `volume-down`, `brightness-up`, `brightness-down`, `keyboard-backlight-up`, and `keyboard-backlight-down`. They send the same functions as the keys on an Apple keyboard.
- Add hold-tap gestures that hold two or three fingers still and tap with another finger. `hold-two-tap-left`, `hold-two-tap-right`, and `hold-two-tap-between` work on both devices. `hold-three-tap-left` and `hold-three-tap-right` work on the trackpad.
- Add `inherit = false` for application tables. It stops one application from using the device-global bindings. The table's own bindings still apply.

### Changed

- Make a physical click bound to `middle-click` hold the middle button until the click ends. This supports middle-button drags.
- Move Diagnostics into the About Trickpad menu.

## 0.10.0

Released 2026-08-13.

### Added

- Add sequence bindings that run a list of steps in order. Each step accepts a keystroke, action, URL, script, sound, or speech. Support `wait:MS` steps that pause the sequence. Limit total waits to three seconds per sequence. Require a `script:` binding for longer work.
- Add modifier-only keystroke bindings, such as `left-cmd+right-cmd`, for commands that use modifier keys without a regular key.

### Changed

- Reorganize internal device connection and configuration code to simplify maintenance. The maintenance work does not change existing gesture recognition.

### Fixed

- Make Reload Settings identify gesture names that belong to the other device and explain the Magic Mouse three-finger limit.

## 0.9.1

Released 2026-08-11.

### Added

- Add Check for Updates to the About menu. Trickpad finds a new version and installs it. This replaces downloading and installing a new version by hand.
- Ask once, on the second start, whether to check for updates automatically. The answer can be changed later with Install Updates Automatically in the About menu. Both are off unless they are turned on.

### Fixed

- Stop the page from moving after a bound swipe runs. The page kept the momentum of the swipe and continued to scroll once the action had already run.
- Stop the page from scrolling for a swipe whose fingers do not all land together. A swipe that passed through a lower finger count on the way up did not hold back the scroll.

### Changed

- Replace Get Latest Version in the About menu with Check for Updates. The download page remains available from the documentation.
- Reduce Trickpad activity while fingers rest on a device. Trickpad asked the system about bindings many times each second. It now asks one time for each gesture.

An update installed from the About menu does not bring back the security approval steps from the first install. Those steps apply to a version downloaded by hand.

## 0.9.0

Released 2026-08-10.

### Added

- Add trackpad edge area clicks along the edges or corners. The regions are the four edges, their halves and thirds, and the four corners. Clicking here replaces the native click when enabled. A click in a region with no binding stays a normal click. When bound regions overlap, the most specific bound region wins. Regions are narrow by default to leave ample room for regular use and other gestures. The `trackpad-edge-gesture-depth` setting adjusts how far they reach in from the edge.
- Support mapping any edge or corner of the trackpad to an action with `edge-click` and `corner-click` by omitting an edge section or a corner. A named region wins for its own spot.
- Add double-tap gesture names on both devices. The Magic Mouse has `one-finger-double-tap`, `two-finger-double-tap`, and `three-finger-double-tap`. The trackpad has `two-finger-double-tap` through `five-finger-double-tap`. The action runs on two taps of that finger count inside the Mac double-click interval. A double tap that is bound alone adds no delay to the single tap. To use a single tap and its own double tap together, set `defer = true` on the single tap. Triple taps are not available.
- Add bare swipe names such as `three-finger-swipe`. A bare name binds every direction of that finger count to one action. A directional name such as `three-finger-swipe-left` stays more specific and wins for its own direction.
- Accept the words of a gesture name in any order, on both devices. For example, `swipe-up-three-finger` loads as `three-finger-swipe-up`. The menu and reports show the canonical name.
- Add the `app-expose`, `show-desktop`, and `app-switcher` actions, beside the existing `mission-control`. Each asks macOS for that view directly. No application can intercept them, and they work whether or not the matching keyboard shortcut is enabled.
- Add an Open Docs item to the About menu. It opens the documentation site.
- Show the build commit beside the version in About and in Copy Debug Info for a build that is not a tagged release.

### Changed

- Make trackpad multi-finger click gestures consume the native click, so the click and the action do not both fire. This matches the Magic Mouse click gestures.
- Make the Magic Mouse `two-finger-click` and `three-finger-click` gestures standard. They load without the `experimental-mouse-click-gestures` setting. The setting is no longer needed. A configuration file that sets it keeps loading.
- Play a binding's `sound` before its `say` words when a binding sets both. Before, the sound and the speech started together.
- Make the gesture list menu easier to scan. Rows show at full strength, and the device names use the system section-header style.
- Describe hold gestures without a side for the held finger. The list now reads "Hold a finger, tap to its right".
- Remove the ellipsis from menu items that only open a page.

### Fixed

- Fix the `mission-control` action, which did nothing. The call it makes to macOS needed a second value that a macOS release added. The new `app-expose`, `show-desktop`, and `app-switcher` actions use the corrected call.
- Warn about a macOS gesture conflict for a bare swipe name such as `four-finger-swipe`. Before, only the directional names were checked.
- Show accented names correctly in the gesture conflict report. "App Exposé" appeared with damaged characters.
- Lower the work Trickpad does while fingers rest on a device. Before, it asked macOS which application was in front many times per second. It now asks again only after the settings reload or a different application comes forward.
- Suppress scrolling during swipes with at least three fingers on trackpad and two fingers on mouse. Before, only three-finger swipes held back the scroll their fingers would otherwise make.
- Prevent a resting palm from blocking scrolling. Before, a palm touching the trackpad at scroll start counted toward a configured three-finger swipe, and normal scrolling stopped.

This is a backward-compatible minor release. Existing version 3 configuration files keep working. A configured trackpad multi-finger click now replaces the native click instead of adding to it.

## 0.8.1

Released 2026-08-07.

### Fixed

- Fix the check for a two-finger trackpad tap. Secondary click claims that tap only when tap to click is also on, so the warning appeared where no conflict existed.
- Fix conflict warnings that appeared for macOS settings that have never been changed. Trickpad now reports when it cannot tell.

### Changed

- Improve the agent guidance so an agent starts from the existing configuration and the request at hand, rather than assuming a new gesture is wanted.
- Let a user's own conventions survive an update. `AGENTS.local.md` beside the settings holds them, and an agent offers to maintain that file.

## 0.8.0

Released 2026-08-07.

### Added

- Warn when a binding shares its trigger with a gesture macOS already uses, and name the System Settings pane that holds it. Both still fire, so the warning is a prompt to rebind rather than a failure. Agents read the same report from `Contents/Resources/system-gestures.sh` in the app bundle.
- Add the `sound:` and `say:` binding values for testing a gesture. `"sound:Glass"` plays a system sound and `"say:three fingers"` speaks, with no other action, so a gesture can be proven before a real action rides on it. A repeat interrupts and restarts the sound, so silence means the gesture did not fire.
- Add `sound` and `say` as options beside a binding's real action, as in `{ action = "cmd+shift+4", sound = "Glass" }`. A Magic Mouse has no haptic feedback, so this is the way to confirm one of its gestures by ear. Each starts immediately and delays neither the action nor the next gesture.
- Show each binding's own line comment beside it in the Current Gestures menu.
- Add menu key equivalents that work while the menu is open: `⌘,` for settings, `⌘R` to reload, `⌘C` for the agent prompt, `⌥⌘C` for that prompt with `config.toml` attached, and `⌘Q` to quit.
- Title the gesture list with its binding count, so one row carries the configuration state and opens the details of any skipped line.
- Open the menu once at first launch, so a new installation shows where the app lives instead of leaving an icon to be found.
- Expand the agent guide on designing bindings worth keeping: what earns a gesture, cheap trial and error, the file's own formatting, and the conflict checks that come before a proposal.
- Teach the agent guide to draft a support email to support@thirdwind.fyi, carrying the version, macOS version, device, and the bindings that bear on the problem. The agent drafts and shows it, and the user sends it.

### Changed

- Rework the starter configuration for a first reading: a header explaining how to comment out a line, two examples per device, and no catalog of optional bindings.
- Move Open at Login below the separator with the app-lifecycle rows, leaving the group above to configuration actions.

### Fixed

- Correct a `script:` example that named a path Trickpad does not ship, so uncommenting it failed at reload.
- Open the Manage with Agent submenu without delay, by probing installed agents in one background shell rather than one shell per agent.
- Stop a two-finger tap from being read as a hold-tap. A hold gesture now requires its resting finger to settle before the second lands, which also makes `defer = true` behave as documented.
- Stop a resting hand from firing a tap when a Magic Mouse physical click releases.
- Stop some three-finger Magic Mouse clicks from dispatching as two-finger clicks. The index finger of a level row was counted as a thumb.

This is a backward-compatible minor release. Existing version 3 configuration files keep working.

## 0.7.1

Released 2026-08-05.

### Changed

- Point Copy Prompt at the stable web documentation, and have it note that the installed version can differ from the latest reference.
- Rework the agent guide around safe configuration edits and gesture choice, keeping the detailed syntax in the canonical reference.
- Document how a macOS shortcut for an existing app menu command can become a Trickpad binding.

This is a backward-compatible patch release. Existing version 3 configuration files keep working.

## 0.7.0

Released 2026-08-05.

### Added

- Add experimental two- and three-finger physical-click bindings for a Magic Mouse, off by default. A confidently recognized click replaces the normal click, and ambiguous clicks and drags stay native.
- Add universal Intel and Apple silicon builds for macOS 11 and later.
- Add a configurable menu bar icon: the bundled Trickpad mark, or any SF Symbol named in `config.toml`. Suspended gestures dim either choice.
- Add a Get Latest Version menu item that opens Trickpad's stable download page, independent of any store.

### Changed

- Establish the Trickpad app bundle, the login item, and the `~/.config/trickpad` configuration folder.
- Ship official builds in a styled disk image carrying an Applications link, first-launch guidance, license notices, and an exact corresponding-source link. GitHub releases carry the source and changelog without a binary.

This changes the alpha installation and configuration location.

## 0.6.1

Released 2026-08-03.

### Fixed

- Stop a resting edge contact on a Magic Mouse from joining a two-finger tap. A configured tap starts only when both contacts arrive together, so deliberate taps near an edge still work.
- Track each contact's arrival for simultaneous multi-finger taps on both devices. Holds, swipes, and physical clicks keep their own rules, since their contacts arrive at different times by design.

### Changed

- Group the hidden guided hardware tests under a `Gesture testing` submenu in Diagnostics, absent from a normal installation.

This is a backward-compatible patch release. Existing version 3 configuration files keep working.

## 0.6.0

Released 2026-08-03.

### Changed

- Replace the custom configuration grammar with TOML, at `~/.config/trickpad/config.toml`. Actions, shortcuts, URLs, scripts, and exclusions are quoted strings.
- Change application-specific headings to TOML nested tables, such as `[TRACKPAD."Final Cut Pro"]`.
- Reject a reload on a duplicate table, a duplicate key, an unquoted string, or malformed TOML, keeping the running configuration in place. Unknown settings and bindings are still reported one by one.

This changes the alpha configuration interface from version 2 to version 3. Convert a version 2 file before updating.

## 0.5.1

Released 2026-08-02.

### Added

- Add **Copy Prompt** under **Manage with Agent**. It gives a chat assistant the public reference and asks for a block to paste, without copying the configuration or any private value.

### Changed

- Simplify the starter configuration to a short working setup with a separate examples area, rather than a compact reference document. An update leaves a user-owned configuration alone.
- Keep guided hardware trace capture internal and hidden by default. Diagnostics still offers logs and copied debug state.

### Fixed

- Allow up to three pixels of incidental movement during a Magic Mouse multi-finger click. Four pixels start a drag and cancel the configured action.
- Delay a Magic Mouse physical-click action until mouse-up, so a deliberate click-and-drag no longer fires it early. The native click stays.
- Limit trace results to the physical-click gesture under test, so a configured tap is no longer reported as a false click.
- Let the internal trace window close after it completes, raise its label contrast, and stop its execution-quality buttons truncating.

This is a backward-compatible patch release. Existing version 2 configuration files keep working. Magic Mouse physical-click bindings stay disabled by default behind `experimental-mouse-click-gestures`, because their behavior is still under test in daily use.

## 0.5.0

Released 2026-08-02.

### Added

- Add optional `left-` and `right-` prefixes for Shift, Control, Option, and Command. A modifier with no prefix uses the left-side key.
- Add Magic Mouse physical-click correlation to the verbose logs.
- Add experimental two- and three-finger physical-click bindings for a Magic Mouse, behind `experimental-mouse-click-gestures = true` under `[general]`.

### Fixed

- Correlate physical clicks with touch frames that arrive before mouse-down, after mouse-down, or just after mouse-up.
- Stop a brief contact dropout, a trackpad drag, a palm, a thumb, or an isolated edge contact from changing or triggering a physical-click binding.
- Accept large fingertips near the rear of a Magic Mouse, while still rejecting rear-palm and narrow side-edge contacts.
- Give each contact sequence one gesture owner, so taps, clicks, holds, and swipes cannot dispatch over one another.
- Keep native scrolling for a swipe family with no binding, suppressing it only while a bound swipe owns the contact sequence.
- Keep the native trackpad click alongside a configured multi-finger click action.
- Correct four configuration faults: an application binding inheriting a global action, an explicit `defer = false`, recovery from a malformed block, and the last declaration shown in Current Gestures.
- Report a rejected reload in the menu, rather than presenting an empty configuration as a success.

This is a backward-compatible minor release. Existing version 2 configuration files keep working. Magic Mouse physical-click bindings need an explicit experimental opt-in, because their recognition is still sensitive to contact timing and hand posture.
