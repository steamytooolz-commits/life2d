extends CanvasLayer
## The phone: stats, money, bag, people, calendar, tasks, awards and settings.

signal closed
signal settings_changed
signal save_requested
signal event_chosen(result: Dictionary)
signal crime_committed(result: Dictionary)
signal gig_accepted(request: Dictionary)

const CityState = preload("res://scripts/city_state.gd")
const Art = preload("res://scripts/art_library.gd")
const Crime = preload("res://data/crime.gd")
const JobCatalog = preload("res://data/job_catalog.gd")
const Gigs = preload("res://data/gigs.gd")
const Weather = preload("res://data/weather.gd")
const LifeModel = preload("res://scripts/life_model.gd")
const Politics = preload("res://data/politics.gd")
const Economy = preload("res://data/economy.gd")
const WorkTasks = preload("res://data/work_tasks.gd")
const Combat = preload("res://data/combat.gd")
const TABS := ["Life", "Stats", "Money", "Bag", "People", "Calendar", "Tasks", "Awards", "News", "Jobs", "Gigs", "Street", "Politics", "Economy", "Dynasty", "Rivals", "Market", "Paper", "Settings"]

class EconomyChart extends Control:
	var points: Array = []

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 82)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func set_points(value: Array) -> void:
		points = value
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("1a2028"))
		if points.size() < 2:
			return
		var colours := [Color("e6b85c"), Color("d9e4ef"), Color("b07a4a")]
		var keys := ["bread", "milk", "coffee"]
		for index in range(keys.size()):
			var key: String = keys[index]
			var values: Array = []
			var highest := 0.01
			for row in points:
				var value := float((row as Dictionary).get(key, 0.0))
				values.append(value)
				highest = maxf(highest, value)
			var line := PackedVector2Array()
			for i in range(values.size()):
				var x := size.x * float(i) / float(values.size() - 1)
				var y := size.y - 8.0 - (float(values[i]) / highest) * (size.y - 18.0)
				line.append(Vector2(x, y))
			draw_polyline(line, colours[index], 2.0)
			draw_string(ThemeDB.fallback_font, Vector2(4 + index * 74, 13), key.capitalize(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, colours[index])

var life: RefCounted
var _root: Control
var _content: VBoxContainer
var _tab := "Life"
var _notice := ""
var _tab_buttons := {}
var _job_notice := ""
var _job_notice_good := true
var _gig_offer: Dictionary = {}
## The owner can switch the touch debug line on from Settings.
var debug_touch := false

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func open(life_model: RefCounted) -> void:
	life = life_model
	_tab = "Life"
	_select("Life")
	visible = true

func close() -> void:
	visible = false
	closed.emit()

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.06, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -272
	card.offset_right = 272
	card.offset_top = -146
	card.offset_bottom = 146
	var style := StyleBoxTexture.new()
	style.texture = Art.PANEL
	style.set_texture_margin_all(8)
	style.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", style)
	_root.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)

	var tabs := GridContainer.new()
	tabs.columns = 2
	tabs.add_theme_constant_override("h_separation", 3)
	tabs.add_theme_constant_override("v_separation", 2)
	tabs.custom_minimum_size = Vector2(188, 0)
	row.add_child(tabs)

	for tab_name in TABS:
		var button := Button.new()
		button.text = tab_name
		button.custom_minimum_size = Vector2(92, 24)
		button.add_theme_font_size_override("font_size", 16)
		var icon_name: String = str({"Life": "mood", "Stats": "health", "Money": "money", "Bag": "hunger",
			"People": "home", "Calendar": "fun", "Tasks": "job", "Awards": "star",
			"News": "map", "Street": "crime", "Jobs": "job", "Gigs": "phone",
			"Settings": "phone"}.get(tab_name, "star"))
		button.icon = Art.icon(str(icon_name))
		button.expand_icon = true
		_style(button, Color("2b333d"))
		button.pressed.connect(func() -> void: _select(tab_name))
		tabs.add_child(button)
		_tab_buttons[tab_name] = button

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	row.add_child(right)

	var header := HBoxContainer.new()
	right.add_child(header)
	var title := _label(header, "Phone", 20, Color("f6e7c8"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_button := Button.new()
	close_button.text = "Back"
	close_button.custom_minimum_size = Vector2(60, 28)
	close_button.add_theme_font_size_override("font_size", 16)
	_style(close_button, Color("2b333d"))
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 4)
	scroll.add_child(_content)

func _select(tab_name: String) -> void:
	_tab = tab_name
	for key in _tab_buttons:
		_style(_tab_buttons[key], Color("2f6d4a") if key == tab_name else Color("2b333d"))
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	match tab_name:
		"Life":
			_show_life()
		"Stats":
			_show_stats()
		"Money":
			_show_money()
		"Bag":
			_show_bag()
		"People":
			_show_people()
		"Calendar":
			_show_calendar()
		"Tasks":
			_show_tasks()
		"Awards":
			_show_awards()
		"News":
			_show_news()
		"Street":
			_show_street()
		"Jobs":
			_show_jobs()
		"Gigs":
			_show_gigs()
		"Politics":
			_show_politics()
		"Economy":
			_show_economy()
		"Dynasty":
			_show_dynasty()
		"Rivals":
			_show_rivals()
		"Market":
			_show_market()
		"Paper":
			_show_paper()
		"Settings":
			_show_settings()

func _show_life() -> void:
	if not life.pending_event.is_empty():
		_label(_content, "A moment in your life", 18, Color("f6e7c8"))
		var event_text := _label(_content, str(life.pending_event.get("text", "")), 16, Color("eef1f5"))
		event_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var choices: Array = life.pending_event.get("choices", [])
		for i in range(choices.size()):
			var choice: Dictionary = choices[i]
			var index := i
			_button(_content, str(choice.get("text", "Choose")), func() -> void: _choose_event(index), Color("33506b"))
		var divider := ColorRect.new()
		divider.color = Color("3d4b5c")
		divider.custom_minimum_size = Vector2(0, 2)
		_content.add_child(divider)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	_content.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(210, 0)
	left.add_theme_constant_override("separation", 3)
	columns.add_child(left)
	_row(left, "Name", life.first_name)
	_row(left, "Age", "%d" % life.age)
	_row(left, "Family", life.family)
	_row(left, "Job", life.job)
	_row(left, "Home", life.home)
	_row(left, "Grade", life.grade)
	_row(left, "Day", "%d (%s)" % [life.day, life.weekday_name()])
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 2)
	columns.add_child(right)
	_label(right, "Life log", 16, Color("8d99a8"))
	for line in life.recent_log(10):
		var item := _label(right, "- " + line, 16, Color("c9d1db"))
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _show_stats() -> void:
	for key in ["health", "happiness", "smarts", "looks", "fitness"]:
		_row(_content, str(key).capitalize(), "%d" % int(life.get_stat(key)))
	for key in ["energy", "hunger", "hygiene", "fun", "thirst"]:
		_row(_content, str(key).capitalize(), "%d" % int(life.get_need(key)))
	_row(_content, "Wet clothes", "%d%%" % int(life.wetness))
	_row(_content, "Rain coat", "Yes" if life.has_coat else "No")
	if life.illness != "":
		_row(_content, "Illness", "%s, %d days" % [str(life.illness).capitalize(), int(life.sick_days)])
		_button(_content, "Doctor ($80)", func() -> void: _heal(_notice, life.treat_cold()), Color("2f6d4a"))
	_label(_content, "Injuries", 16, Color("8d99a8"))
	if life.injuries.is_empty():
		_label(_content, "No injuries.", 16, Color("c9d1db"))
	for injury in life.injuries:
		_row(_content, life.injury_name(str(injury["id"])), "%d days" % int(injury["days_left"]))
		var injury_id := str(injury["id"])
		var cost := int(LifeModel.INJURY_TABLE.get(injury_id, {}).get("cost", 0))
		_button(_content, "Hospital ($%d)" % cost,
			func() -> void: _heal("The hospital", life.treat_injury(injury_id)), Color("33506b"))
	_button(_content, "Dry off at home", func() -> void: _heal("Home", life.dry_off()), Color("2b333d"))
	_button(_content, "Drink water", func() -> void: _heal("Water", life.drink_water()), Color("2b333d"))
	_label(_content, "Skills", 16, Color("8d99a8"))
	for key in ["cooking", "driving", "fitness", "charm"]:
		_row(_content, str(key).capitalize(), "%d" % int(life.get_skill(key)))

