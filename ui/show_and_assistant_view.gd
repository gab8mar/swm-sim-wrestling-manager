class_name ShowAndAssistantView
extends Control
## Pantalla de Show Semanal, Simulación Opción B, Promesas e Historial + Asistente Proactivo.

signal week_advanced()

var _company_id: int = -1
var _brand_opt: OptionButton
var _msg_lbl: Label
var _sub_tabs: TabContainer

# Sub-tab 1: Asistente Semanal
var _assistant_text: RichTextLabel

# Sub-tab 2: Cartelera y Promesas
var _card_list: ItemList
var _promises_list: ItemList
var _prom_wrestler_opt: OptionButton
var _prom_type_opt: OptionButton
var _prom_weeks_spin: SpinBox

# Sub-tab 3: Combate en Vivo (Opción B)
var _match_select_opt: OptionButton
var _arena_view: MatchArenaView

# Sub-tab 4: Historial
var _history_list: ItemList

var _cached_brands: Array = []
var _cached_wrestlers: Array = []
var _pending_card: Array = []
var _last_match_results: Array = []
var _last_report: Dictionary = {}


func _ready() -> void:
	_build_ui()


func refresh_view(company_id: int = -1) -> void:
	var db := _get_db()
	if db == null or not db.is_open():
		return
	if company_id > 0:
		_company_id = company_id
	else:
		var pc: Dictionary = BrandManager.get_player_company(db)
		_company_id = int(pc.get("id", -1))

	if _company_id <= 0:
		return

	_cached_brands = BrandManager.get_company_brands(db, _company_id)
	_cached_wrestlers = BrandManager.get_company_wrestlers(db, _company_id)

	_brand_opt.clear()
	for i in range(_cached_brands.size()):
		var b: Dictionary = _cached_brands[i]
		_brand_opt.add_item("%s (%s)" % [str(b["name"]), str(b["show_day"])])
		_brand_opt.set_item_metadata(i, int(b["id"]))

	_refresh_card_preview(db)
	_refresh_promises(db)
	_refresh_history(db)
	if _last_report.is_empty():
		var cur_week: int = int(db.get_db_meta("current_week", "1"))
		_render_assistant(WeeklyAssistant.build_report(db, _company_id, cur_week))


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	# Barra de control del show semanal
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)

	_brand_opt = OptionButton.new()
	_brand_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_brand_opt.custom_minimum_size.y = 42
	_brand_opt.item_selected.connect(func(_i: int): _refresh_card_preview(_get_db()))
	top.add_child(_brand_opt)

	var regen_card_btn := Button.new()
	regen_card_btn.text = "Sugerir Cartelera"
	regen_card_btn.custom_minimum_size.y = 42
	regen_card_btn.pressed.connect(func(): _refresh_card_preview(_get_db()))
	top.add_child(regen_card_btn)

	var sim_btn := Button.new()
	sim_btn.text = "Simular Show y Avanzar Semana"
	sim_btn.custom_minimum_size = Vector2(240, 42)
	sim_btn.pressed.connect(_on_simulate_week_pressed)
	top.add_child(sim_btn)

	_msg_lbl = Label.new()
	_msg_lbl.visible = false
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_msg_lbl)

	_sub_tabs = TabContainer.new()
	_sub_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_sub_tabs)

	# 1. Asistente Semanal
	var asst_panel := PanelContainer.new()
	asst_panel.name = "Asistente Semanal"
	_sub_tabs.add_child(asst_panel)
	_assistant_text = RichTextLabel.new()
	_assistant_text.bbcode_enabled = true
	_assistant_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	asst_panel.add_child(_assistant_text)

	# 2. Cartelera y Promesas
	var card_scroll := ScrollContainer.new()
	card_scroll.name = "Cartelera y Promesas"
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_sub_tabs.add_child(card_scroll)
	var card_margin := MarginContainer.new()
	card_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_margin.add_theme_constant_override("margin_left", 8)
	card_margin.add_theme_constant_override("margin_right", 8)
	card_margin.add_theme_constant_override("margin_top", 8)
	card_scroll.add_child(card_margin)
	var card_vbox := VBoxContainer.new()
	card_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_vbox.add_theme_constant_override("separation", 10)
	card_margin.add_child(card_vbox)

	var c_lbl := Label.new()
	c_lbl.text = "Cartelera Programada (próximo show)"
	c_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	card_vbox.add_child(c_lbl)

	_card_list = ItemList.new()
	_card_list.custom_minimum_size = Vector2(200, 140)
	card_vbox.add_child(_card_list)

	var p_lbl := Label.new()
	p_lbl.text = "Promesas del Vestuario (estilo Football Manager)"
	p_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	card_vbox.add_child(p_lbl)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 8)
	card_vbox.add_child(p_row)
	_prom_wrestler_opt = OptionButton.new()
	_prom_wrestler_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prom_wrestler_opt.custom_minimum_size.y = 40
	p_row.add_child(_prom_wrestler_opt)
	_prom_type_opt = OptionButton.new()
	_prom_type_opt.custom_minimum_size.y = 40
	_prom_type_opt.add_item("Oportunidad Titular (TITLE_PUSH)")
	_prom_type_opt.set_item_metadata(0, "TITLE_PUSH")
	_prom_type_opt.add_item("Estelar (MAIN_EVENT)")
	_prom_type_opt.set_item_metadata(1, "MAIN_EVENT")
	_prom_type_opt.add_item("Aumento de Sueldo (PAY_RAISE)")
	_prom_type_opt.set_item_metadata(2, "PAY_RAISE")
	p_row.add_child(_prom_type_opt)
	_prom_weeks_spin = SpinBox.new()
	_prom_weeks_spin.min_value = 3
	_prom_weeks_spin.max_value = 16
	_prom_weeks_spin.value = 6
	_prom_weeks_spin.prefix = "Plazo: "
	_prom_weeks_spin.suffix = " sem"
	_prom_weeks_spin.custom_minimum_size.y = 40
	p_row.add_child(_prom_weeks_spin)

	var add_prom_btn := Button.new()
	add_prom_btn.text = "Hacer Promesa"
	add_prom_btn.custom_minimum_size.y = 40
	add_prom_btn.pressed.connect(_on_create_promise_pressed)
	card_vbox.add_child(add_prom_btn)

	_promises_list = ItemList.new()
	_promises_list.custom_minimum_size = Vector2(200, 120)
	card_vbox.add_child(_promises_list)

	# 3. Combate en Vivo (Opción B)
	var live_vbox := VBoxContainer.new()
	live_vbox.name = "Combate en Vivo (Opción B)"
	live_vbox.add_theme_constant_override("separation", 8)
	_sub_tabs.add_child(live_vbox)

	_match_select_opt = OptionButton.new()
	_match_select_opt.custom_minimum_size.y = 40
	_match_select_opt.item_selected.connect(_on_match_selected)
	live_vbox.add_child(_match_select_opt)

	_arena_view = MatchArenaView.new()
	_arena_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	live_vbox.add_child(_arena_view)

	# 4. Historial de Shows
	var hist_panel := PanelContainer.new()
	hist_panel.name = "Historial de Shows"
	_sub_tabs.add_child(hist_panel)
	_history_list = ItemList.new()
	_history_list.set_anchors_preset(Control.PRESET_FULL_RECT)
	hist_panel.add_child(_history_list)


