extends Control

## Full-screen seduce overlay.
##
## The caller instantiates this scene, sets [member minigame_mode], and adds it
## as a child. When the match ends the overlay notifies MessageBus on the
## "seduce" topic, waits for the final message, then frees itself.

const ROUND_DELAY := 3.0
const MAX_CATS := 3
const SEDUCE_IMAGE := preload("res://assets/special/seduce.jpg")
const SEDUCE_SUCCESS_IMAGE := preload("res://assets/special/seduce_success.jpg")
const HEART_TEXTURE := preload("res://assets/buttons/heart.png")
const DAGGER_TEXTURE := preload("res://assets/buttons/dagger.png")

const EMPTY := 0
const HEART := 1
const DAGGER := 2
const MIDDLE_SQUARE := 4

const WIN_LINES := [
	[0, 1, 2],
	[3, 4, 5],
	[6, 7, 8],
	[0, 3, 6],
	[1, 4, 7],
	[2, 5, 8],
	[0, 4, 8],
	[2, 4, 6],
]

const ABOUT_TEXT := """[color=#d3a84d][b]TIC-TAC-TOE[/b][/color]
You play hearts; the villain plays daggers.
Three in a row horizontally, vertically, or diagonally wins.
A full board with no winner is a cat.

[color=#d3a84d][b]CHARM CHECK[/b][/color]
Roll d20 + charm modifier + luck modifier against the villain's charm.
A natural 1 always fails; a natural 20 always succeeds.
The winner of the check moves first.
A natural 20 raises your luck by 1; a natural 1 lowers it by 1.

[color=#d3a84d][b]CATS[/b][/color]
A cat clears the board and rerolls the charm check.
The third cat is a villain victory.

[color=#d3a84d][b]FEMALE-ONLY[/b][/color]
This game is only available against a female villain."""

const PLAYER_LINES := [
	"You're the prettiest sight in the room, doll.",
	"Mind if I steal a moment of your time?",
	"A face like yours ought to come with a warning.",
	"You've got the whole room beat without even trying.",
	"I was doing fine until you walked in.",
	"Tell me, do you always leave a trail of broken hearts?",
	"A dame with class is hard to find these days.",
	"You make this old world look brand new.",
	"I think destiny just pulled up a chair.",
	"Care to help a fellow forget his troubles?",
	"You're more intoxicating than champagne.",
	"I could cross an ocean chasing a smile like that.",
	"You've got style, and that's a rare commodity.",
	"I was hoping fate would be kind tonight.",
	"The band sounds better since you arrived.",
	"If charm were a contest, you'd be the trophy.",
	"Let's give the gossip column something to wonder about.",
	"You make it awfully difficult to look anywhere else.",
	"One dance, and I promise you'll remember my name.",
	"The night was ordinary until I met you.",
]

const VILLAIN_LINES := [
	"You say that to all the girls, don't you?",
	"My, aren't you the charmer?",
	"That's quite a line you've got there.",
	"And does that usually work?",
	"You're awfully sure of yourself.",
	"I suppose you practiced that speech.",
	"Careful, mister, your ego's showing.",
	"Well, points for originality.",
	"You're a smooth operator, I'll give you that.",
	"Flattery will get you everywhere.",
	"You certainly know how to start a conversation.",
	"Is that the best you've got?",
	"I ought to walk away... but I'm curious.",
	"You make a habit of sweeping dames off their feet?",
	"Maybe I'll humor you for a minute.",
	"You're trouble, aren't you?",
	"I can't decide whether to laugh or blush.",
	"Buy me a soda and I might believe you.",
	"You've got nerve, I'll say that much.",
	"All right, handsome. What's your next line?",
]

