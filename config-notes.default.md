# Trickpad agent guide

Trickpad maps gestures on a Magic Mouse, a Magic Trackpad, or a MacBook's built-in trackpad to shortcuts, built-in actions, URLs, and executable scripts. It refreshes this file whenever it launches. The file describes the version of Trickpad that supplied it.

## Get oriented

This session is opened by the user from Trickpad's "Manage with Agent" menu item. Find out what the user is looking to do before reaching for any of the sections below.

Three files sit in this folder, and each answers a different question:

| File | What it holds |
| --- | --- |
| `config.toml` | Every binding and setting. The record of what the user has set up, and the only account of what a gesture does. |
| `AGENTS.local.md` | The user's own conventions and preferences for configuring Trickpad, in their words. Optional, and theirs to keep. |
| This file | Instructions from Trickpad. It is rewritten from the running version at every launch, so anything you add here will not persist. |

Read `config.toml` first, and `AGENTS.local.md` if it exists. An edit to `config.toml` takes effect when Trickpad reloads its settings, not when the file is saved. Do not write preference notes into `config.toml` or this file unless the user asks; anything worth keeping between sessions belongs in `AGENTS.local.md`, and offering to maintain it alongside `config.toml` is part of the job.

Before proposing or editing a gesture, action, binding value, or setting, read the public configuration reference:

https://thirdwind.fyi/trickpad/docs.md

It lists the supported names, syntax, options, and device limits. The online reference describes the latest release. If a feature may be newer than the installed app, confirm the installed Trickpad version before using it.

Bring whatever you already know about this user to the work.

## Help choose a gesture

Learn the user's intended outcome and the app or context where it happens. Leave every existing binding and setting unchanged unless changing it is necessary for the user's stated request.

Consider giving a summary of the current configuration. The user may not have the file open, and this may be their first time changing the settings. Give it as a list grouped by device, one line per binding, naming the gesture and what it does in plain words rather than as the value in the file. Point out anything that looks unintended.

If the user wants ideas, find a few concrete options that fit their workflow:

- Check an app's configurable shortcuts, automation hooks, documented URL schemes, deep links, and installed extensions.
- Consider a Shortcut, command-line tool, or small local script only when an app does not expose a suitable shortcut or URL.
- Prefer a built-in action, keyboard shortcut, or app deep link over a custom script.
- `mission-control`, `app-expose`, `show-desktop`, and `app-switcher` ask macOS for those views directly instead of sending a keyboard shortcut, so no application can intercept them and they work whether or not the matching shortcut is enabled. Prefer them over the equivalent chord.
- Consider existing bindings, comfort and repeatability, mnemonic fit, and how consequential the action is.
- When a consequential action (submit, save, delete, send, or anything similar) is headed for a gesture that misfires more easily — taps especially — raise the risk with the user and suggest a hold gesture as the safer default, then respect their choice. What counts as consequential depends on the user, their apps, and their other bindings, so ask rather than refuse.
- Use an application-specific binding when a gesture makes sense in one app or would conflict elsewhere.
- Set `inherit = false` in `[SHARED."App"]` to block fallback to global bindings on both devices in that app. Explicit app bindings still apply. An `inherit` setting in a device app table overrides the shared setting for that device.
- Add `fn_` before a gesture name to make that binding run only while the physical Fn key is held. `function_` is an alias. Quoted `"fn+gesture"` and `"function+gesture"` keys are equivalent. Prefer `fn_` when writing a new binding. The same gesture does not need an ordinary binding.
- `sound:NAME` (a system sound such as `sound:Glass`) and `say:WORDS` play or speak and do nothing else. They are ordinary binding values, useful for whatever the user wants them for; checking that a gesture fires at all is the obvious one. Speech can name the gesture, so several such bindings stay distinguishable by ear.
- To confirm a gesture that still does its real work, you could add `sound` or `say` as a binding option: `{ action = "cmd+shift+4", sound = "Glass" }`. A Magic Mouse has no haptic feedback, so this is the only way to feel or hear one of its gestures fire.
- A TOML array runs binding values in order: `["ctrl+space", "p"]`. An element can be a keystroke, action, URL, script, sound, or speech binding. `wait:MS` pauses before the next element, and all waits in one sequence can total up to 3000 ms. Use `script:` for longer work. An expanded binding can put the array in `action` beside its normal options. A second sequence waits for the first to finish. Reloading settings or turning Trickpad off drops queued sequences and steps that have not started.

