# Seduce Mini Game

## Overview
- A tic-tac-toe mini game with a 1940s pulp seduction theme.
- Full-screen overlay scene: `res://scenes/seduce.tscn`.
- The caller instantiates the scene, sets `minigame_mode`, then adds it as a child. The calling scene stays alive underneath.
- The overlay root is a full-rect `Control` with `z_index = 100` and `mouse_filter = STOP`, so it draws above and blocks input to the caller.
- The overlay covers the full 1080x2400 viewport and closes itself with `queue_free()`.
- `minigame_mode` is local to the seduce scene and is set by the caller. It is not stored in `GameState`.
- The hero and villain come from `GameState.hero` and `GameState.villain`.
- The overlay sets `get_tree().quit_on_go_back = false` while it is alive and restores the previous value on exit.
- On match end, call `MessageBus.notify("seduce", "hero wins")` or `MessageBus.notify("seduce", "villain wins")`. The caller's listener consumes the result.
- The overlay reports the result and applies only the permanent luck change from a natural 20 or natural 1. It does not apply other mission consequences; callers handle health, inventory, mission progression, and similar effects.

## Match Rules
- Female villain only. The caller enforces this; the overlay assumes `GameState.villain.gender == "F"`.
- For now, the opponent is always `GameState.villain`. Thug opponents are future work; the opponent source should be generalized later.
- The hero plays hearts; the female villain plays daggers.
- Heart icon: `res://assets/buttons/heart.png`.
- Dagger icon: `res://assets/buttons/dagger.png`.
- The charm check determines who goes first.
- Roll a d20 and apply the hero's charm modifier and luck modifier.
- If the total is greater than or equal to the villain's raw `charm` stat, the player goes first. Otherwise, the villain goes first.
- A natural 1 is an automatic failure; a natural 20 is an automatic success. Apply the luck change after resolving the check.
- On a natural 20, permanently add +1 to `GameState.hero["stats"]["luck"]`. On a natural 1, permanently add -1.
- Do not display the charm roll or its result. The first turn indicates who won the check.

## Layout

Viewport: 1080x2400.

### Minigame-mode initial screen

- Black background.
- Intro image `res://assets/special/seduce.jpg` at `(0, 0)`, size 1080x1100.
- Message area 1080x100 at `y = 1100`. It is empty on the initial screen.
- Bottom panel 1080x1200 at `y = 1200`.
- Play, Back, and About buttons are 200x100, separated by 10 px, and centered within the bottom panel. Follow the outwit initial-screen layout: a centered `VBoxContainer` with the buttons stacked vertically.
- Button textures: `res://assets/buttons/button_play.jpg`, `res://assets/buttons/button_back.jpg`, and `res://assets/buttons/button_about.jpg`.
- Play starts the match.
- Back closes the overlay.
- About opens the seduce guide modal.
- Only the minigame-mode initial screen shows Play, Back, and About. They are hidden in the match view and absent in mission mode. The caller is responsible for disabling or rejecting the mini game when the villain is male.


### Match view

- Villain portrait 1080x1100 at `(0, 0)`, using `GameState.villain["portrait"]`. Fall back to `res://assets/special/seduce.jpg` if the portrait is missing.
- On hero victory, replace the portrait with `res://assets/special/seduce_success.jpg` (1080x1100).
- Upper message area 1080x100 at `y = 1100`. Shows the turn hint, villain lines, and the final success or fail line.
- Green play mat 1080x1100 at `(0, 1200)`. Use the same green mat style as the outwit play mat.
- Black grid lines 5px thick. Draw two vertical and two horizontal lines, each 930px long. The grid is 930x930 and centered in the play mat at `(75, 1285)`. The internal vertical lines are at `x = 385` and `x = 695`; the internal horizontal lines are at `y = 1595` and `y = 1905`.
- The grid creates nine 310x310 squares. Each square contains a 300x300 touch target centered in it, leaving 5px between the target and the grid lines. The player touches a target to select a move.
- The touch target displays the dagger or heart icon centered within the square. The 300x300 icon fills the 300x300 target.
- A square that contains an icon is taken and cannot be selected.
- The heart and dagger images are 300x300 pixels.
- Play, Back, and About are hidden during the match.
- Lower message area 1080x100 at `y = 2300`. Shows the player lines.
- Lock the touch targets initially.