const SEDUCTION_SUCCESS_LINES := [
	"Well, handsome, you talk sweeter than a saxophone at midnight.",
	"I came here to resist you, and now I can't remember why I tried.",
	"You've got a silver tongue, darling, and I'm all ears.",
	"Alright, you win — consider me thoroughly charmed.",
	"No man has ever made me laugh like that and mean it.",
	"You're dangerous, sweetheart, and I like dangerous.",
	"I suppose a girl could get used to losing to you.",
	"Take my hand, sailor, you've earned it.",
	"That was the smoothest line I've heard since Paris, and I believed every word.",
	"Well played, darling — you've stolen more than my heart tonight.",
	"My, my, you're quite the charmer when you put your mind to it.",
	"I didn't think anyone could melt this heart of stone, but here we are.",
	"You had me at hello, though I'd never admit it in public.",
	"Consider yourself invited to dinner, darling, and don't be late.",
	"I've met rogues and Romeos, but none quite like you.",
	"Your words are trouble, handsome, and trouble suits me just fine.",
	"I surrender, sweetheart, and I don't surrender to just anyone.",
	"That smile of yours should be illegal in at least twelve states.",
	"You've won the game, darling, now let's see what you do with the prize.",
	"I was playing to win, but losing to you feels like a victory all its own.",
]

const SEDUCTION_FAIL_LINES := [
	"Sorry, handsome, but I'm not buying what you're selling.",
	"You'll have to try that line on another dame.",
	"Nice try, but no cigar.",
	"I've heard better from a radio announcer.",
	"You're charming, but I'm not interested.",
	"Keep practicing. You'll get there someday.",
	"I wasn't born yesterday, mister.",
	"Save your charm for someone who believes it.",
	"That's awfully flattering, but I'll pass.",
	"You seem nice enough, but I'm not collecting admirers.",
	"You talk a good game.",
	"I'm afraid you're barking up the wrong tree.",
	"Sorry, but my dance card's full.",
	"I think you're in love with your own reflection.",
	"You're smooth, but not that smooth.",
	"Why don't you give the next girl a chance?",
	"I'm sure that routine kills in another town.",
	"I came here for the music, not the sales pitch.",
	"You're wasting perfectly good charm on me.",
	"Better luck next time, Romeo.",
]

## Set by the caller before add_child(). True shows the pre-match layout;
## false skips it and starts the match immediately.
var minigame_mode := false

@onready var initial_view: Control = %InitialView
@onready var match_view: Control = %MatchView
@onready var play_button: TextureButton = %PlayButton
@onready var initial_back_button: TextureButton = %InitialBackButton
@onready var about_button: TextureButton = %AboutButton
@onready var about_modal: Control = %AboutModal
@onready var about_back_button: TextureButton = %AboutBackButton
@onready var about_details: RichTextLabel = %AboutDetails
@onready var villain_portrait: TextureRect = %VillainPortrait
@onready var play_mat: Panel = %PlayMat
@onready var upper_message_label: Label = %UpperMessageLabel
@onready var lower_message_label: Label = %LowerMessageLabel

var _hero: Dictionary = {}
var _villain: Dictionary = {}
var _board: Array[int] = [EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY]
var _cells: Array[Button] = []
var _icons: Array[TextureRect] = []
var _cat_count := 0
var _board_locked := true
var _match_active := false
var _tree: SceneTree
var _previous_quit_on_go_back: Variant = null

func _ready() -> void:
	_tree = get_tree()
	_disable_quit_on_back()

	var game_state: Node = get_node_or_null("/root/GameState")
	if game_state:
		if game_state.hero.is_empty() or game_state.villain.is_empty():
			game_state.select_random_encounter()
		_hero = game_state.hero
		_villain = game_state.villain
	if _hero.is_empty() or _villain.is_empty():
		push_warning("Seduce: hero or villain is missing; using default stats.")
	elif str(_villain.get("gender", "")).to_upper() != "F":
		push_warning("Seduce: villain is not female; the caller should have blocked this mini game.")

	_connect_buttons()
	about_details.text = ABOUT_TEXT
	about_modal.hide()
	_clear_messages()
	_clear_board()

	if minigame_mode:
		initial_view.show()
		match_view.hide()
	else:
		initial_view.hide()
		match_view.show()
		call_deferred("_start_match")


func _exit_tree() -> void:
	if _tree and _previous_quit_on_go_back != null:
		_tree.set("quit_on_go_back", _previous_quit_on_go_back)


func _notification(what: int) -> void:
	if what == Node.NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_go_back()


