# evade mini game

## Overview
- An evasion mini game with a 1940s pulp adventure theme
- Full-screen overlay scene: `res://scenes/evade.tscn`.
- The caller instantiates the scene, sets `minigame_mode`, then adds it as a child. The calling scene stays alive underneath.
- The overlay root is a full-rect `Control` with `z_index = 100` and `mouse_filter = STOP`, so it draws above and blocks input to the caller.
- The overlay covers the full 1080x2400 viewport and closes itself with `queue_free()`.
- `minigame_mode` is local to the evade scene and is set by the caller. It is not stored in `GameState`.
- The hero and villain come from `GameState.hero` and `GameState.villain`.
- The overlay sets `get_tree().quit_on_go_back = false` while it is alive and restores the previous value on exit.
- On match end, call `MessageBus.notify("evade", "hero wins")` or `MessageBus.notify("evade", "villain wins")`. The caller's listener consumes the result.
- The overlay reports the result. In mission mode only, it applies the permanent luck adjustment from a raw 20 or a raw 0/1 after resolving the check. Minigame-mode matches are training and never change luck. The overlay does not apply other mission consequences; callers handle health, inventory, mission progression, and similar effects.
- This plan supersedes the generic phase C evade rules in `game_design.md`.

## Match Rules
- flashlights appear at the top of the columns in the first row
- beams appear in the middle row of each column that has a flashlight
- a single player icon appears in the bottom row of one column. use the man_right image initially. the image switches to man_left or man_right to match the direction of any movement, whether from a button or a column tap.
- there are 5 columns 200x1100 each, separated by 4px gaps
- a single light gray rectangle (`#999999`) sits behind the columns; each column has an opaque black background, so the gray shows through the 4px gaps and the 4px outer edges
- 4 random columns have flashlights pointing down in the top row of the column
- 1 hero icon starts a match in the bottom row of the middle column
- 0.75 seconds after appearing, the flashlights flash a beam that appears in the middle row of the columns with flashlights
- display the beam for 0.5 seconds then start a new round
- if the player icon is in one of the flashlight columns when the beam appears he gains no points for that round
- if the player icon is in the safe column where there is no flashlight when the beam appears then he gains 1 point
- the flashlights turn off and hide the beam and flashlight icons.  randomly shuffle the flashlight positions.  show the flashlights in their new positions and start the 0.75 timer
- 20 rounds are played
- a running count of successful points is kept and displayed in the bottom row of the lower area centered
- after 20 rounds the match ends
- there are no input locks. the player can move the hero icon at any time: during the intro villain line, the flashlight window, the beam display, the shuffle, and the final result. movement during the final result has no gameplay effect.
- each button press or adjacent-column tap moves the hero icon one column immediately. there is no per-round move limit and no cooldown.
- the hero icon clamps at the edges: pressing left in column 0 or right in column 4 does nothing. the icon does not wrap.
- on desktop (`OS.has_feature("pc")`) and in debug builds (`OS.is_debug_build()`), the left and right arrow keys move the hero one column. holding an arrow key repeats the move at the OS key-repeat rate. keyboard input is ignored while the About modal is open or the match view is hidden. it uses the same clamp and facing rules as the buttons.
- the score display is updated at the end of the round, after the beam display, and only when the player succeeded. on failure, the score and its display are unchanged. the score is a running success count with no decrements or failure penalties. at match start, the score is 0.
- the success count is used as the d20 result for this check; no separate d20 is rolled. this is a deliberate skill-based exception to the normal d20 check.
- a raw score of 0 or 1 is automatic fail. a raw score of 20 is automatic success. because the success count can be 0, treat 0 as an additional automatic-failure face.
- modifiers for the hero's agility and luck stats are applied to the score. use the ability modifier table in AGENTS.md and read the stats from `GameState.hero["stats"]`; fall back to 10 if a stat is missing.
- the total is compared to the villain's raw agility stat in `GameState.villain["stats"]`; fall back to 10 if it is missing.
- if the total is >= the villain's raw agility stat the player wins, otherwise the villain wins.
- do not display the check math. show only the final success or fail taunt.
- in mission mode only, after resolving the check, apply the permanent luck change: a raw 20 raises the hero's luck by 1; a raw 0 or 1 lowers it by 1. minigame-mode matches do not change luck. the luck change is uncapped and intentional.
- player navigation is handled by clicking left and right buttons. the player icon moves to 1 column to the right or left depending on the button clicked
- tapping the column next to the column that currently contains the player icon also navigates the player icon 1 column in that direction. the entire column is a valid touch target. tapping the player's own column or a non-adjacent column does nothing. any movement updates the man_left or man_right image to match the direction.
- position the left button at the left edge of the  screen and the right button at the right edge of the screen
- display numeric count in the center between the buttons that displays the current success count
- round 20 still resolves the beam and the end-of-round score update before the final check. the final order is: beam -> result -> end-of-round score update -> final check -> mission-mode luck change -> victory portrait swap (hero win only) -> random taunt -> notification -> 3-second wait -> `queue_free()`.
- if the player wins replace the villain portrait with `res://assets/special/evade_success.jpg` and display a random success taunt in the upper message area. send an evade notification with "hero wins". wait 3 seconds and close the overlay
- if the villain wins display a random fail taunt in the upper message area. send an evade notification with "villain wins". wait 3 seconds and close the overlay