### Mission mode

- `minigame_mode = false`.
- Skip the initial screen and open directly in the match view. The match starts immediately.
- No Play, Back, or About buttons.
- Android back is blocked for the entire match.
- The mission caller must enforce the female-only rule and handle the result. The mission controller contract is TBD.

### Minigame mode

- `minigame_mode = true`.
- Show the initial screen. Play starts the match.
- Android back closes the About modal if it is open; otherwise it closes the overlay. It is allowed before and during the match.
- Android back is also allowed during the final 3-second result. The result notification has already been sent, so closing early does not lose it.
- The overlay assumes the caller disabled the entry for a male villain.

## About Modal

- Opened from the About button.
- Full-screen dimmer with a centered panel, matching the outwit About modal. The modal blocks input to the initial screen.
- Title: "SEDUCE GUIDE".
- Content:
  - **Tic-tac-toe:** the hero plays hearts, the villain plays daggers. Three in a row horizontally, vertically, or diagonally wins. A full board with no winner is a cat.
  - **Charm check:** roll `d20 + charm modifier + luck modifier` against the villain's raw charm. A natural 1 always fails and a natural 20 always succeeds. The winner of the check moves first. A natural 20 permanently raises the hero's luck by 1; a natural 1 permanently lowers it by 1.
  - **Cats:** a cat clears the board and rerolls the charm check. The third cat is a villain victory.
  - **Female-only:** this game is only available against a female villain.
- A 200x100 Back button using `res://assets/buttons/button_back.jpg` closes the modal.

## Charm Check

- Perform the charm check at the start of every match, including after a cat restart.
- Roll `d20 + hero charm modifier + hero luck modifier`.
- Compare the total after modifiers to the villain's raw `charm` stat.
- A natural 1 is an automatic failure.
- A natural 20 is an automatic success.
- Check the natural d20 face before adding modifiers.
- A natural 20 permanently adds +1 to `GameState.hero["stats"]["luck"]`.
- A natural 1 permanently subtracts 1 from `GameState.hero["stats"]["luck"]`.
- Apply the luck change after resolving the current check; it affects subsequent checks.
- The success or failure result determines who moves first.
- Do not display the roll or the result. The first turn indicates who won the check.

| Ability Score | Modifier |
| --- | --- |
| <= 9 | -1 |
| 10-11 | +0 |
| 12-13 | +1 |
| 14-15 | +2 |
| 16-17 | +3 |
| 18-19 | +4 |
| 20+ | +5 |

## Match Flow

- `cat_count` starts at 0 for the overlay session.
- Each match starts with the charm check.
  - If the player wins the check: show "Your Turn Sugar!" in the upper message area, clear the lower message area, and unlock the board.
  - If the villain wins the check: keep the board locked and let the villain move first.
- After each move, display one random line for the side that moved. Show player lines in the lower message area and villain lines in the upper message area.
- Player turn:
  - Show "Your Turn Sugar!" in the upper message area, clear the lower message area, and unlock the board.
  - When the player selects an empty square, lock the board and place a heart.
  - Show a random player line in the lower message area and clear the upper message area.
  - If the player has three hearts in a row, replace the villain portrait with `res://assets/special/seduce_success.jpg`, show a random seduction success line in the upper message area, clear the lower message area, notify `hero wins`, wait 3 seconds, and close the overlay.
  - Otherwise, if the board is full, resolve a cat.
  - Otherwise, wait 3 seconds and start the villain turn.
- Villain turn:
  - Keep the board locked. Place a dagger using the villain strategy.
  - Show a random villain line in the upper message area.
  - If the villain has three daggers in a row, show a random seduction fail line, clear the lower message area, notify `villain wins`, wait 3 seconds, and close the overlay.
  - Otherwise, if the board is full, resolve a cat.
  - Otherwise, wait 3 seconds, show "Your Turn Sugar!" in the upper message area, clear the lower message area, and unlock the board.
- Cat:
  - Increment `cat_count`.
  - If `cat_count` reaches 3: show a random seduction fail line, clear the lower message area, notify `villain wins`, wait 3 seconds, and close the overlay.
  - Otherwise: keep the board locked, show "Cat!" in the upper message area, clear the lower message area, wait 3 seconds, then clear the board, reroll the charm check, and restart the match.