func _refresh_card_preview(db: Node) -> void:
	_card_list.clear()
	if db == null or _brand_opt.item_count == 0:
		return
	var brand_id := int(_brand_opt.get_item_metadata(_brand_opt.selected))
	var comp: Dictionary = db.get_by_id("companies", _company_id)
	_pending_card = AIAndWorld.generate_auto_card(db, brand_id, int(comp.get("budget", 10000)))
	for i in range(_pending_card.size()):
		var m: Dictionary = _pending_card[i]
		var wa: Dictionary = db.get_by_id("wrestlers", int(m["wrestler_a_id"]))
		var wb: Dictionary = db.get_by_id("wrestlers", int(m["wrestler_b_id"]))
		var tag := "[MAIN EVENT] " if bool(m.get("is_main_event", false)) else ""
		var title_tag := " (Por Título)" if int(m.get("title_id", -1)) > 0 else ""
		_card_list.add_item("%s%s vs %s%s" % [tag, str(wa.get("gimmick_name", "?")), str(wb.get("gimmick_name", "?")), title_tag])


func _refresh_promises(db: Node) -> void:
	_prom_wrestler_opt.clear()
	for i in range(_cached_wrestlers.size()):
		var w: Dictionary = _cached_wrestlers[i]
		_prom_wrestler_opt.add_item(str(w["gimmick_name"]))
		_prom_wrestler_opt.set_item_metadata(i, int(w["id"]))

	_promises_list.clear()
	for p in DramaManager.get_company_promises(db, _company_id):
		_promises_list.add_item("[%s] %s — %s (%d sem restantes)" % [
			str(p["status"]), str(p["gimmick_name"]), str(p["type"]), int(p["deadline_weeks"])
		])