func _connect_buttons() -> void:
	play_button.pressed.connect(_on_play_pressed)
	initial_back_button.pressed.connect(_on_initial_back_pressed)
	about_button.pressed.connect(_on_about_pressed)
	about_back_button.pressed.connect(_on_about_back_pressed)

	for index in 9:
		var cell := play_mat.get_node("Cell%d" % index) as Button
		if cell == null:
			push_error("Seduce: missing cell %d." % index)
			continue
		var icon := cell.get_node("Icon") as TextureRect
		_cells.append(cell)
		_icons.append(icon)
		cell.pressed.connect(_on_cell_pressed.bind(index))


func _disable_quit_on_back() -> void:
	if not _tree:
		return
	var current: Variant = _tree.get("quit_on_go_back")
	if current != null:
		_previous_quit_on_go_back = current
		_tree.set("quit_on_go_back", false)


func _start_match() -> void:
	_cat_count = 0
	_begin_match()


func _begin_match() -> void:
	if not is_inside_tree():
		return
	_match_active = true
	_board_locked = true
	_clear_board()
	_clear_messages()
	initial_view.hide()
	match_view.show()

	var portrait := _load_texture(str(_villain.get("portrait", "")))
	villain_portrait.texture = portrait if portrait else SEDUCE_IMAGE

	var player_first := _roll_charm_check()
	if player_first:
		_begin_player_turn()
	else:
		_begin_villain_turn()


func _begin_player_turn() -> void:
	if not _match_active or not is_inside_tree():
		return
	_board_locked = false
	_set_board_enabled(true)
	_set_upper_message("Your Turn Sugar!")
	_set_lower_message("")


func _begin_villain_turn() -> void:
	if not _match_active or not is_inside_tree():
		return
	_board_locked = true
	_set_board_enabled(false)

	var index := _choose_villain_move()
	if index < 0:
		await _resolve_cat()
		return

	_place_mark(index, DAGGER)
	_set_upper_message(_pick_random(VILLAIN_LINES))

	if _has_won(DAGGER):
		await _finish_match("villain wins")
		return
	if _is_board_full():
		await _resolve_cat()
		return

	await get_tree().create_timer(ROUND_DELAY).timeout
	if not is_inside_tree() or not _match_active:
		return
	_begin_player_turn()


func _on_cell_pressed(index: int) -> void:
	if _board_locked or not _match_active:
		return
	if index < 0 or index >= _board.size():
		return
	if _board[index] != EMPTY:
		return

	_board_locked = true
	_set_board_enabled(false)
	_place_mark(index, HEART)
	_set_lower_message(_pick_random(PLAYER_LINES))
	_set_upper_message("")

	if _has_won(HEART):
		await _finish_match("hero wins")
		return
	if _is_board_full():
		await _resolve_cat()
		return

	await get_tree().create_timer(ROUND_DELAY).timeout
	if not is_inside_tree() or not _match_active:
		return
	_begin_villain_turn()

func _resolve_cat() -> void:
	if not _match_active or not is_inside_tree():
		return
	_board_locked = true
	_set_board_enabled(false)
	_cat_count += 1

	if _cat_count >= MAX_CATS:
		await _finish_match("villain wins")
		return

	_set_upper_message("Cat!")
	_set_lower_message("")
	await get_tree().create_timer(ROUND_DELAY).timeout
	if not is_inside_tree() or not _match_active:
		return
	_begin_match()


func _finish_match(winner: String) -> void:
	if not is_inside_tree():
		return
	_match_active = false
	_board_locked = true
	_set_board_enabled(false)
	if winner == "hero wins":
		villain_portrait.texture = SEDUCE_SUCCESS_IMAGE
		_set_upper_message(_pick_random(SEDUCTION_SUCCESS_LINES))
	else:
		_set_upper_message(_pick_random(SEDUCTION_FAIL_LINES))
	_set_lower_message("")

	var message_bus: Node = get_node_or_null("/root/MessageBus")
	if message_bus:
		message_bus.notify("seduce", winner)

	await get_tree().create_timer(ROUND_DELAY).timeout
	if is_inside_tree():
		queue_free()


