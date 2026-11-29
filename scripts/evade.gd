extends Control

const EVADE_IMAGE := preload("res://assets/special/evade.jpg")
const EVADE_SUCCESS_IMAGE := preload("res://assets/special/evade_success.jpg")
const MAN_RIGHT := preload("res://assets/buttons/man_right.jpg")
const MAN_LEFT := preload("res://assets/buttons/man_left.jpg")

const COLUMN_COUNT := 5
const COLUMN_WIDTH := 200
const COLUMN_GAP := 4
const COLUMN_STRIDE := COLUMN_WIDTH + COLUMN_GAP
const COLUMN_X_OFFSET := 32
const PLAYER_Y := 900
const ROUND_COUNT := 20
const FLASHLIGHT_DELAY := 0.75
const BEAM_DELAY := 0.5
const INTRO_DELAY := 3.0
const RESULT_DELAY := 3.0

const ABOUT_TEXT := """[b]How to play:[/b] 20 rounds. Each round, 4 columns show flashlights. Reach the safe column before the beam. Use the left/right buttons or tap the adjacent column; no input locks.

[b]Scoring:[/b] 1 point if the hero is in the safe column at the beam. Score updates at round end, on success only.

[b]Evade check:[/b] The success count is the d20. Add agility and luck modifiers and compare to the villain's raw agility. A raw 0 or 1 fails; a raw 20 succeeds. The math is not shown.

[b]Luck and winner:[/b] Mission mode only: after the check, a raw 20 raises luck by 1; a raw 0 or 1 lowers it by 1. Modified score >= villain agility wins; else the villain wins."""

const VILLAIN_LINES := [
	"Who's there? Come out where I can see you!",
	"I heard something move — check the shadows, boys.",
	"No rat sneaks past me on my watch.",
	"That wasn't the wind, and I don't like surprises.",
	"Show yourself, pal, before I start shooting at shadows.",
	"Someone's been through here, and I aim to find them.",
	"Hold it right there — this place is off-limits after dark.",
	"I smell a prowler, and prowlers don't leave happy.",
	"Sound the alarm if you see so much as a mouse move.",
	"You can run, chump, but you can't hide from me.",
]

const SUCCESS_TAUNTS := [
	"Too slow, boys — you'll have to do better than that!",
	"Is that the best the boss can hire?",
	"You couldn't catch a cold, let alone me!",
	"Thanks for the exercise, fellas — I needed the run!",
	"Next time, try running instead of shouting!",
	"You'll find me when pigs fly, flatfoots!",
	"I was never even here — check your own shadows!",
	"Catch me if you can, but you already couldn't!",
	"Tell the boss I said hello — and goodbye!",
	"You boys are all boots and no brains!",
]

const FAIL_TAUNTS := [
	"Gotcha, pal — you're coming with us, and no funny business.",
	"Well, well, look what the cat dragged in.",
	"Hands up, chump — your sneaking days are over.",
	"The boss is gonna love hearing about this one.",
	"Tie him up tight, boys — this bird's not flying anywhere.",
	"You picked the wrong house to burgle, friend.",
	"That's the end of the line for you, wise guy.",
	"Nice try, but nobody outsmarts the night watch.",
	"Take him to the cellar and keep him quiet.",
	"You're done, pal — and the boss hates surprises.",
]

@onready var _initial_view: Control = %InitialView
@onready var _match_view: Control = %MatchView
@onready var _play_button: TextureButton = %PlayButton
@onready var _initial_back_button: TextureButton = %InitialBackButton
@onready var _about_button: TextureButton = %AboutButton
@onready var _about_modal: Control = %AboutModal
@onready var _about_back_button: TextureButton = %AboutBackButton
@onready var _about_details: RichTextLabel = %AboutDetails
@onready var _villain_portrait: TextureRect = %VillainPortrait
@onready var _message_label: Label = %MessageLabel
@onready var _player_icon: TextureRect = %PlayerIcon
@onready var _score_label: Label = %ScoreLabel
@onready var _left_button: TextureButton = %LeftButton
@onready var _right_button: TextureButton = %RightButton