func _heal(title: String, result: Dictionary) -> void:
	settings_changed.emit()
	_select("Stats")
	_label(_content, str(result.get("reason", "")), 16, Color("8ee0a0") if bool(result.get("ok", false)) else Color("ff9a8a"))

func _show_money() -> void:
	_row(_content, "Wallet", _money_text(life.money))
	_row(_content, "Bank", _money_text(life.bank))
	_row(_content, "Loan", _money_text(life.loan))
	_row(_content, "Job", life.job)
	_row(_content, "Pay each year", _money_text(life.salary))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 4)
	_content.add_child(actions)
	var wide := Control.SIZE_EXPAND_FILL
	_button(actions, "Deposit $100", func() -> void: _bank(life.bank_deposit(100)), Color("2b333d"))
	_button(actions, "Take $100", func() -> void: _bank(life.bank_withdraw(100)), Color("2b333d"))
	_button(actions, "Loan $2000", func() -> void: _bank(life.take_loan()), Color("33506b"))
	_button(actions, "Pay $100", func() -> void: _bank(life.repay_loan(100)), Color("33506b"))
	for child in actions.get_children():
		child.size_flags_horizontal = wide
	_label(_content, "A loan grows with interest every month.", 16, Color("8d99a8"))

func _bank(result: Dictionary) -> void:
	_notice = str(result.get("reason", ""))
	save_requested.emit()
	_select("Money")
	_label(_content, _notice, 16, Color("8ee0a0") if bool(result.get("ok", false)) else Color("ff9a8a"))