## layout

Viewport: 1080x2400.

### Minigame-mode initial screen

- Black background.
- Intro image `res://assets/special/evade.jpg` at `(0, 0)`, size 1080x1100.
- Message area 1080x100 at `y = 1100`. It is empty on the initial screen.
- Bottom panel 1080x1200 at `y = 1200`.
- Play, Back, and About buttons are 200x100, separated by 10 px, and centered within the bottom panel. Follow the outwit initial-screen layout: a centered `VBoxContainer` with the buttons stacked vertically.
- Button textures: `res://assets/buttons/button_play.jpg`, `res://assets/buttons/button_back.jpg`, and `res://assets/buttons/button_about.jpg`.
- Play starts the match.
- Back closes the overlay.
- About opens the evade guide modal.
- Only the minigame-mode initial screen shows Play, Back, and About. They are hidden in the match view and absent in mission mode.

### Match view
- upper area: 1080x1200
- Villain portrait 1080x1100 at `(0, 0)`, using `GameState.villain["portrait"]`. Display it at 1080x1100 with the outwit portrait settings (`expand_mode = 1`, `stretch_mode = 0`). Fall back to `res://assets/special/evade.jpg` if the portrait is missing.
- Upper message area 1080x100 at `y = 1100`. The intro villain line remains for the whole match, then is replaced by the final result taunt: a random hero success taunt or a random villain fail taunt.
- Message text uses the outwit message style: 34px font, horizontal and vertical centering, autowrap.
- lower area: 1080x1200
- Black play mat 1080x1100 at `(0, 1200)`.
- 5 columns are 200px wide and 1100px tall, separated by 4px gaps. The first column starts at `(32, 1200)`, so the column x positions are 32, 236, 440, 644, and 848.
- A single light gray (`#999999`) rectangle sits behind the columns at `(28, 1200)`, size 1024x1100. It is 8px wider than the columns and gaps (5*200 + 4*4 + 8 = 1024), leaving a 4px gray edge on the left and right. Each column has an opaque black background so the gray only shows in the 4px gaps and outer edges.
- Each column is split into 3 rows: flashlight 200px, beam 700px, player icon 200px.
- Play, Back, and About are hidden during the match.
- Lower control/score is 1080x100 at `y = 2300`. Left button 100x100 at `(0, 2300, 100, 100)`; right button 100x100 at `(980, 2300, 100, 100)`. The score is centered between them with no label, using the outwit score style (44px).
- before the match starts, during the intro villain line, there are no flashlights at the top of the columns
- only the player icon is shown, plus the left and right buttons and zero for the score. the score needs no label, just the number
- display a random villain line in the top message area and wait 3 seconds then start the first round of the match

### Mission mode

- `minigame_mode = false`.
- Skip the initial screen and open directly in the match view. Show the random villain line in the upper message area for 3 seconds, then start round 1.
- No Play, Back, or About buttons.
- Android back is blocked for the entire match.
- Mission mode is not implemented yet. When the mission controller lands, it sets `minigame_mode = false`, registers for the `evade` topic before launching the overlay, unregisters in `_exit_tree`, and applies mission consequences when `notify("evade", ...)` arrives. The overlay's mission-mode behavior above is final.

### Minigame mode

- `minigame_mode = true`.
- Show the initial screen. Play starts the match.
- Minigame-mode matches are training: they never apply the permanent luck change.
- Android back closes the About modal if it is open; otherwise it closes the overlay. It is allowed before and during the match.
- Android back is also allowed during the final 3-second result. The result notification has already been sent, so closing early does not lose it.

## About Modal

