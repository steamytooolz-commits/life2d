extends RefCounted
## The game clock. At normal speed one full day takes 90 real minutes.

const MINUTES_PER_DAY := 1440.0

var speed := 1
var paused := false

const SPEEDS := [0, 1, 2, 8]

func seconds_per_day(life: RefCounted) -> float:
	return float(LifeModel.DAY_LENGTHS.get(life.day_length, 5400.0))

func minutes_per_real_second(life: RefCounted) -> float:
	if paused or speed == 0:
		return 0.0
	return MINUTES_PER_DAY / seconds_per_day(life) * float(speed)

## Moves the life clock. Returns the minutes that passed.
func tick(delta: float, life: RefCounted) -> float:
	var amount := minutes_per_real_second(life) * delta
	if amount <= 0.0:
		return 0.0
	life.advance_clock(amount)
	return amount

func set_speed(value: int) -> void:
	speed = value
	paused = value == 0

func toggle_pause() -> void:
	if speed == 0:
		set_speed(1)
	else:
		set_speed(0)

func is_paused() -> bool:
	return paused

## The real seconds one full day takes at the current speed.
func real_seconds_for_day(life: RefCounted) -> float:
	if speed == 0:
		return 0.0
	return seconds_per_day(life) / float(speed)

const LifeModel = preload("res://scripts/life_model.gd")
