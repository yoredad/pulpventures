class_name CharacterListModal
extends Control

signal character_selected(character: Dictionary)

@onready var title_label: Label = %TitleLabel
@onready var character_list: ItemList = %CharacterList
@onready var details_label: RichTextLabel = %DetailsLabel
@onready var ok_button: TextureButton = %OkButton
@onready var cancel_button: TextureButton = %CancelButton

var _character_types: Array = []
var _character_type := "hero"
var _current_character: Dictionary = {}


func setup(character_types: Array, character_type: String, current_character: Dictionary) -> void:
	_character_types = character_types
	_character_type = character_type
	_current_character = current_character
	if is_node_ready():
		_refresh()


func _ready() -> void:
	cancel_button.pressed.connect(_on_cancel_pressed)
	ok_button.pressed.connect(_on_ok_pressed)
	character_list.item_selected.connect(_on_character_highlighted)
	character_list.item_activated.connect(_on_character_activated)
#	character_list.item_focus_entered.connect(_on_item_focus_entered)
	_refresh()


func _refresh() -> void:
	title_label.text = "SELECT HERO" if _character_type == "hero" else "SELECT VILLAIN"
	character_list.clear()
	details_label.text = ""
	ok_button.disabled = true

	for character in _character_types:
		var index := character_list.add_item(str(character.get("title", "Unknown")))
		character_list.set_item_tooltip_enabled(index, false)

	if _character_types.is_empty():
		return

	var current_id := int(_current_character.get("id", -1))
	var selected_index := 0
	for index in _character_types.size():
		if int(_character_types[index].get("id", -1)) == current_id:
			selected_index = index
			break

	character_list.select(selected_index)
	_on_character_highlighted(selected_index)


func _build_tooltip(character: Dictionary) -> String:
	var parts: PackedStringArray = []
	var summary := _get_summary(character)
	if not summary.is_empty():
		parts.append(summary)
	var names: Array = character.get("names", [])
	if not names.is_empty():
		parts.append("Names: " + ", ".join(PackedStringArray(names)))
	return "\n".join(parts)


func _build_details(character: Dictionary) -> String:
	var lines: PackedStringArray = []
	var summary := _get_summary(character)
	if not summary.is_empty():
		lines.append(summary)

	var names: Array = character.get("names", [])
	if not names.is_empty():
		if not lines.is_empty():
			lines.append("")
		lines.append("[color=#d3a84d][b]Names[/b][/color]")
		lines.append(", ".join(PackedStringArray(names)))

	return "\n".join(lines)


func _get_summary(character: Dictionary) -> String:
	var summary := str(character.get("description", ""))
	if summary.is_empty():
		summary = str(character.get("monologue", ""))
	return summary


func _on_item_focus_entered(index: int) -> void:
	# Tooltip disabled per-item in _refresh(), but ensure clean state
	character_list.tooltip_text = ""


func _on_character_highlighted(index: int) -> void:
	if index < 0 or index >= _character_types.size():
		return
	ok_button.disabled = false
	details_label.text = _build_details(_character_types[index])


func _on_character_activated(index: int) -> void:
	character_list.select(index)
	_on_ok_pressed()


func _on_ok_pressed() -> void:
	var selected := character_list.get_selected_items()
	if selected.is_empty():
		return
	var character: Dictionary = _character_types[selected[0]]
	character_selected.emit(character)
	queue_free()


func _on_cancel_pressed() -> void:
	queue_free()
