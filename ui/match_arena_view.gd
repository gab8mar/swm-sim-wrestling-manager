class_name MatchArenaView
extends Control
## Arena de Simulación Opción B: retratos 2D chocando (Tween) + feed narrativo play-by-play.

var _stage: Control
var _doll_a: PaperDollView
var _doll_b: PaperDollView
var _name_a_lbl: Label
var _name_b_lbl: Label
var _vs_lbl: Label
var _flash_rect: ColorRect
var _feed: RichTextLabel
var _play_btn: Button
var _next_btn: Button
var _quick_btn: Button

var _match_data: Dictionary = {}
var _steps: Array = []
var _step_idx: int = 0
var _is_playing: bool = false
var _timer: Timer
var _active_tween: Tween = null


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	# Escenario visual con retratos 2D
	var arena_panel := PanelContainer.new()
	arena_panel.custom_minimum_size = Vector2(300, 220)
	vbox.add_child(arena_panel)

	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(300, 200)
	_stage.clip_contents = true
	arena_panel.add_child(_stage)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	_stage.add_child(hbox)

	var side_a := VBoxContainer.new()
	side_a.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(side_a)
	_doll_a = PaperDollView.new()
	_doll_a.custom_minimum_size = Vector2(150, 150)
	side_a.add_child(_doll_a)
	_name_a_lbl = Label.new()
	_name_a_lbl.text = "Luchador A"
	_name_a_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side_a.add_child(_name_a_lbl)

	_vs_lbl = Label.new()
	_vs_lbl.text = "VS"
	_vs_lbl.add_theme_font_size_override("font_size", 24)
	_vs_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	hbox.add_child(_vs_lbl)

	var side_b := VBoxContainer.new()
	side_b.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(side_b)
	_doll_b = PaperDollView.new()
	_doll_b.custom_minimum_size = Vector2(150, 150)
	side_b.add_child(_doll_b)
	_name_b_lbl = Label.new()
	_name_b_lbl.text = "Luchador B"
	_name_b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side_b.add_child(_name_b_lbl)

	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_flash_rect)

	# Controles de reproducción
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	vbox.add_child(controls)

	_play_btn = Button.new()
	_play_btn.text = "Reproducir"
	_play_btn.custom_minimum_size.y = 40
	_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_btn.pressed.connect(_on_toggle_play)
	controls.add_child(_play_btn)

	_next_btn = Button.new()
	_next_btn.text = "Siguiente Jugada"
	_next_btn.custom_minimum_size.y = 40
	_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_btn.pressed.connect(step_forward)
	controls.add_child(_next_btn)

	_quick_btn = Button.new()
	_quick_btn.text = "Resultado Rápido"
	_quick_btn.custom_minimum_size.y = 40
	_quick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_btn.pressed.connect(finish_instantly)
	controls.add_child(_quick_btn)

	# Feed narrativo
	var feed_panel := PanelContainer.new()
	feed_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	feed_panel.custom_minimum_size = Vector2(200, 180)
	vbox.add_child(feed_panel)

	_feed = RichTextLabel.new()
	_feed.bbcode_enabled = true
	_feed.scroll_following = true
	_feed.set_anchors_preset(Control.PRESET_FULL_RECT)
	feed_panel.add_child(_feed)

	_timer = Timer.new()
	_timer.wait_time = 1.05
	_timer.timeout.connect(step_forward)
	add_child(_timer)


func load_match(match_result: Dictionary, db: Node) -> void:
	_timer.stop()
	_is_playing = false
	_play_btn.text = "Reproducir"
	_match_data = match_result
	_steps = match_result.get("play_by_play", [])
	_step_idx = 0
	_feed.clear()

	var w_a: Dictionary = db.get_by_id("wrestlers", int(match_result.get("wrestler_a_id", 0))) if db != null else {}
	var w_b: Dictionary = db.get_by_id("wrestlers", int(match_result.get("wrestler_b_id", 0))) if db != null else {}

	_name_a_lbl.text = str(match_result.get("wrestler_a_name", "Luchador A"))
	_name_b_lbl.text = str(match_result.get("wrestler_b_name", "Luchador B"))

	_doll_a.set_appearance(_parse_app(w_a))
	_doll_b.set_appearance(_parse_app(w_b))
	_doll_a.set_state("normal")
	_doll_b.set_state("normal")
	_doll_a.position = Vector2.ZERO
	_doll_b.position = Vector2.ZERO

	var title_txt := " — Por: %s" % str(match_result.get("title_name", "")) if not str(match_result.get("title_name", "")).is_empty() else ""
	_feed.append_text("[color=#38bdf8][b]%s vs %s%s[/b][/color]\n" % [_name_a_lbl.text, _name_b_lbl.text, title_txt])
	if not _steps.is_empty():
		step_forward()


