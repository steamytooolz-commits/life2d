extends CanvasLayer
## One short work task. Six task types, one minute, clear goal and score.
## Landscape 568x320, large touch targets, works while the world is paused.

const WorkTasks = preload("res://data/work_tasks.gd")

class DragBox extends Button:
	var payload := "box"

	func _get_drag_data(_at: Vector2) -> Variant:
		var preview := Label.new()
		preview.text = text
		preview.add_theme_font_size_override("font_size", 18)
		set_drag_preview(preview)
		return {"box": payload}

class DropSlot extends Button:
	var slot := 0
	var on_drop := Callable()

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return typeof(data) == TYPE_DICTIONARY and (data as Dictionary).has("box")

	func _drop_data(_at: Vector2, _data: Variant) -> void:
		if on_drop.is_valid():
			on_drop.call(slot)

signal closed
signal finished(result: Dictionary)

var life: RefCounted
var on_change := Callable()
var session: Dictionary = {}
var late := false
var _playing := false
var _time_left := 60.0
var _root: Control
var _title: Label
var _prompt: Label
var _order: Label
var _timer: Label
var _score: Label
var _options: GridContainer
var _result: VBoxContainer
var _rng := RandomNumberGenerator.new()
var _built := false

func setup(life_model: RefCounted, changed: Callable) -> void:
	life = life_model
	on_change = changed
	layer = 42
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()

func _ready() -> void:
	if _built:
		return
	_built = true
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color("10151a")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(shade)
	_title = Label.new()
	_title.position = Vector2(14, 8)
	_title.size = Vector2(400, 28)
	_title.add_theme_font_size_override("font_size", 21)
	_title.add_theme_color_override("font_color", Color("f6e7c8"))
	_root.add_child(_title)
	_timer = Label.new()
	_timer.position = Vector2(430, 8)
	_timer.size = Vector2(124, 28)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_timer.add_theme_font_size_override("font_size", 21)
	_root.add_child(_timer)
	_score = Label.new()
	_score.position = Vector2(14, 38)
	_score.size = Vector2(540, 22)
	_score.add_theme_font_size_override("font_size", 16)
	_score.add_theme_color_override("font_color", Color("8ee0a0"))
	_root.add_child(_score)
	_prompt = Label.new()
	_prompt.position = Vector2(14, 66)
	_prompt.size = Vector2(540, 28)
	_prompt.add_theme_font_size_override("font_size", 18)
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_prompt)
	_order = Label.new()
	_order.position = Vector2(14, 94)
	_order.size = Vector2(540, 34)
	_order.add_theme_font_size_override("font_size", 18)
	_order.add_theme_color_override("font_color", Color("ffcf7a"))
	_order.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_order)
	_options = GridContainer.new()
	_options.columns = 3
	_options.position = Vector2(14, 138)
	_options.size = Vector2(540, 142)
	_options.add_theme_constant_override("h_separation", 8)
	_options.add_theme_constant_override("v_separation", 8)
	_root.add_child(_options)
	_result = VBoxContainer.new()
	_result.position = Vector2(44, 70)
	_result.size = Vector2(480, 220)
	_result.add_theme_constant_override("separation", 8)
	_root.add_child(_result)
	visible = false
	set_process(false)

func open(building: Dictionary) -> void:
	visible = true
	_playing = false
	_result.visible = false
	_options.visible = false
	_prompt.visible = false
	_order.visible = false
	_title.text = "Work task"
	_score.text = ""
	var start: Dictionary = life.start_work_task(_rng.randi_range(1, 900000))
	if not bool(start.get("ok", false)):
		_show_message(str(start.get("reason", "You cannot work now.")), false)
		return
	session = start["session"]
	late = bool(start.get("late", false))
	_time_left = 60.0
	_playing = true
	set_process(true)
	_title.text = WorkTasks.task_name(str(session["task"]))
	_prompt.visible = true
	_order.visible = true
	_options.visible = true
	_show_round()

func _show_message(text: String, ok: bool) -> void:
	_result.visible = true
	_options.visible = false
	_prompt.visible = false
	_order.visible = false
	_timer.text = ""
	for child in _result.get_children():
		child.queue_free()
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color("8ee0a0") if ok else Color("ff9a8a"))
	_result.add_child(label)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(150, 44)
	close.pressed.connect(_close)
	_result.add_child(close)