func _show_bag() -> void:
	if life.inventory.is_empty():
		_label(_content, "Your bag is empty. Buy things in the shop.", 16, Color("c9d1db"))
	else:
		for item in life.inventory:
			_label(_content, "- " + str(item), 16, Color("c9d1db"))

func _show_people() -> void:
	if life.contacts.is_empty():
		_label(_content, "You have not met anyone yet. Tap people in town.", 16, Color("c9d1db"))
		return
	for contact in life.contacts:
		_row(_content, "%s (%s)" % [contact["name"], contact["job"]], "Friend %d" % int(contact["friendship"]))

func _show_calendar() -> void:
	_row(_content, "Today", "Day %d, %s" % [life.day, life.weekday_name()])
	_row(_content, "Weather now", Weather.label(str(life.weather)))
	_label(_content, "Forecast", 16, Color("8d99a8"))
	for i in range(life.forecast.size()):
		_row(_content, "Day +%d" % (i + 1), Weather.label(str(life.forecast[i])))
	_row(_content, "Your birthday", "in %d days" % life.birthday_in_days())
	_row(_content, "Age", "%d" % life.age)
	_label(_content, "Exams", 16, Color("8d99a8"))
	if life.age <= 18:
		_label(_content, "A school exam comes every 60 days.", 16, Color("c9d1db"))
	_label(_content, "Friends' birthdays", 16, Color("8d99a8"))
	for contact in life.contacts.slice(0, 8):
		_row(_content, str(contact["name"]), "in %d days" % int(contact["birthday_in"]))

func _show_tasks() -> void:
	for task in life.tasks:
		var mark := "Done" if bool(task["done"]) else "$%d" % int(task["money"])
		_row(_content, str(task["text"]), mark)

func _show_awards() -> void:
	if life.achievements.is_empty():
		_label(_content, "No awards yet.", 16, Color("c9d1db"))
	else:
		for award in life.achievements:
			_label(_content, "- " + str(award), 16, Color("c9d1db"))

func _choose_event(index: int) -> void:
	var result: Dictionary = life.choose_event(index)
	event_chosen.emit(result)
	save_requested.emit()
	_select("Life")
	_label(_content, str(result.get("text", "")), 16, Color("8ee0a0"))

func _show_street() -> void:
	_row(_content, "Wanted level", "%d" % int(life.wanted))
	_row(_content, "Record", "%d crimes" % int(life.convictions))
	_row(_content, "Stolen goods", "%d" % life.stolen_goods.size())
	if life.chase_active:
		_label(_content, "Run to a safe door! The police are close.", 16, Color("ff9a8a"))
	_label(_content, "Crimes - risk is the chance of trouble", 16, Color("8d99a8"))
	for crime in Crime.CRIMES:
		var crime_id := str(crime["id"])
		var risk: int = life.crime_risk(crime_id)
		var block: String = life.crime_blocked(crime_id)
		var pay: Array = crime["pay"]
		var text := "%s - %d%% risk - $%d to $%d" % [str(crime["name"]), risk, int(pay[0]), int(pay[1])]
		var index := crime_id
		if block == "":
			_button(_content, text, func() -> void: _do_crime(index), Color("6a3a3a"))
		else:
			_label(_content, text, 16, Color("6d7682"))
			_label(_content, "  " + block, 16, Color("8d99a8"))
	if life.going_straight:
		_label(_content, "You chose to go straight.", 16, Color("8ee0a0"))
	else:
		_button(_content, "Choose to go straight", func() -> void: _go_straight(), Color("2f6d4a"))