- Check for a win before checking for a draw after every move.
- Input is locked during villain turns, cat restarts, and the final result. It is unlocked while the "Your Turn Sugar!" hint is shown.

## Villain Strategy

- If the villain can win, play a winning move.
- Otherwise, if the player can win, play a blocking move.
- Otherwise, play the middle square if it's available.
- Otherwise, play a random open square.
- If multiple moves satisfy the current step, choose one at random.

## Player Lines
"You're the prettiest sight in the room, doll."
"Mind if I steal a moment of your time?"
"A face like yours ought to come with a warning."
"You've got the whole room beat without even trying."
"I was doing fine until you walked in."
"Tell me, do you always leave a trail of broken hearts?"
"A dame with class is hard to find these days."
"You make this old world look brand new."
"I think destiny just pulled up a chair."
"Care to help a fellow forget his troubles?"
"You're more intoxicating than champagne."
"I could cross an ocean chasing a smile like that."
"You've got style, and that's a rare commodity."
"I was hoping fate would be kind tonight."
"The band sounds better since you arrived."
"If charm were a contest, you'd be the trophy."
"Let's give the gossip column something to wonder about."
"You make it awfully difficult to look anywhere else."
"One dance, and I promise you'll remember my name."
"The night was ordinary until I met you."

## Villain Lines
"You say that to all the girls, don't you?"
"My, aren't you the charmer?"
"That's quite a line you've got there."
"And does that usually work?"
"You're awfully sure of yourself."
"I suppose you practiced that speech."
"Careful, mister, your ego's showing."
"Well, points for originality."
"You're a smooth operator, I'll give you that."
"Flattery will get you everywhere."
"You certainly know how to start a conversation."
"Is that the best you've got?"
"I ought to walk away... but I'm curious."
"You make a habit of sweeping dames off their feet?"
"Maybe I'll humor you for a minute."
"You're trouble, aren't you?"
"I can't decide whether to laugh or blush."
"Buy me a soda and I might believe you."
"You've got nerve, I'll say that much."
"All right, handsome. What's your next line?"

## Seduction Success
"Well, handsome, you talk sweeter than a saxophone at midnight."
"I came here to resist you, and now I can't remember why I tried."
"You've got a silver tongue, darling, and I'm all ears."
"Alright, you win — consider me thoroughly charmed."
"No man has ever made me laugh like that and mean it."
"You're dangerous, sweetheart, and I like dangerous."
"I suppose a girl could get used to losing to you."
"Take my hand, sailor, you've earned it."
"That was the smoothest line I've heard since Paris, and I believed every word."
"Well played, darling — you've stolen more than my heart tonight."
"My, my, you're quite the charmer when you put your mind to it."
"I didn't think anyone could melt this heart of stone, but here we are."
"You had me at hello, though I'd never admit it in public."
"Consider yourself invited to dinner, darling, and don't be late."
"I've met rogues and Romeos, but none quite like you."
"Your words are trouble, handsome, and trouble suits me just fine."
"I surrender, sweetheart, and I don't surrender to just anyone."
"That smile of yours should be illegal in at least twelve states."
"You've won the game, darling, now let's see what you do with the prize."
"I was playing to win, but losing to you feels like a victory all its own."

## Seduction Fail
"Sorry, handsome, but I'm not buying what you're selling."
"You'll have to try that line on another dame."
"Nice try, but no cigar."
"I've heard better from a radio announcer."
"You're charming, but I'm not interested."
"Keep practicing. You'll get there someday."
"I wasn't born yesterday, mister."
"Save your charm for someone who believes it."
"That's awfully flattering, but I'll pass."
"You seem nice enough, but I'm not collecting admirers."
"You talk a good game."
"I'm afraid you're barking up the wrong tree."
"Sorry, but my dance card's full."
"I think you're in love with your own reflection."
"You're smooth, but not that smooth."
"Why don't you give the next girl a chance?"
"I'm sure that routine kills in another town."
"I came here for the music, not the sales pitch."
"You're wasting perfectly good charm on me."
"Better luck next time, Romeo."