var minigame_mode := false

var _hero: Dictionary = {}
var _villain: Dictionary = {}
var _columns: Array[Control] = []
var _flashlights: Array[TextureRect] = []
var _beams: Array[TextureRect] = []
var _player_column := 2
var _score := 0
var _round_number := 0
var _match_running := false
var _result_sent := false
var _tree: SceneTree
var _previous_quit_on_go_back: Variant = null


func _ready() -> void:
	_tree = get_tree()
	_disable_quit_on_back()
	_setup_columns()

	var game_state: Node = get_node_or_null("/root/GameState")
	if game_state:
		if game_state.hero.is_empty() or game_state.villain.is_empty():
			game_state.select_random_encounter()
		_hero = game_state.hero
		_villain = game_state.villain
	if _hero.is_empty() or _villain.is_empty():
		push_warning("Evade: hero or villain is missing; using default stats.")

	_connect_buttons()
	_about_details.text = ABOUT_TEXT
	_about_modal.hide()
	_set_message("")
	_set_score(0)
	_player_column = 2
	_player_icon.texture = MAN_RIGHT
	_place_player()
	_hide_flashlights_and_beams()

	if minigame_mode:
		_initial_view.show()
		_match_view.hide()
	else:
		_initial_view.hide()
		_match_view.show()
		call_deferred("_start_match")


func _exit_tree() -> void:
	_match_running = false
	if _tree and _previous_quit_on_go_back != null:
		_tree.set("quit_on_go_back", _previous_quit_on_go_back)


func _notification(what: int) -> void:
	if what == Node.NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_go_back()


func _input(event: InputEvent) -> void:
	if not _keyboard_movement_enabled():
		return
	if not _match_view.visible or _about_modal.visible:
		return
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed:
		return
	match key_event.keycode:
		KEY_LEFT:
			_set_player_column(_player_column - 1)
			get_viewport().set_input_as_handled()
		KEY_RIGHT:
			_set_player_column(_player_column + 1)
			get_viewport().set_input_as_handled()


func _keyboard_movement_enabled() -> bool:
	return OS.has_feature("pc") or OS.is_debug_build()


func _setup_columns() -> void:
	for index in COLUMN_COUNT:
		var column := get_node("MatchView/PlayMat/Column%d" % index) as Control
		_columns.append(column)
		_flashlights.append(column.get_node("Flashlight") as TextureRect)
		_beams.append(column.get_node("Beam") as TextureRect)


func _connect_buttons() -> void:
	_play_button.pressed.connect(_on_play_pressed)
	_initial_back_button.pressed.connect(_on_initial_back_pressed)
	_about_button.pressed.connect(_on_about_pressed)
	_about_back_button.pressed.connect(_on_about_back_pressed)
	_left_button.pressed.connect(_on_left_pressed)
	_right_button.pressed.connect(_on_right_pressed)
	for index in _columns.size():
		_columns[index].gui_input.connect(_on_column_gui_input.bind(index))


func _disable_quit_on_back() -> void:
	if not _tree:
		return
	var current: Variant = _tree.get("quit_on_go_back")
	if current != null:
		_previous_quit_on_go_back = current
		_tree.set("quit_on_go_back", false)


func _on_play_pressed() -> void:
	_start_match()


func _on_initial_back_pressed() -> void:
	_match_running = false
	queue_free()


func _on_about_pressed() -> void:
	_about_modal.show()


func _on_about_back_pressed() -> void:
	_about_modal.hide()


func _on_left_pressed() -> void:
	_set_player_column(_player_column - 1)


func _on_right_pressed() -> void:
	_set_player_column(_player_column + 1)


func _on_go_back() -> void:
	if not is_node_ready():
		return
	if _about_modal.visible:
		_about_modal.hide()
		return
	if minigame_mode:
		_match_running = false
		queue_free()