func _show_round() -> void:
	for child in _options.get_children():
		child.queue_free()
	var index := int(session.get("index", 0))
	var rounds: Array = session.get("rounds", [])
	if index >= rounds.size():
		_finish()
		return
	var round_data: Dictionary = rounds[index]
	var task := str(session.get("task", ""))
	_prompt.text = "Round %d of %d" % [index + 1, rounds.size()]
	_order.text = ""
	match task:
		WorkTasks.SERVE:
			_order.text = "Order: " + " + ".join(round_data.get("order", []))
			_prompt.text += " - tap the first item in the order."
		WorkTasks.SORT:
			_order.text = "Box: %s" % str(round_data.get("box", ""))
			_prompt.text += " - which slot does it go in?"
		WorkTasks.DEAL:
			_order.text = str(round_data.get("ask", ""))
			_prompt.text += " - choose the right answer."
		WorkTasks.ROUTE:
			_order.text = "Next stop: %s" % str(round_data.get("stop", ""))
			_prompt.text += " - tap the right door."
		WorkTasks.READ:
			_order.text = str(round_data.get("look", ""))
			_prompt.text += " - pick the best line."
		WorkTasks.STEPS:
			_order.text = "Next step: %s" % str(round_data.get("step", ""))
			_prompt.text += " - keep the steps in order."
	var choices: Array = round_data.get("options", [])
	if task == WorkTasks.SORT:
		_options.columns = 3
		var drag := DragBox.new()
		drag.text = "DRAG BOX\n%s" % str(round_data.get("box", ""))
		drag.payload = str(round_data.get("box", "box"))
		drag.custom_minimum_size = Vector2(174, 52)
		drag.add_theme_font_size_override("font_size", 16)
		drag.pressed.connect(func() -> void: _choose(int(round_data.get("answer", 0))))
		_options.add_child(drag)
		for i in range(choices.size()):
			var slot := DropSlot.new()
			slot.text = "SLOT\n%s" % str(choices[i])
			slot.slot = i
			slot.custom_minimum_size = Vector2(174, 52)
			slot.add_theme_font_size_override("font_size", 16)
			var choice := i
			slot.on_drop = func(_slot: int) -> void: _choose(choice)
			slot.pressed.connect(func() -> void: _choose(choice))
			_options.add_child(slot)
		_timer.text = "%d s" % int(ceil(_time_left))
		_score.text = "Score %d   Correct %d   Wrong %d" % [int(session.get("score", 0)),
			int(session.get("correct", 0)), int(session.get("wrong", 0))]
		return
	_options.columns = 3
	for i in range(choices.size()):
		var button := Button.new()
		button.text = str(choices[i])
		button.custom_minimum_size = Vector2(174, 44)
		button.add_theme_font_size_override("font_size", 16)
		var choice := i
		button.pressed.connect(func() -> void: _choose(choice))
		_options.add_child(button)
	_timer.text = "%d s" % int(ceil(_time_left))
	_score.text = "Score %d   Correct %d   Wrong %d" % [int(session.get("score", 0)),
		int(session.get("correct", 0)), int(session.get("wrong", 0))]

func _choose(choice: int) -> void:
	if not _playing:
		return
	var answer: Dictionary = WorkTasks.submit(session, choice)
	if not bool(answer.get("ok", false)):
		return
	_score.text = "Score %d   Correct %d   Wrong %d" % [int(session.get("score", 0)),
		int(session.get("correct", 0)), int(session.get("wrong", 0))]
	if bool(answer.get("done", false)):
		_finish()
	else:
		_show_round()

func _process(delta: float) -> void:
	if not _playing:
		return
	_time_left = maxf(0.0, _time_left - delta)
	_timer.text = "%d s" % int(ceil(_time_left))
	if _time_left <= 0.0:
		session["index"] = (session.get("rounds", []) as Array).size()
		_finish()

func _finish() -> void:
	if not _playing:
		return
	_playing = false
	set_process(false)
	session["index"] = (session.get("rounds", []) as Array).size()
	var result: Dictionary = life.finish_work_task(session, late)
	if on_change.is_valid():
		on_change.call()
	finished.emit(result)
	_show_result(result)

func _show_result(result: Dictionary) -> void:
	_options.visible = false
	_prompt.visible = false
	_order.visible = false
	_timer.text = ""
	_title.text = "Shift done" if bool(result.get("ok", false)) else "Shift not worked"
	_result.visible = true
	for child in _result.get_children():
		child.queue_free()
	var score := Label.new()
	score.text = "Score %d   Grade %d%%" % [int(result.get("score", session.get("score", 0))), int(result.get("grade", 0))]
	score.add_theme_font_size_override("font_size", 22)
	score.add_theme_color_override("font_color", Color("ffcf7a"))
	_result.add_child(score)
	var pay := Label.new()
	pay.text = "Pay +$%d   Boss standing %d" % [int(result.get("pay", 0)), int(result.get("standing", life.boss_standing))]
	pay.add_theme_font_size_override("font_size", 19)
	pay.add_theme_color_override("font_color", Color("8ee0a0"))
	_result.add_child(pay)
	var note := Label.new()
	note.text = str(result.get("note", result.get("reason", "")))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(480, 40)
	note.add_theme_font_size_override("font_size", 16)
	_result.add_child(note)
	var close := Button.new()
	close.text = "Back to the city"
	close.custom_minimum_size = Vector2(190, 44)
	close.pressed.connect(_close)
	_result.add_child(close)
	_score.text = ""

func _close() -> void:
	visible = false
	_playing = false
	set_process(false)
	closed.emit()
