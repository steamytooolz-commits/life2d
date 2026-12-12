extends Node
## Holds the current life, the save file and the day loop.

const LifeModel = preload("res://scripts/life_model.gd")
const SAVE_PATH := "user://save.json"

signal state_changed
signal day_passed(summary: Dictionary)

var life: RefCounted = LifeModel.new()
var has_game := false
var load_note := ""
var population: RefCounted = null

func _ready() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var loaded := LifeModel.load_from(SAVE_PATH)
	if loaded == null:
		load_note = "Your old save could not be read. Please start a new life."
		return
	life = loaded
	has_game = true
	if int(loaded.loaded_version) < 4:
		load_note = "Your old save moved to the living city. Welcome back."
		save_game()

func new_game(player_name: String, family_background: String, seed_value: int = 0) -> void:
	life = LifeModel.new()
	life.start_seeded(player_name, family_background, seed_value)
	has_game = true
	load_note = ""
	population = null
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

## Ends the day and saves.
func next_day() -> Dictionary:
	var summary: Dictionary = life.advance_day()
	save_game()
	state_changed.emit()
	day_passed.emit(summary)
	return summary

func save_game() -> bool:
	if not has_game:
		return false
	if population != null:
		life.population_data = population.to_dict()
	return life.save_to(SAVE_PATH)

## The player died. The child takes the family's money, home, work and name.
func continue_as_heir() -> bool:
	if not has_game or not life.has_heir():
		return false
	var result: Dictionary = life.continue_as_heir()
	if not bool(result.get("ok", false)):
		return false
	save_game()
	state_changed.emit()
	return true

func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	has_game = false
	population = null
	life = LifeModel.new()