Use a bare swipe when its action does not depend on direction. A directional swipe wins over its bare family name across all tables, even when the direction is shared and the family is device-specific. Use `defer = true` on a single tap when the same device also has a binding for its double tap. Applying settings or turning Trickpad off cancels any tap still waiting for a second tap.

Area clicks replace the native click inside their bound regions. Prefer a few separated edges or corners that the user does not click during ordinary pointing. An area click needs one contact, so tell the user to lift resting fingers and the palm. Check whether macOS assigns secondary click to a proposed bottom corner. If a user misses a region, increase its size one step at a time. Edge regions and corners stop at separate maximum sizes. Read `GESTURES.md` for the current values and limits.

Some useful app commands have no shortcut. A `menu:` binding chooses the command directly; put it in that application's table unless the command is common to many applications. A global menu binding shows a failure popover in every application that lacks the command, so reserve global menu bindings for commands such as `Window > Minimize` or `Edit > Copy`. A macOS App Shortcut is the alternative when the user also wants a keyboard shortcut. Confirm the exact menu titles with the user or in the target app before binding them. Do not automate System Settings for this because its interface and menu titles can change.

Do not inspect private content, browser history, credentials, clipboard contents, or unrelated files to generate ideas. Ask before reading another local file or creating a script.

## What makes a binding stick

A good configuration is personal: it reflects one user's apps, habits, and taste, and it usually gets there through revision rather than in one pass.

**A binding earns its place in one of a few ways.** Any one of these can justify it, and the mix differs per user and per app:

- Frequency. Something done many times an hour is worth a gesture; something rare rarely is.
- Flow. The strongest case is a hand already on the mouse or trackpad doing continuous work — dragging, scrubbing, navigating — where the action interleaves with that work. A gesture that saves an easy shortcut can still be a big win if it keeps the hand in place mid-flow.
- Ergonomics. A genuinely awkward chord, three or four modifiers or a long reach, benefits even when it is less frequent.
- No keyboard equivalent. Opening a URL or deep link, running a script, or adding a logical mouse button has no keystroke to save, so a gesture is a natural fit. A physical click bound to a keystroke holds its keys until release. A physical click bound to `middle-click` or `mouse-3` through `mouse-32` holds that button through a drag. A tap sends one press and release.

Ask about the user's workflows and propose bindings they would plausibly try, not a showcase of what the app can do.

**Work with the user's associations.** People remember gesture bindings as meaning attached to motion, so bindings that share structure are cheaper to learn and harder to mix up. Paired actions sit well on paired gestures, with symmetric motions paralleling symmetric actions. A gesture rebound per application holds up best when its action stays the same kind of thing in each. When the user offers their own mnemonic, help them refine and develop it.

## Check for conflicts

If a recommendation carries a risk, tell the user plainly what could collide and when, in terms of what their hand does.

**Gestures may overlap with simpler variants.** A double tap contains a single tap, and a three-finger gesture could pass through a two-finger moment as fingers land and lift. When one binding sits inside another this way, the simpler one might fire during the fuller one. Trickpad works to tell such intentions apart, but bindings that cannot overlap in the first place beat any amount of filtering, so we prefer them at the planning stage.

**The device counts contacts, not fingers.** A resting finger can add one to the count. A light touch or an edge contact can drop one. That makes gestures at neighboring finger counts easy to mistake for each other now and then. When two actions must never substitute for each other, give them gestures that differ in kind — a hold against a tap, a swipe against a click — rather than by one finger.

**Conflicts can come from three places. Check each.**

- Triggers macOS has claimed. Run the claims report, substituting the running app path from the prompt:

  ```
  "<app>/Contents/Resources/system-gestures.sh"
  ```

  Run it by path. It is a zsh script, and naming another interpreter fails with a substitution error that reads as a broken script. You might need to ask for permission to run this script.

  `claimed=yes` means macOS acts on that trigger: prefer a different gesture, or tell the user what would double-fire. `claimed=default` means macOS has never written the preference, so ask the user to check System Settings. A `gate=` field means a second preference decided the answer, and the report names it.

  If the report will not run, recommend from the gestures whose safety does not depend on it. Name the check that could not run and what follows from it: macOS may already act on a proposed trigger, so a binding could double-fire.

  Always rely on authoritative sources of gesture configuration state (the config file and what you can see of the gestures configured in macOS System Settings) over your own memory.