func _do_crime(crime_id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result: Dictionary = life.commit_crime(crime_id, rng)
	settings_changed.emit()
	crime_committed.emit(result)
	_select("Street")
	if bool(result.get("ok", false)):
		var color := Color("8ee0a0") if bool(result.get("success", false)) else Color("ff9a8a")
		var text := "%s  risk %d%%, roll %d" % [result.get("name", "Crime"), int(result["risk"]), int(result["roll"])]
		if bool(result.get("caught", false)):
			text += " - you were caught!"
		elif bool(result.get("reported", false)):
			text += " - a witness reported you!"
		else:
			text += "  +$%d" % int(result["money"])
		_label(_content, text, 16, color)
	else:
		_label(_content, str(result.get("reason", "")), 16, Color("ff9a8a"))

func _go_straight() -> void:
	var result: Dictionary = life.go_straight()
	settings_changed.emit()
	_select("Street")
	_label(_content, str(result.get("reason", "")), 16, Color("8ee0a0"))

func _show_jobs() -> void:
	if not _job_notice.is_empty():
		_label(_content, _job_notice, 16, Color("8ee0a0") if _job_notice_good else Color("ff9a8a"))
	if life.career_id != "":
		var job: Dictionary = life.career_job()
		panel_stub_heading("Current job")
		_row(_content, "Job", life.job)
		_row(_content, "Pay a shift", "$%d" % int(job.get("pay", 0)))
		_row(_content, "Hours", JobCatalog.hours_label(job))
		_row(_content, "Place", str(job.get("place", "")).capitalize())
		_row(_content, "Shift now", life.shift_status())
		_row(_content, "Warnings / strikes", "%d / %d" % [int(life.shift_warnings), int(life.shift_strikes)])
		_row(_content, "Work task", WorkTasks.task_name(WorkTasks.task_for_job(str(life.career_id))))
		_row(_content, "Boss standing", "%d" % int(life.boss_standing))
		_row(_content, "Raises", "%d" % int(life.career_raises))
		panel_stub_note("Go to your workplace at the shift start to work. Late means a warning.")
		_button(_content, "Quit this job", _do_quit_career, Color("6b3535"))
		return
	panel_stub_heading("Week %d job list" % (life.current_week() + 1))
	panel_stub_note("The list changes every week. A short interview is part of applying.")
	for job in life.weekly_jobs():
		var job_id := str(job["id"])
		var gate: String = life.job_gate_reason(job_id)
		var line := "%s - $%d - %s - %s" % [str(job["name"]), int(job["pay"]),
			JobCatalog.hours_label(job), str(job["skill"]).capitalize()]
		_row(_content, line, "%d" % int(job["need"]))
		if gate == "":
			_button(_content, "Apply: %s" % str(job["name"]), func() -> void: _do_interview(job_id), Color("2f6d4a"))
		else:
			_label(_content, "  " + gate, 16, Color("8d99a8"))

func panel_stub_heading(text: String) -> void:
	_label(_content, text, 17, Color("f6e7c8"))

func panel_stub_note(text: String) -> void:
	_label(_content, text, 16, Color("9aa3b0"))

func _do_interview(job_id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result: Dictionary = life.interview_for_job(job_id, rng)
	_job_notice_good = bool(result.get("ok", false))
	if result.has("chance"):
		_job_notice = "%s  Chance %d%%, roll %d." % [str(result["reason"]), int(result["chance"]), int(result["roll"])]
	else:
		_job_notice = str(result.get("reason", ""))
	settings_changed.emit()
	_select("Jobs")

func _do_quit_career() -> void:
	life.quit_career()
	_job_notice = "You quit your job."
	_job_notice_good = true
	settings_changed.emit()
	_select("Jobs")

func _show_gigs() -> void:
	_row(_content, "Your rating", "%.1f / 5.0" % float(life.gig_rating))
	_row(_content, "Gigs done", "%d" % int(life.gig_done))
	for kind in Gigs.KINDS:
		_row(_content, "%s gigs" % str(kind["name"]), "%d" % int(life.gig_kind_counts.get(str(kind["id"]), 0)))
	if not life.gig_active.is_empty():
		var active: Dictionary = life.gig_active
		panel_stub_heading("Active: %s" % str(active.get("name", "Gig")))
		_row(_content, "Distance", "%.1f km" % float(active.get("distance", 1.0)))
		panel_stub_note("Go to the pin on the city map. Your rating drops if you are late.")
		_button(_content, "Cancel this gig", func() -> void: _do_cancel_gig(), Color("6b3535"))
		return
	if not _gig_offer.is_empty():
		var offer: Dictionary = _gig_offer
		panel_stub_heading("New %s request" % str(offer.get("name", "gig")))
		_row(_content, "Distance", "%.1f km" % float(offer.get("distance", 1.0)))
		_row(_content, "Pay now", "$%d" % Gigs.earnings(str(offer["kind"]), float(offer["distance"]),
			life.hour(), life.weather, life.gig_rating, 0))
		panel_stub_note("The pay moves with the hour, the weather and your rating. A tip is a real roll.")
		_button(_content, "Accept this gig", _do_accept_gig, Color("2f6d4a"))
		_button(_content, "Ask for another", func() -> void: _request_gig(str(offer["kind"])), Color("2b333d"))
		return
	panel_stub_heading("Gig apps")
	panel_stub_note("A request comes in. Accept it, then go to the pin on the map.")
	for kind in Gigs.KINDS:
		var kind_id := str(kind["id"])
		_button(_content, "%s app - %s" % [str(kind["name"]), str(kind["short"])],
			func() -> void: _request_gig(kind_id), Color("33506b"))

func _request_gig(kind: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_gig_offer = Gigs.request(kind, rng, life.gig_rating)
	_gig_offer["tip"] = life.gig_tip_roll(rng)
	_select("Gigs")

func _do_accept_gig() -> void:
	if _gig_offer.is_empty():
		return
	var result: Dictionary = life.accept_gig(_gig_offer)
	if bool(result.get("ok", false)):
		var request := _gig_offer
		_gig_offer = {}
		gig_accepted.emit(request)
		close()
	else:
		_label(_content, str(result.get("reason", "")), 16, Color("ff9a8a"))

func _do_cancel_gig() -> void:
	life.cancel_gig()
	settings_changed.emit()
	_select("Gigs")

func _show_politics() -> void:
	var snap: Dictionary = life.political_snapshot()
	if not _notice.is_empty():
		_label(_content, _notice, 16, Color("c9d1db"))
	panel_stub_heading("Politics - %s" % str(snap["stage_name"]))
	if int(snap["stage"]) == 0:
		panel_stub_note("Anyone can enter at 18. Pick a party and work up from volunteer to president.")
		for party in Politics.PARTIES:
			var party_id := str(party["id"])
			_button(_content, "Join the %s - %s" % [str(party["name"]), str(party["idea"])],
				func() -> void: _do_join_party(party_id), Color(str(party["colour"])))
		return
	_row(_content, "Office", str(snap["stage_name"]))
	_row(_content, "Party", str(snap["party"]))
	_row(_content, "Approval", "%d%%" % int(snap["approval"]))
	_row(_content, "Support", "%d%%" % int(snap["support"]))
	_row(_content, "Top rival", "%s (%d respect, %d anger)" % [str(snap["rival_name"]), int(snap["rival_respect"]), int(snap["rival_anger"])])
	_row(_content, "Rival spending", "$%d" % int(snap["rival_spend"]))
	_row(_content, "Town voters", "%d citizens" % int(snap["town_citizens"]))
	_row(_content, "Campaign money", "$%d" % int(snap["funds"]))
	_row(_content, "Scandal heat", "%d%%" % int(snap["heat"]))
	_row(_content, "Next election", "day %d (%d days)" % [int(snap["election_day"]), int(snap["days_to_election"])])
	_row(_content, "Laws passed", "%d" % int(snap["laws_count"]))
	if int(snap["seats"]) > 0:
		_row(_content, "Seats", "%d of 100" % int(snap["seats"]))
	panel_stub_note("Your duty: " + str(snap["stage_duty"]))
	if not bool(snap["duty_done"]):
		_button(_content, "Do your duty today", _do_duty, Color("2f4763"))
	panel_stub_note(str(Politics.STAGE_RULES[clampi(int(snap["stage"]), 0, Politics.STAGE_RULES.size() - 1)]))
	if bool(snap["bribe_offer"]):
		panel_stub_note("A donor offers $300 for your own pocket. Political money stays separate.")
		_button(_content, "Take the $300 bribe", func() -> void: _do_bribe(true), Color("6b3535"))
		_button(_content, "Refuse the bribe", func() -> void: _do_bribe(false), Color("2f6d4a"))
	if bool(snap["donor_offer"]):
		panel_stub_note("A donor offers $200 to the campaign. A favour may follow.")
		_button(_content, "Take the campaign gift", func() -> void: _do_donor(true), Color("6b5a35"))
		_button(_content, "Refuse the gift", func() -> void: _do_donor(false), Color("2b333d"))
	if float(snap["heat"]) >= 35.0:
		panel_stub_note("The press has questions. Answer them.")
		_button(_content, "Deny the story", func() -> void: _do_scandal("deny"), Color("2b333d"))
		_button(_content, "Admit it honestly", func() -> void: _do_scandal("admit"), Color("2f6d4a"))
		_button(_content, "Pay to cover it up", func() -> void: _do_scandal("cover"), Color("6b3535"))
	if int(snap["days_to_election"]) <= 28:
		panel_stub_heading("Campaign")
		panel_stub_note("Speak in the city, knock on doors and buy ads. Each action costs time, energy or campaign money.")
		for spot in Politics.SPEECH_SPOTS:
			var spot_id := str(spot["id"])
			_button(_content, "Speak at the %s" % str(spot["name"]), func() -> void: _do_speech(spot_id), Color("33506b"))
		_button(_content, "Knock on doors", func() -> void: _do_campaign("door"), Color("2f4763"))
		_button(_content, "Buy an ad ($80)", func() -> void: _do_campaign("ad"), Color("6b5a35"))
		_button(_content, "Ask donors for money", func() -> void: _do_campaign("fundraise"), Color("4e6fa8"))
		for promise in Politics.PROMISES:
			var promise_id := str(promise["id"])
			_button(_content, "Promise: %s" % str(promise["text"]), func() -> void: _do_promise(promise_id), Color("2b333d"))
	if int(snap["days_to_election"]) <= 0:
		_button(_content, "Open election night", _do_election, Color("2f6d4a"))
	if int(snap["last_result"].size()) > 0:
		var result: Dictionary = snap["last_result"]
		panel_stub_heading("Last result")
		for line in result.get("lines", []):
			_label(_content, str(line), 16, Color("c9d1db"))
		for line in result.get("seat_lines", []):
			_label(_content, str(line), 16, Color("c9d1db"))
	if int(snap["stage"]) >= 3:
		panel_stub_heading("Laws")
		panel_stub_note("Each law changes the city. Every law has winners and losers.")
		var laws: Array = snap["laws"]
		for law in Politics.LAWS:
			var law_id := str(law["id"])
			if laws.has(law_id):
				_label(_content, "In force: " + str(law["name"]), 16, Color("8ee0a0"))
			else:
				_button(_content, "Pass: %s ($%d)" % [str(law["name"]), int(law["cost"])],
					func() -> void: _do_law(law_id), Color("2f4763"))
	if int(snap["stage"]) > 1:
		_button(_content, "Step down one step", _do_step_down, Color("6b3535"))

func _show_dynasty() -> void:
	if not _notice.is_empty():
		_label(_content, _notice, 16, Color("c9d1db"))
	panel_stub_heading("Family tree - generation %d" % int(life.dynasty_generation()))
	panel_stub_note("Your child takes your money, home, job level and reputation. The family goes on.")
	for member in life.family_tree():
		var alive := "alive" if bool(member.get("alive", false)) else "dead"
		var office := str(member.get("office", ""))
		var office_text := office if office != "" else "no office"
		_row(_content, "Gen %d %s" % [int(member.get("gen", 0)), str(member.get("relation", "Family"))],
			"%s - %s - %s" % [str(member.get("name", "")), office_text, alive])
	if life.dead:
		panel_stub_note("Your life has ended. Your child can carry the family name.")
		_button(_content, "Play as your child", _do_heir, Color("2f6d4a"))

func _show_rivals() -> void:
	if not _notice.is_empty():
		_label(_content, _notice, 16, Color("c9d1db"))
	panel_stub_heading("Three rivals")
	panel_stub_note("They act on their own. Help them to cool anger, or dig for a story to expose them.")
	for rival in life.rival_snapshot():
		var rival_name := str(rival.get("name", "Rival"))
		_row(_content, rival_name, "respect %d, anger %d" % [int(rival.get("respect", 0)), int(rival.get("anger", 0))])
		_label(_content, str(rival.get("story", "")), 16, Color("9aa3b0"))
		_button(_content, "Help %s ($200)" % rival_name, func() -> void: _do_rival(rival_name, "help"), Color("2f6d4a"))
		_button(_content, "Expose %s ($150)" % rival_name, func() -> void: _do_rival(rival_name, "expose"), Color("6b3535"))

func _show_market() -> void:
	if not _notice.is_empty():
		_label(_content, _notice, 16, Color("c9d1db"))
	panel_stub_heading("Market power")
	panel_stub_note("Buy low and hold. Your stock takes goods off the shelf and moves the price. Sell at the top.")
	for good_id in ["bread", "tools", "food"]:
		var key := str(good_id)
		var price: int = life.economy_good_price(key)
		var held: int = int(life.goods_stock.get(key, 0))
		var trend: String = Economy.change_text(life.city, key)
		_row(_content, "%s $%d" % [key.capitalize(), price], "held %d, %s %s" % [held, Economy.arrow(life.city, key), trend])
		_button(_content, "Buy 1 for $%d" % price, func() -> void: _do_stock(key, true), Color("2f6d4a"))
		_button(_content, "Sell 1 for $%d" % price, func() -> void: _do_stock(key, false), Color("6b5a35"))
	panel_stub_note("You can hold up to 50 of each good. A shortage you cause can raise the price for everyone.")

func _show_paper() -> void:
	if not _notice.is_empty():
		_label(_content, _notice, 16, Color("c9d1db"))
	panel_stub_heading("The town paper")
	panel_stub_note("A new story comes each week. Stories name you and change approval and how people treat you.")
	var stories: Array = life.paper_snapshot()
	if stories.is_empty():
		_label(_content, "No story yet. Sleep until the end of the week.", 16, Color("c9d1db"))
	else:
		for i in range(stories.size() - 1, maxi(-1, stories.size() - 7), -1):
			var story: Dictionary = stories[i]
			_label(_content, "Day %d: %s" % [int(story.get("day", 0)), str(story.get("headline", ""))], 16, Color("f6e7c8"))
			var text := _label(_content, str(story.get("text", "")), 16, Color("c9d1db"))
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(_content, "Pay a journalist $300", _do_pay_journalist, Color("6b5a35"))

func _show_economy() -> void:
	var snap: Dictionary = life.economy_snapshot()
	if not _notice.is_empty():
		_label(_content, _notice, 16, Color("c9d1db"))
	panel_stub_heading("City economy - %s" % str(snap["cycle_name"]))
	_row(_content, "Inflation", "%+d%%" % int(snap["inflation"]))
	_row(_content, "Wages", "%d%%" % int(round(float(snap["wage_index"]) * 100.0)))
	_row(_content, "Rent level", "%d%%" % int(round(float(snap["rent_index"]) * 100.0)))
	_row(_content, "Loan rate", "%.1f%% a month" % (float(snap["loan_rate"]) * 100.0))
	_row(_content, "Savings rate", "%.1f%% a month" % (float(snap["savings_rate"]) * 100.0))
	if (snap["history"] as Array).is_empty():
		panel_stub_note("No price history yet. Sleep one day to start the chart.")
	else:
		var chart := EconomyChart.new()
		_content.add_child(chart)
		chart.set_points(snap["history"])
		panel_stub_note("Last 30 days: bread, milk and coffee.")
	panel_stub_heading("Today's prices")
	for row in snap["rows"]:
		var text := "%s %s $%d" % [str(row["arrow"]), str(row["name"]), int(row["price"])]
		_row(_content, text, "was $%d, %s" % [int(row["yesterday"]), str(row["change"])])
	var drivers: Array = snap["drivers"]
	if not drivers.is_empty():
		panel_stub_heading("Why prices move")
		for line in drivers:
			_label(_content, "- " + str(line), 16, Color("c9d1db"))
	panel_stub_heading("Store goods at home")
	var stock_map: Dictionary = snap["stock"]
	for stock_id in ["bread", "milk", "coffee"]:
		var stock_key := str(stock_id)
		var stock_price: int = life.economy_good_price(stock_key)
		var held: int = int(stock_map.get(stock_key, 0))
		_row(_content, "%s (%d held)" % [stock_key.capitalize(), held], "$%d each" % stock_price)
		_button(_content, "Buy 1 %s for $%d" % [stock_key, stock_price],
			func() -> void: _do_stock(stock_key, true), Color("2f6d4a"))
		_button(_content, "Sell 1 %s for $%d" % [stock_key, stock_price],
			func() -> void: _do_stock(stock_key, false), Color("6b5a35"))
	panel_stub_heading("Your money")
	_row(_content, "Wallet", _money_text(life.money))
	_row(_content, "Savings", _money_text(life.bank))
	_row(_content, "Loan", _money_text(life.loan))
	_button(_content, "Save $100", func() -> void: _do_bank_action("deposit"), Color("2f6d4a"))
	_button(_content, "Take $100 out", func() -> void: _do_bank_action("withdraw"), Color("2b333d"))
	_button(_content, "Take a $2000 loan", func() -> void: _do_bank_action("loan"), Color("6b5a35"))
	_button(_content, "Repay $100 of the loan", func() -> void: _do_bank_action("repay"), Color("2b333d"))

func _do_join_party(party_id: String) -> void:
	_notice = str(life.join_party(party_id)["reason"])
	settings_changed.emit()
	_select("Politics")

func _do_speech(spot_id: String) -> void:
	_notice = str(life.do_campaign_action("speech", spot_id)["reason"])
	settings_changed.emit()
	_select("Politics")

func _do_campaign(action: String) -> void:
	_notice = str(life.do_campaign_action(action)["reason"])
	settings_changed.emit()
	_select("Politics")

func _do_promise(promise_id: String) -> void:
	_notice = str(life.make_promise(promise_id)["reason"])
	settings_changed.emit()
	_select("Politics")

func _do_bribe(take: bool) -> void:
	var result: Dictionary = life.take_bribe() if take else life.refuse_bribe()
	_notice = str(result["reason"])
	settings_changed.emit()
	_select("Politics")

func _do_donor(take: bool) -> void:
	var result: Dictionary = life.accept_donor() if take else life.refuse_donor()
	_notice = str(result["reason"])
	settings_changed.emit()
	_select("Politics")

func _do_scandal(choice: String) -> void:
	_notice = str(life.answer_scandal(choice)["reason"])
	settings_changed.emit()
	_select("Politics")

func _do_step_down() -> void:
	_notice = str(life.step_down("You stepped down one step.")["reason"])
	settings_changed.emit()
	_select("Politics")

func _do_law(law_id: String) -> void:
	var result: Dictionary = life.pass_law(law_id)
	_notice = str(result["reason"])
	if bool(result.get("ok", false)):
		var law: Dictionary = result.get("law", {})
		_notice += " Winners: %s. Losers: %s." % [str(law.get("winners", "")), str(law.get("losers", ""))]
	settings_changed.emit()
	_select("Politics")

func _do_election() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result: Dictionary = life.hold_political_election(rng, true)
	_notice = str(result.get("reason", ""))
	settings_changed.emit()
	_select("Politics")

func _do_duty() -> void:
	_notice = str(life.do_political_duty()["reason"])
	settings_changed.emit()
	_select("Politics")

func _do_rival(rival_name: String, action: String) -> void:
	var result: Dictionary
	if action == "help":
		result = life.help_rival(rival_name)
	else:
		result = life.expose_rival(rival_name)
	_notice = str(result.get("reason", ""))
	settings_changed.emit()
	_select("Rivals")

func _do_pay_journalist() -> void:
	_notice = str(life.pay_journalist()["reason"])
	settings_changed.emit()
	_select("Paper")

func _do_heir() -> void:
	_notice = str(life.continue_as_heir()["reason"])
	settings_changed.emit()
	_select("Dynasty")

func _do_stock(good_id: String, buy: bool) -> void:
	var result: Dictionary
	if buy:
		result = life.buy_good_stock(good_id)
	else:
		result = life.sell_good_stock(good_id)
	_notice = str(result["reason"])
	settings_changed.emit()
	_select("Economy")

func _do_bank_action(action: String) -> void:
	var result: Dictionary
	match action:
		"deposit":
			result = life.bank_deposit(100)
		"withdraw":
			result = life.bank_withdraw(100)
		"loan":
			result = life.take_loan()
		_:
			result = life.repay_loan(100)
	_notice = str(result["reason"])
	settings_changed.emit()
	_select("Economy")

func _show_news() -> void:
	var city: Dictionary = life.city
	_row(_content, "Public mood", "%d" % int(round(float(city.get("public_mood", 50.0)))))
	_row(_content, "Pay level", "%d%%" % int(round(float(city.get("pay_index", 1.0)) * 100.0)))
	_row(_content, "Prices", "%d%%" % int(round(float(city.get("price_index", 1.0)) * 100.0)))
	_row(_content, "Economy cycle", life.economy_snapshot()["cycle_name"])
	_row(_content, "Inflation", "%+d%%" % int(life.economy_snapshot()["inflation"]))
	_row(_content, "People speak of you", "%d" % life.reputation)
	_label(_content, CityState.quote(city, life.reputation), 16, Color("f6e7c8"))
	_label(_content, "City news", 16, Color("8d99a8"))
	var news: Array = city.get("news", [])
	if news.is_empty():
		_label(_content, "Nothing has happened yet.", 16, Color("c9d1db"))
		return
	for i in range(news.size() - 1, maxi(-1, news.size() - 13), -1):
		var item := _label(_content, "- " + str(news[i]), 16, Color("c9d1db"))
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _show_settings() -> void:
	_label(_content, "Touch debug line", 16, Color("8d99a8"))
	_label(_content, "Shows the last touch, the finger id, the move vector and the speed.", 16, Color("c9d1db"))
	_button(_content, "Touch debug: %s" % ("ON" if debug_touch else "OFF"),
		_toggle_touch_debug, Color("2f6d4a") if debug_touch else Color("2b333d"))
	_label(_content, "Weapon in hand", 16, Color("8d99a8"))
	for assault in Combat.all():
		var assault_id := str(assault["id"])
		var kind := Combat.ammo_kind(assault_id)
		var text := "%s - %d damage" % [str(assault["name"]), int(assault["damage"])]
		if kind != "":
			text += ", ammo %d" % life.ammo_left(kind)
		_button(_content, text, func() -> void: _equip(assault_id),
			Color("6b3a3a") if str(life.weapon_id) == assault_id else Color("2b333d"))
	_button(_content, "Buy 6 bullets ($%d)" % (Combat.ammo_price("bullet") * 6),
		func() -> void: _buy_ammo("bullet"), Color("6b5a35"))
	_button(_content, "Buy 6 shells ($%d)" % (Combat.ammo_price("shell") * 6),
		func() -> void: _buy_ammo("shell"), Color("6b5a35"))
	_label(_content, "Day length", 16, Color("8d99a8"))
	for pair in [["short", "Short - 90 seconds"], ["normal", "Normal - 90 minutes"], ["long", "Long - 3 hours"]]:
		var key: String = pair[0]
		var color := Color("2f6d4a") if life.day_length == key else Color("2b333d")
		_button(_content, str(pair[1]), func() -> void: _set_day_length(key), color)
	_button(_content, "Save the game now", _save_now, Color("2b333d"))
	_label(_content, "The game saves by itself each morning.", 16, Color("8d99a8"))

func _toggle_touch_debug() -> void:
	debug_touch = not debug_touch
	settings_changed.emit()
	_select("Settings")

func _equip(assault_id: String) -> void:
	life.equip_assault(assault_id)
	settings_changed.emit()
	_select("Settings")

func _buy_ammo(kind: String) -> void:
	life.buy_ammo(kind, 6)
	settings_changed.emit()
	_select("Settings")

func _set_day_length(key: String) -> void:
	life.day_length = key
	settings_changed.emit()
	_select("Settings")

func _save_now() -> void:
	save_requested.emit()
	_label(_content, "Saved.", 16, Color("8ee0a0"))

func _row(parent: Node, left: String, right: String) -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)
	var left_label := _label(box, left, 16, Color("9aa3b0"))
	left_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right_label := _label(box, right, 16, Color("eef1f5"))
	right_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_label.autowrap_mode = TextServer.AUTOWRAP_OFF

func _money_text(amount: int) -> String:
	if amount < 0:
		return "-$%d" % absi(amount)
	return "$%d" % amount

func _label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(node)
	return node

func _button(parent: Node, text: String, pressed: Callable, color: Color) -> void:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(0, 34)
	node.add_theme_font_size_override("font_size", 16)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style(node, color)
	node.pressed.connect(pressed)
	parent.add_child(node)

func _style(button: Button, color: Color) -> void:
	button.add_theme_stylebox_override("normal", _button_box(color, Art.BUTTON_NORMAL))
	button.add_theme_stylebox_override("hover", _button_box(color.lightened(0.12), Art.BUTTON_HOVER))
	button.add_theme_stylebox_override("pressed", _button_box(color.lightened(0.12), Art.BUTTON_PRESSED))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", Color("f4f6f9"))

func _button_box(color: Color, texture: Texture2D) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.set_texture_margin_all(5)
	style.set_content_margin_all(4)
	style.modulate_color = color.lightened(0.55)
	return style