func _refresh_history(db: Node) -> void:
	_history_list.clear()
	var rows: Array = db.query(
		"SELECT sh.*, b.name AS brand_name FROM shows_history sh "
		+ "INNER JOIN brands b ON b.id = sh.brand_id "
		+ "WHERE b.company_id = ? ORDER BY sh.date_week DESC, sh.id DESC LIMIT 30;",
		[_company_id]
	)
	for r in rows:
		_history_list.add_item("Semana %d (%s): %d boletos | Ingreso $%d | Nómina $%d | Rating %d/100" % [
			int(r["date_week"]), str(r["brand_name"]), int(r["tickets_sold"]),
			int(r["ticket_revenue"]), int(r["payroll_cost"]), int(r["rating"])
		])


func _on_create_promise_pressed() -> void:
	if _prom_wrestler_opt.item_count == 0:
		return
	var w_id := int(_prom_wrestler_opt.get_item_metadata(_prom_wrestler_opt.selected))
	var p_type := str(_prom_type_opt.get_item_metadata(_prom_type_opt.selected))
	var p_id := DramaManager.create_promise(_get_db(), w_id, p_type, int(_prom_weeks_spin.value))
	if p_id > 0:
		_set_msg("Promesa registrada correctamente.", false)
		_refresh_promises(_get_db())


func _on_simulate_week_pressed() -> void:
	var db := _get_db()
	if db == null or _brand_opt.item_count == 0:
		return
	var brand_id := int(_brand_opt.get_item_metadata(_brand_opt.selected))
	var res: Dictionary = AIAndWorld.advance_full_week(db, _company_id, brand_id, _pending_card)
	if not res.get("ok", false):
		_set_msg(str(res.get("reason", "Error al simular semana")), true)
		return

	_last_match_results = res.get("match_results", [])
	_last_report = res.get("assistant_report", {})
	_render_assistant(_last_report)

	_match_select_opt.clear()
	for i in range(_last_match_results.size()):
		var mr: Dictionary = _last_match_results[i]
		var tag := "[ME] " if bool(mr.get("is_main_event", false)) else ""
		_match_select_opt.add_item("%s%s vs %s (%d/100)" % [
			tag, str(mr["wrestler_a_name"]), str(mr["wrestler_b_name"]), int(mr["rating"])
		])
	if not _last_match_results.is_empty():
		var last_idx: int = _last_match_results.size() - 1
		_match_select_opt.select(last_idx)
		_arena_view.load_match(_last_match_results[last_idx], db)

	var summary: Dictionary = res.get("show_summary", {})
	_set_msg("Semana %d simulada: %d boletos ($%d), rating %d/100." % [
		int(res["week"]), int(summary.get("tickets_sold", 0)),
		int(summary.get("ticket_revenue", 0)), int(summary.get("rating", 0))
	], false)
	week_advanced.emit()


func _on_match_selected(idx: int) -> void:
	if idx < 0 or idx >= _last_match_results.size():
		return
	_arena_view.load_match(_last_match_results[idx], _get_db())


func _render_assistant(report: Dictionary) -> void:
	_assistant_text.clear()
	var week: int = int(report.get("week", 1))
	_assistant_text.append_text("[color=#38bdf8][b]Reporte del Asistente Semanal — Semana %d[/b][/color]\n\n" % week)

	_assistant_text.append_text("[b]Resumen y Eventos:[/b]\n")
	var sum_lines: Array = report.get("summary_lines", [])
	if sum_lines.is_empty():
		_assistant_text.append_text("• Aún no se ha simulado el show de esta semana.\n")
	else:
		for l in sum_lines:
			_assistant_text.append_text(str(l) + "\n")

	_assistant_text.append_text("\n[color=#f59e0b][b]Recomendaciones y Alertas Proactivas:[/b][/color]\n")
	var alerts: Array = report.get("alerts", [])
	if alerts.is_empty():
		_assistant_text.append_text("• Todo en orden por ahora.\n")
	else:
		for a in alerts:
			_assistant_text.append_text("• " + str(a) + "\n")

	_assistant_text.append_text("\n[color=#22c55e][b]Pendientes:[/b][/color]\n")
	for p in report.get("pending_items", []):
		_assistant_text.append_text("• " + str(p) + "\n")


func _set_msg(msg: String, is_err: bool) -> void:
	_msg_lbl.text = msg
	_msg_lbl.visible = not msg.is_empty()
	_msg_lbl.add_theme_color_override("font_color", UITheme.COL_DANGER if is_err else UITheme.COL_SUCCESS)


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")