func _roll_charm_check() -> bool:
	var hero_stats: Dictionary = _hero.get("stats", {})
	var villain_stats: Dictionary = _villain.get("stats", {})
	var charm := int(hero_stats.get("charm", 10))
	var luck := int(hero_stats.get("luck", 10))
	var villain_charm := int(villain_stats.get("charm", 10))
	var natural := randi_range(1, 20)

	if natural == 20:
		_adjust_hero_luck(1)
		return true
	if natural == 1:
		_adjust_hero_luck(-1)
		return false

	var total := natural + _stat_modifier(charm) + _stat_modifier(luck)
	return total >= villain_charm


func _stat_modifier(value: int) -> int:
	if value <= 9:
		return -1
	if value <= 11:
		return 0
	if value <= 13:
		return 1
	if value <= 15:
		return 2
	if value <= 17:
		return 3
	if value <= 19:
		return 4
	return 5


func _adjust_hero_luck(delta: int) -> void:
	var game_state: Node = get_node_or_null("/root/GameState")
	if not game_state or game_state.hero.is_empty():
		return
	var stats: Dictionary = game_state.hero.get("stats", {})
	stats["luck"] = int(stats.get("luck", 10)) + delta
	game_state.hero["stats"] = stats
	_hero = game_state.hero


func _choose_villain_move() -> int:
	var winning: Array[int] = []
	var blocking: Array[int] = []
	var open: Array[int] = []

	for index in 9:
		if _board[index] != EMPTY:
			continue
		open.append(index)

		_board[index] = DAGGER
		if _has_won(DAGGER):
			winning.append(index)
		_board[index] = EMPTY

		_board[index] = HEART
		if _has_won(HEART):
			blocking.append(index)
		_board[index] = EMPTY

	# Spec priority: win, block, middle, random open square.
	if not winning.is_empty():
		return int(winning.pick_random())
	if not blocking.is_empty():
		return int(blocking.pick_random())
	if _board[MIDDLE_SQUARE] == EMPTY:
		return MIDDLE_SQUARE
	if open.is_empty():
		return -1
	return int(open.pick_random())


func _has_won(mark: int) -> bool:
	for line in WIN_LINES:
		var a := int(line[0])
		var b := int(line[1])
		var c := int(line[2])
		if _board[a] == mark and _board[b] == mark and _board[c] == mark:
			return true
	return false


func _is_board_full() -> bool:
	for value in _board:
		if value == EMPTY:
			return false
	return true


func _place_mark(index: int, mark: int) -> void:
	_board[index] = mark
	var icon := _icons[index]
	icon.texture = HEART_TEXTURE if mark == HEART else DAGGER_TEXTURE
	icon.show()


func _clear_board() -> void:
	for index in 9:
		_board[index] = EMPTY
		if index < _icons.size():
			_icons[index].texture = null
			_icons[index].hide()
	_set_board_enabled(false)


func _set_board_enabled(enabled: bool) -> void:
	for index in 9:
		if index >= _cells.size():
			continue
		var cell := _cells[index]
		cell.disabled = not enabled or _board[index] != EMPTY


func _clear_messages() -> void:
	_set_upper_message("")
	_set_lower_message("")


func _set_upper_message(text: String) -> void:
	upper_message_label.text = text


func _set_lower_message(text: String) -> void:
	lower_message_label.text = text


func _pick_random(messages: Array) -> String:
	if messages.is_empty():
		return ""
	return str(messages.pick_random())


func _load_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	var normalized := path.replace("\\", "/")
	if normalized.begins_with("res://"):
		if ResourceLoader.exists(normalized):
			return load(normalized) as Texture2D
		return null
	var assets_index := normalized.find("assets/")
	if assets_index != -1:
		var res_path := "res://" + normalized.substr(assets_index)
		if ResourceLoader.exists(res_path):
			return load(res_path) as Texture2D
	if FileAccess.file_exists(path):
		var image := Image.load_from_file(path)
		if image:
			return ImageTexture.create_from_image(image)
	return null


func _on_play_pressed() -> void:
	_start_match()


func _on_initial_back_pressed() -> void:
	queue_free()


func _on_about_pressed() -> void:
	about_modal.show()


func _on_about_back_pressed() -> void:
	about_modal.hide()


func _on_go_back() -> void:
	if not is_node_ready():
		return
	if about_modal.visible:
		about_modal.hide()
		return
	if minigame_mode:
		queue_free()