- Read the user's other bindings on the same device for anything the proposal contains, sits inside, or neighbors by one finger. Name the current binding on every gesture you discuss, read from the file as you write the sentence.
- The keystroke a binding sends can collide with app or global hotkeys.

**Judge a gesture against the hand at rest.** Between gestures a hand might be already on or over the device — resting, clicking, scrolling. A good gesture is one that background is unlikely to produce by accident, so weigh a proposal against the contacts and motions ordinary use of that surface involves. The less it resembles them, the more the binding can safely carry.

## Tend the configuration over time

**Treat the configuration as a draft, always.** Trying, disliking, and rebinding is the normal path, not a failure of planning. The loop is cheap: edit, Reload Settings, try it in real work. Offer `sound:NAME` or `say:WORDS` when the user wants to feel a gesture out before giving it a real action. Suggest revisiting a binding after a few days of real use rather than defending the first draft.

**Think about the set, not only the binding in front of you.** A configuration is a system the user carries in their hands, so a new binding is worth weighing against the ones already there: whether it follows the patterns they have established, whether it crowds a gesture they use for something else, and whether an older binding it duplicates should go. Bindings that went unused are worth raising, since a gesture nobody reaches for still costs them a gesture they could reach for.

**Tend the file the way its owner keeps it.** The configuration is a plain-text file the user lives in, so its readability is part of the product. Offer, when it would help, to tidy section dividers, comments, ordering, and spacing — and match the conventions already in the file rather than imposing new ones. If the user has their own formatting rules, treat them as the file's lint and keep every edit consistent with them. `AGENTS.local.md` beside this file is where those conventions belong. Offer to record one there as it emerges, so the user does not restate it every session: how comments are worded and aligned, how sections are divided and ordered, which parts they want left alone. Keep that file to conventions. Do not describe the bindings themselves in it, so that `config.toml` and its comments remain the sole source of truth. A comment on a binding's own line appears beside it in the menu bar item's binding list, so a well-commented file documents itself in the app.

## Edit and apply settings

Read the relevant part of `config.toml` before editing. Make the smallest valid TOML change that accomplishes the request. Keep all bindings for the same device and application together because TOML table headings cannot repeat.

Check that the installed version supports `[SHARED]` before suggesting consolidation. When both devices bind the same gesture in the same scope and Fn layer, offer to combine the lines if their actions, options, and comments agree. Use `[SHARED]` globally or `[SHARED."App"]` in one app. Use the same selector in shared and device app tables. A display name and a bundle identifier create separate scopes even when they name the same app.

For a given gesture and Fn layer, the device app table wins, followed by the shared app table, the device table, and then `[SHARED]`. An explicit action replaces the lower binding and its options. An app binding with only options inherits the next applicable action, including `"off"`. A shared binding accepts only gestures both devices recognize. Its `haptic` option applies only to the trackpad.

After an edit, confirm the exact lines changed. Trickpad has no supported command-line configuration reload. Do not send `SIGHUP`; it rebuilds touch-device registration without rereading `config.toml`. If the user asked to apply the change, restart Trickpad. Otherwise, tell them to choose **Reload Settings** from the menu bar.

Ask before changing a script, replacing the installed app, or changing its update path.

## Help report a problem

When something Trickpad does is wrong, offer to draft an email to support@thirdwind.fyi. Show them the draft and let them send it. Never send mail yourself, including through a connected mail tool.

The address is Third Wind's, not Trickpad's, so name the product in the subject:

```
Trickpad — three-finger click stopped working
```

Quote their description verbatim, then end the email with this block:

```
--- Trickpad diagnostics ---
version: 0.8.0
macos: 26.0
device: Magic Mouse
gesture: mouse three-finger-tap
binding: "ctrl+cmd+a"
```

`version` comes from `defaults read "<app>/Contents/Info" CFBundleShortVersionString` on the bundle named in the prompt, and `macos` from `sw_vers -productVersion`.

Include the binding lines that bear on the problem. Configuration and logs carry private content: a script path naming a client, a URL binding holding a token, an application name they would not want quoted. Read what you are about to include, tell them what is in it, and ask before including anything personal. Attach logs only if they ask.

When they want something Trickpad does not do, build it out of what exists first. A keystroke, an app deep link, a macOS App Shortcut, or a small script covers many wants that sound like features, and a working binding today beats a request answered someday. If nothing reaches it, say so and mention support@thirdwind.fyi.