func step_forward() -> void:
	if _step_idx >= _steps.size():
		_timer.stop()
		_is_playing = false
		_play_btn.text = "Reproducir"
		return

	var ev: Dictionary = _steps[_step_idx]
	_step_idx += 1
	var effect: String = str(ev.get("effect", "hit"))
	var attacker: String = str(ev.get("attacker", "A"))
	var hurt_side: String = str(ev.get("hurt_side", "NONE"))
	var text: String = str(ev.get("text", ""))

	var prefix_color := "#f8fafc"
	if effect == "interference":
		prefix_color = "#f59e0b"
	elif effect == "fail_lift":
		prefix_color = "#fb7185"
	elif effect == "finisher" or effect == "pin":
		prefix_color = "#22c55e"

	_feed.append_text("[color=%s]• %s[/color]\n" % [prefix_color, text])
	_animate_event(attacker, effect, hurt_side)

	if _step_idx >= _steps.size():
		_timer.stop()
		_is_playing = false
		_play_btn.text = "Reproducir"
		_feed.append_text("\n[color=#38bdf8][b]Ganador: %s | Calidad del combate: %d/100[/b][/color]\n" % [
			str(_match_data.get("winner_name", "")),
			int(_match_data.get("rating", 50)),
		])


func finish_instantly() -> void:
	_timer.stop()
	_is_playing = false
	_play_btn.text = "Reproducir"
	while _step_idx < _steps.size():
		step_forward()


func _on_toggle_play() -> void:
	if _steps.is_empty():
		return
	if _step_idx >= _steps.size():
		_step_idx = 0
		_feed.clear()
		_doll_a.set_state("normal")
		_doll_b.set_state("normal")
	_is_playing = not _is_playing
	if _is_playing:
		_play_btn.text = "Pausar"
		_timer.start()
	else:
		_play_btn.text = "Reproducir"
		_timer.stop()


func _animate_event(attacker: String, effect: String, hurt_side: String) -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	_doll_a.set_state("hurt" if hurt_side == "A" else "normal")
	_doll_b.set_state("hurt" if hurt_side == "B" else "normal")

	_active_tween = create_tween()
	_active_tween.set_parallel(true)

	if attacker == "BOTH" or effect == "clash":
		_active_tween.tween_property(_doll_a, "position:x", 22.0, 0.14)
		_active_tween.tween_property(_doll_b, "position:x", -22.0, 0.14)
		_active_tween.chain().tween_property(_doll_a, "position:x", 0.0, 0.16)
		_active_tween.parallel().tween_property(_doll_b, "position:x", 0.0, 0.16)
	elif attacker == "A":
		_active_tween.tween_property(_doll_a, "position:x", 36.0, 0.14)
		_active_tween.tween_property(_doll_b, "position:x", 16.0, 0.14)
		_active_tween.chain().tween_property(_doll_a, "position:x", 0.0, 0.18)
		_active_tween.parallel().tween_property(_doll_b, "position:x", 0.0, 0.18)
	elif attacker == "B":
		_active_tween.tween_property(_doll_b, "position:x", -36.0, 0.14)
		_active_tween.tween_property(_doll_a, "position:x", -16.0, 0.14)
		_active_tween.chain().tween_property(_doll_b, "position:x", 0.0, 0.18)
		_active_tween.parallel().tween_property(_doll_a, "position:x", 0.0, 0.18)

	if effect in ["heavy", "finisher", "interference", "fail_lift"]:
		_flash_rect.color = Color(1.0, 0.92, 0.65, 0.35) if effect != "interference" else Color(0.95, 0.35, 0.15, 0.35)
		_active_tween.tween_property(_flash_rect, "color:a", 0.0, 0.32)


func _parse_app(w: Dictionary) -> Dictionary:
	if w.is_empty():
		return GameCatalog.default_appearance()
	var parsed = JSON.parse_string(str(w.get("appearance_json", "{}")))
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return GameCatalog.default_appearance()