- Opened from the About button.
- Full-screen dimmer with a centered panel, matching the outwit About modal. The modal blocks input to the initial screen.
- Title: "EVADE GUIDE". Use the outwit About typography: 56px title, 34px body, autowrap.
- Content:
  - **How to play:** 20 rounds. Each round, 4 columns show flashlights. Reach the safe column before the beam. Use the left/right buttons or tap the adjacent column; no input locks.
  - **Scoring:** 1 point if the hero is in the safe column at the beam. Score updates at round end, on success only.
  - **Evade check:** The success count is the d20. Add agility and luck modifiers and compare to the villain's raw agility. A raw 0 or 1 fails; a raw 20 succeeds. The math is not shown.
  - **Luck and winner:** Mission mode only: after the check, a raw 20 raises luck by 1; a raw 0 or 1 lowers it by 1. Modified score >= villain agility wins; else the villain wins.
- A 200x100 Back button using `res://assets/buttons/button_back.jpg` closes the modal.

## Integration

- The scene script is `res://scripts/evade.gd`.
- The mini games screen preloads `res://scenes/evade.tscn`, connects `%EvadeButton`, sets `minigame_mode = true`, and adds the overlay as a child.
- The mini games screen registers for the `evade` topic in `_ready()` (after an initial `unregister`) and unregisters in `_exit_tree()`. Its `notify(topic, message)` handler shows the result in `%MessageArea`.
- Mission mode is not implemented yet. When the mission controller lands, it sets `minigame_mode = false`, registers for `evade` before launching, unregisters in `_exit_tree()`, and applies mission consequences on the result.
- If `GameState.hero` or `GameState.villain` is empty, call `GameState.select_random_encounter()` before starting.
- Load the villain portrait with the outwit `_load_texture` normalization (handle `res://`, absolute Windows paths, and `assets/` suffixes). Fall back to `res://assets/special/evade.jpg`.
- `minigame_mode` defaults to `false`.
- Follow the outwit back handling: `NOTIFICATION_WM_GO_BACK_REQUEST`, close the About modal first, free the overlay in minigame mode, and ignore back in mission mode. Restore `quit_on_go_back` in `_exit_tree()`.
- The overlay calls `queue_free()` after the 3-second result; the caller must not free it.

## assets:
- when player icon is moving right: `res://assets/buttons/man_right.jpg` (200x200)
- when player icon is moving left: `res://assets/buttons/man_left.jpg` (200x200)
- flashlight: `res://assets/buttons/flashlight.jpg` (100x100; display at native size, aligned with the top of the beam)
- beam of light: `res://assets/buttons/beam.jpg` (200x700)
- right button: `res://assets/buttons/right.jpg` (100x100)
- left button: `res://assets/buttons/left.jpg` (100x100)
- intro/fallback art: `res://assets/special/evade.jpg` (1080x1100)
- hero-victory portrait: `res://assets/special/evade_success.jpg` (1080x1100)
- Play button: `res://assets/buttons/button_play.jpg` (200x100)
- Back button: `res://assets/buttons/button_back.jpg` (200x100)
- About button: `res://assets/buttons/button_about.jpg` (200x100)

## villain lines:
"Who's there? Come out where I can see you!"
"I heard something move — check the shadows, boys."
"No rat sneaks past me on my watch."
"That wasn't the wind, and I don't like surprises."
"Show yourself, pal, before I start shooting at shadows."
"Someone's been through here, and I aim to find them."
"Hold it right there — this place is off-limits after dark."
"I smell a prowler, and prowlers don't leave happy."
"Sound the alarm if you see so much as a mouse move."
"You can run, chump, but you can't hide from me."

## success taunt:
"Too slow, boys — you'll have to do better than that!"
"Is that the best the boss can hire?"
"You couldn't catch a cold, let alone me!"
"Thanks for the exercise, fellas — I needed the run!"
"Next time, try running instead of shouting!"
"You'll find me when pigs fly, flatfoots!"
"I was never even here — check your own shadows!"
"Catch me if you can, but you already couldn't!"
"Tell the boss I said hello — and goodbye!"
"You boys are all boots and no brains!"

## fail taunt:
"Gotcha, pal — you're coming with us, and no funny business."
"Well, well, look what the cat dragged in."
"Hands up, chump — your sneaking days are over."
"The boss is gonna love hearing about this one."
"Tie him up tight, boys — this bird's not flying anywhere."
"You picked the wrong house to burgle, friend."
"That's the end of the line for you, wise guy."
"Nice try, but nobody outsmarts the night watch."
"Take him to the cellar and keep him quiet."
"You're done, pal — and the boss hates surprises."
