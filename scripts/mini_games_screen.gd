extends Control

const MENU_SCENE := "res://scenes/menu_screen.tscn"
const ABOUT_MODAL_SCENE := preload("res://scenes/character_about_modal.tscn")
const OUTWIT_SCENE := preload("res://scenes/outwit.tscn")
const SEDUCE_SCENE := preload("res://scenes/seduce.tscn")
const EVADE_SCENE := preload("res://scenes/evade.tscn")

@onready var back_button: TextureButton = %BackButton
@onready var hero_about_button: TextureButton = %HeroAboutButton
@onready var villain_about_button: TextureButton = %VillainAboutButton
@onready var evade_button: TextureButton = %EvadeButton
@onready var outwit_button: TextureButton = %OutwitButton
@onready var seduce_button: TextureButton = %SeduceButton
@onready var hero_name_label: Label = %HeroNameLabel
@onready var villain_name_label: Label = %VillainNameLabel
@onready var message_area: RichTextLabel = %MessageArea


func _ready() -> void:
	var game_state: Node = get_node_or_null("/root/GameState")
	if game_state:
		game_state.select_random_villain()
		if not game_state.hero_types.is_empty():
			game_state.select_hero(game_state.hero_types.pick_random() as Dictionary)
		hero_name_label.text = str(game_state.hero.get("name", ""))
		villain_name_label.text = str(game_state.villain.get("name", ""))
	var message_bus: Node = get_node_or_null("/root/MessageBus")
	if message_bus:
		message_bus.unregister("outwit", self)
		message_bus.register("outwit", self)
		message_bus.unregister("seduce", self)
		message_bus.register("seduce", self)
		message_bus.unregister("evade", self)
		message_bus.register("evade", self)
	hero_about_button.pressed.connect(_on_about_pressed.bind("hero"))
	villain_about_button.pressed.connect(_on_about_pressed.bind("villain"))
	evade_button.pressed.connect(_on_evade_pressed)
	outwit_button.pressed.connect(_on_outwit_pressed)
	seduce_button.pressed.connect(_on_seduce_pressed)
	back_button.pressed.connect(_on_back_pressed)
	_refresh_seduce_button()


func _exit_tree() -> void:
	var message_bus: Node = get_node_or_null("/root/MessageBus")
	if message_bus:
		message_bus.unregister("outwit", self)
		message_bus.unregister("seduce", self)
		message_bus.unregister("evade", self)


func notify(topic: String, message: String) -> void:
	if topic == "outwit" or topic == "seduce" or topic == "evade":
		message_area.text = message


func _on_about_pressed(character_type: String) -> void:
	var game_state: Node = get_node_or_null("/root/GameState")
	if not game_state:
		return
	var character: Dictionary = game_state.hero if character_type == "hero" else game_state.villain
	if character.is_empty():
		return
	var modal: CharacterAboutModal = ABOUT_MODAL_SCENE.instantiate()
	add_child(modal)
	modal.character_changed.connect(_on_character_changed)
	modal.show_character(character, character_type)


func _on_character_changed(character_type: String, character: Dictionary) -> void:
	if character_type == "hero":
		hero_name_label.text = str(character.get("name", ""))
	else:
		villain_name_label.text = str(character.get("name", ""))
		_refresh_seduce_button()


func _refresh_seduce_button() -> void:
	var game_state: Node = get_node_or_null("/root/GameState")
	var is_female := false
	if game_state:
		is_female = str(game_state.villain.get("gender", "")).to_upper() == "F"
	seduce_button.disabled = not is_female
	seduce_button.modulate = Color(1, 1, 1, 1) if is_female else Color(1, 1, 1, 0.5)


func _on_evade_pressed() -> void:
	var evade: Control = EVADE_SCENE.instantiate()
	evade.set("minigame_mode", true)
	add_child(evade)


func _on_outwit_pressed() -> void:
	var outwit: Control = OUTWIT_SCENE.instantiate()
	outwit.set("minigame_mode", true)
	add_child(outwit)


func _on_seduce_pressed() -> void:
	var game_state: Node = get_node_or_null("/root/GameState")
	if not game_state or str(game_state.villain.get("gender", "")).to_upper() != "F":
		return
	var seduce: Control = SEDUCE_SCENE.instantiate()
	seduce.set("minigame_mode", true)
	add_child(seduce)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)
