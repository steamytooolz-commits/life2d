extends Node
## Holds the current life and keeps the save file up to date.
## Other parts of the game read the life from here.

const LifeModel = preload("res://scripts/life_model.gd")
const SAVE_PATH := "user://save.json"

signal state_changed
signal year_passed(info: Dictionary)

var life: RefCounted = LifeModel.new()
var has_game := false

func _ready() -> void:
	var loaded := LifeModel.load_from(SAVE_PATH)
	if loaded != null:
		life = loaded
		has_game = true

func new_game(player_name: String, family_background: String) -> void:
	life = LifeModel.new()
	life.start(player_name, family_background)
	has_game = true
	save_game()
	state_changed.emit()

func continue_game() -> bool:
	var loaded := LifeModel.load_from(SAVE_PATH)
	if loaded == null:
		return false
	life = loaded
	has_game = true
	state_changed.emit()
	return true

func next_year() -> Dictionary:
	var info: Dictionary = life.advance_year()
	save_game()
	state_changed.emit()
	year_passed.emit(info)
	return info

func save_game() -> bool:
	if not has_game:
		return false
	return life.save_to(SAVE_PATH)

func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	has_game = false
	life = LifeModel.new()