func _start_match() -> void:
	if _match_running:
		return
	_match_running = true
	_result_sent = false
	_score = 0
	_round_number = 0
	_player_column = 2
	_set_score(0)
	_set_message("")
	_hide_flashlights_and_beams()
	_player_icon.texture = MAN_RIGHT
	_place_player()
	_initial_view.hide()
	_match_view.show()

	var portrait := _load_texture(str(_villain.get("portrait", "")))
	_villain_portrait.texture = portrait if portrait else EVADE_IMAGE
	_set_message(_pick_random(VILLAIN_LINES))

	await get_tree().create_timer(INTRO_DELAY).timeout
	if not is_inside_tree() or not _match_running:
		return
	_start_round()


func _start_round() -> void:
	if not _match_running:
		return
	_round_number += 1
	if _round_number > ROUND_COUNT:
		_finish_match()
		return

	_hide_flashlights_and_beams()
	var safe_column := randi_range(0, COLUMN_COUNT - 1)
	var flashlight_columns: Array[int] = []
	for index in COLUMN_COUNT:
		if index == safe_column:
			continue
		flashlight_columns.append(index)
		_flashlights[index].show()

	await get_tree().create_timer(FLASHLIGHT_DELAY).timeout
	if not is_inside_tree() or not _match_running:
		return

	var success := _player_column == safe_column
	for index in flashlight_columns:
		_beams[index].show()

	await get_tree().create_timer(BEAM_DELAY).timeout
	if not is_inside_tree() or not _match_running:
		return

	if success:
		_score += 1
		_set_score(_score)
	_hide_flashlights_and_beams()

	if _round_number >= ROUND_COUNT:
		_finish_match()
	else:
		_start_round()


func _finish_match() -> void:
	if not _match_running:
		return
	_match_running = false
	_hide_flashlights_and_beams()

	var natural := _score
	var hero_stats: Dictionary = _hero.get("stats", {})
	var villain_stats: Dictionary = _villain.get("stats", {})
	var agility := int(hero_stats.get("agility", 10))
	var luck := int(hero_stats.get("luck", 10))
	var villain_agility := int(villain_stats.get("agility", 10))

	var hero_wins := false
	if natural == 20:
		hero_wins = true
	elif natural <= 1:
		hero_wins = false
	else:
		var total := natural + _stat_modifier(agility) + _stat_modifier(luck)
		hero_wins = total >= villain_agility

	if not minigame_mode:
		if natural == 20:
			_adjust_hero_luck(1)
		elif natural <= 1:
			_adjust_hero_luck(-1)

	if hero_wins:
		_villain_portrait.texture = EVADE_SUCCESS_IMAGE

	_set_message(_pick_random(SUCCESS_TAUNTS if hero_wins else FAIL_TAUNTS))
	_send_result("hero wins" if hero_wins else "villain wins")

	await get_tree().create_timer(RESULT_DELAY).timeout
	if is_inside_tree():
		queue_free()


func _send_result(result: String) -> void:
	if _result_sent:
		return
	_result_sent = true
	var message_bus: Node = get_node_or_null("/root/MessageBus")
	if message_bus:
		message_bus.call("notify", "evade", result)


func _on_column_gui_input(event: InputEvent, index: int) -> void:
	var pressed := false
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		pressed = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		pressed = touch_event.pressed
	if not pressed:
		return
	if absi(index - _player_column) == 1:
		_set_player_column(index)


func _set_player_column(index: int) -> void:
	var target := clampi(index, 0, COLUMN_COUNT - 1)
	if target == _player_column:
		return
	var moving_right := target > _player_column
	_player_column = target
	_player_icon.texture = MAN_RIGHT if moving_right else MAN_LEFT
	_place_player()


func _place_player() -> void:
	_player_icon.position = Vector2(COLUMN_X_OFFSET + _player_column * COLUMN_STRIDE, PLAYER_Y)


func _set_message(text: String) -> void:
	_message_label.text = text


func _set_score(value: int) -> void:
	_score_label.text = str(value)


func _hide_flashlights_and_beams() -> void:
	for index in _flashlights.size():
		_flashlights[index].hide()
		_beams[index].hide()


func _pick_random(messages: Array) -> String:
	if messages.is_empty():
		return ""
	return str(messages.pick_random())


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
