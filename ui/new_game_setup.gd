extends Control
## Escena 2: Selector de Empresa para Nueva Partida (NewGameSetup.tscn).

var _split: BoxContainer
var _companies_list: ItemList
var _comp_name_lbl: Label
var _stars_lbl: Label
var _diff_lbl: Label
var _finances_lbl: Label
var _roster_count_lbl: Label
var _roster_toggle_btn: Button
var _roster_list: ItemList
var _start_btn: Button

var _wrestler_modal: Window
var _modal_doll: PaperDollView
var _modal_title: Label
var _modal_info: RichTextLabel

var _cached_companies: Array = []
var _cached_roster: Array = []
var _selected_company_id: int = -1


func _ready() -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	theme = UITheme.build_theme(int(sm.font_size) if sm != null else 16)

	var db := _get_db()
	if db != null:
		SaveManager.ensure_master_ready(db)

	_build_ui()
	resized.connect(_update_layout)
	_update_layout()
	_load_companies()


func _update_layout() -> void:
	if _split != null:
		_split.vertical = size.x < 860.0


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	# Barra superior
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	root.add_child(top)

	var back_btn := Button.new()
	back_btn.text = "← Volver al Menú"
	UITheme.apply_surface_button(back_btn)
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://ui/MainMenu.tscn"))
	top.add_child(back_btn)

	var title := Label.new()
	title.text = "NUEVA PARTIDA — ELIGE TU EMPRESA"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	top.add_child(title)

	# Contenido central
	_split = BoxContainer.new()
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_theme_constant_override("separation", 14)
	root.add_child(_split)

	# Columna izquierda: Empresas
	var left_p := PanelContainer.new()
	left_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_child(left_p)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 8)
	left_p.add_child(left_v)

	var l_hdr := Label.new()
	l_hdr.text = "Empresas Disponibles (Local → Mundial)"
	l_hdr.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	left_v.add_child(l_hdr)

	_companies_list = ItemList.new()
	_companies_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_companies_list.custom_minimum_size = Vector2(260, 220)
	_companies_list.item_selected.connect(_on_company_selected)
	left_v.add_child(_companies_list)

	# Columna derecha: Detalle + Roster desplegable
	var right_p := PanelContainer.new()
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_p.size_flags_stretch_ratio = 1.35
	_split.add_child(right_p)

	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 10)
	right_p.add_child(right_v)

	_comp_name_lbl = Label.new()
	_comp_name_lbl.text = "Selecciona una empresa"
	_comp_name_lbl.add_theme_font_size_override("font_size", 22)
	_comp_name_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	right_v.add_child(_comp_name_lbl)

	_stars_lbl = Label.new()
	_stars_lbl.add_theme_font_size_override("font_size", 17)
	right_v.add_child(_stars_lbl)

	_diff_lbl = Label.new()
	_diff_lbl.add_theme_font_size_override("font_size", 17)
	right_v.add_child(_diff_lbl)

	_finances_lbl = Label.new()
	_finances_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_v.add_child(_finances_lbl)

	_roster_count_lbl = Label.new()
	_roster_count_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	right_v.add_child(_roster_count_lbl)

	_roster_toggle_btn = Button.new()
	_roster_toggle_btn.text = "▼ Roster Actual (Pulsa en un luchador para ver su ficha)"
	UITheme.apply_surface_button(_roster_toggle_btn)
	_roster_toggle_btn.pressed.connect(func():
		_roster_list.visible = not _roster_list.visible
		_roster_toggle_btn.text = ("▼ " if _roster_list.visible else "► ") + "Roster Actual (Pulsa en un luchador para ver su ficha)"
	)
	right_v.add_child(_roster_toggle_btn)

	_roster_list = ItemList.new()
	_roster_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_roster_list.custom_minimum_size = Vector2(240, 180)
	_roster_list.item_activated.connect(_on_roster_wrestler_clicked)
	_roster_list.item_selected.connect(_on_roster_wrestler_clicked)
	right_v.add_child(_roster_list)

	# Barra inferior con botón EMPEZAR abajo a la derecha
	var bottom := HBoxContainer.new()
	root.add_child(bottom)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(spacer)

	_start_btn = Button.new()
	_start_btn.text = "EMPEZAR"
	_start_btn.custom_minimum_size = Vector2(220, 52)
	UITheme.apply_accent_button(_start_btn)
	_start_btn.pressed.connect(_on_start_pressed)
	bottom.add_child(_start_btn)

	_build_wrestler_modal()


func _load_companies() -> void:
	_companies_list.clear()
	var db := _get_db()
	if db == null or not db.is_open():
		return
	_cached_companies = db.query(
		"SELECT * FROM companies ORDER BY CASE tier "
		+ "WHEN 'LOCAL' THEN 1 WHEN 'PROVINCIAL' THEN 2 WHEN 'NATIONAL' THEN 3 "
		+ "WHEN 'INTERNATIONAL' THEN 4 ELSE 5 END ASC, id ASC;"
	)
	for c in _cached_companies:
		var tier_info := GameCatalog.get_tier_defaults(str(c["tier"]))
		var stars := GameCatalog.format_stars(int(tier_info.get("stars", 1)))
		_companies_list.add_item("%s — %s (%s)\n  %s | $%d" % [
			stars, str(c["name"]), str(c["country"]), GameCatalog.get_tier_label(str(c["tier"])), int(c["budget"])
		])

	if not _cached_companies.is_empty():
		_companies_list.select(0)
		_on_company_selected(0)


func _on_company_selected(idx: int) -> void:
	if idx < 0 or idx >= _cached_companies.size():
		return
	var db := _get_db()
	var comp: Dictionary = _cached_companies[idx]
	_selected_company_id = int(comp["id"])
	var tier_info := GameCatalog.get_tier_defaults(str(comp["tier"]))
	var stars_num := int(tier_info.get("stars", 1))
	var diff_num := int(tier_info.get("difficulty", 1))

	_comp_name_lbl.text = "%s (%s)" % [str(comp["name"]), str(comp["country"])]
	_stars_lbl.text = "Calidad de la Empresa: %s (%s)" % [GameCatalog.format_stars(stars_num), GameCatalog.get_tier_label(str(comp["tier"]))]
	_diff_lbl.text = "Dificultad de Gestión: %s (%s)" % [GameCatalog.format_stars(diff_num), _difficulty_desc(diff_num)]

	_cached_roster = BrandManager.get_company_wrestlers(db, _selected_company_id)
	var staff_rows: Array = db.query("SELECT COALESCE(SUM(salary), 0) AS s FROM staff WHERE company_id = ?;", [_selected_company_id])
	var staff_cost := int(staff_rows[0]["s"]) if not staff_rows.is_empty() else 0
	var roster_cost := 0
	for w in _cached_roster:
		roster_cost += int(w.get("salary", 0))
	var gym_weekly := int(round(float(comp.get("gym_monthly_cost", 0)) / 4.0))
	var est_expenses := staff_cost + gym_weekly + int(round(float(roster_cost) * 0.65))

	var venue := EconomyManager.get_tier_venue(str(comp["tier"]))
	var avg_pop := 0.0
	for w in _cached_roster:
		avg_pop += float(w.get("popularity", 30))
	if not _cached_roster.is_empty():
		avg_pop /= float(_cached_roster.size())
	var est_fill := clampf((avg_pop * 0.72 + float(comp["prestige"]) * 0.28) / 95.0, 0.2, 0.95)
	var est_income := int(round(float(venue["capacity"]) * est_fill * float(venue["ticket_price"])))

	_finances_lbl.text = (
		"Finanzas:\n"
		+ "• Presupuesto actual: $%d\n"
		+ "• Gastos estimados semanales: ~$%d (Elenco + Staff + Gimnasio)\n"
		+ "• Ingresos estimados por show: ~$%d (%s, aforo %d)"
	) % [int(comp["budget"]), est_expenses, est_income, str(venue["label"]), int(venue["capacity"])]

	_roster_count_lbl.text = "Cantidad de Superestrellas: %d" % _cached_roster.size()
	_roster_list.clear()
	_roster_list.visible = true
	_roster_toggle_btn.text = "▼ Roster Actual (Pulsa en un luchador para ver su ficha)"
	for w in _cached_roster:
		_roster_list.add_item("%s — %s | Pop %d | %s | $%d" % [
			str(w["gimmick_name"]),
			GameCatalog.get_status_label(str(w["status"])),
			int(w["popularity"]),
			str(w["fighting_style"]),
			int(w["salary"]),
		])


func _on_roster_wrestler_clicked(idx: int) -> void:
	if idx < 0 or idx >= _cached_roster.size():
		return
	var db := _get_db()
	var w: Dictionary = _cached_roster[idx]
	var parsed = JSON.parse_string(str(w.get("appearance_json", "{}")))
	_modal_doll.set_appearance(parsed if typeof(parsed) == TYPE_DICTIONARY else GameCatalog.default_appearance())
	_modal_title.text = "%s (%s)" % [str(w["gimmick_name"]), str(w["real_name"])]

	var reigns: Array = TeamManager.get_wrestler_reigns(db, int(w["id"]))
	var hist_lines: PackedStringArray = []
	for r in reigns:
		var end_txt := "Actual" if r.get("end_week") == null else "Sem %d" % int(r["end_week"])
		hist_lines.append("• %s (Sem %d - %s, %d defensas)" % [str(r["title_name"]), int(r["start_week"]), end_txt, int(r["defenses"])])
	var hist_str := "\n".join(hist_lines) if not hist_lines.is_empty() else "Sin campeonatos registrados aún."

	_modal_info.clear()
	_modal_info.append_text((
		"[color=#FFE600][b]Información General[/b][/color]\n"
		+ "Edad: %d años | Rol: %s | Estilo: %s\n"
		+ "Récord: %d Victorias - %d Derrotas\n"
		+ "Personal: %s | Remate: %s\n\n"
		+ "[color=#FFE600][b]Atributos[/b][/color]\n"
		+ "Fuerza: %d | Velocidad: %d | Técnica: %d\n"
		+ "Agilidad: %d | Salto: %d | Carisma: %d\n"
		+ "Popularidad: %d | Felicidad: %d | Lealtad: %d\n\n"
		+ "[color=#FFE600][b]Historial de Campeonatos (%d reinados)[/b][/color]\n%s"
	) % [
		int(w["age"]),
		GameCatalog.get_role_label(str(w["role"])),
		str(w["fighting_style"]),
		int(w.get("wins", 0)),
		int(w.get("losses", 0)),
		str(w["signature_move"]),
		str(w["finisher_move"]),
		int(w["strength"]),
		int(w["speed"]),
		int(w["in_ring"]),
		int(w.get("agility", 50)),
		int(w.get("jumping", 50)),
		int(w["charisma"]),
		int(w["popularity"]),
		int(w["happiness"]),
		int(w.get("loyalty", 50)),
		reigns.size(),
		hist_str,
	])
	_wrestler_modal.popup_centered()


func _on_start_pressed() -> void:
	if _selected_company_id <= 0:
		return
	var db := _get_db()
	var comp: Dictionary = db.get_by_id("companies", _selected_company_id)
	var save_path := SaveManager.create_new_save(db, _selected_company_id, str(comp.get("name", "swm")))
	if not save_path.is_empty():
		get_tree().change_scene_to_file("res://ui/GameDashboard.tscn")


func _build_wrestler_modal() -> void:
	_wrestler_modal = Window.new()
	_wrestler_modal.title = "Ficha del Luchador"
	_wrestler_modal.size = Vector2i(520, 520)
	_wrestler_modal.visible = false
	_wrestler_modal.close_requested.connect(func(): _wrestler_modal.hide())
	add_child(_wrestler_modal)

	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wrestler_modal.add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	_wrestler_modal.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	_modal_doll = PaperDollView.new()
	_modal_doll.custom_minimum_size = Vector2(150, 150)
	_modal_doll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_modal_doll)

	_modal_title = Label.new()
	_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_title.add_theme_font_size_override("font_size", 18)
	_modal_title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	v.add_child(_modal_title)

	_modal_info = RichTextLabel.new()
	_modal_info.bbcode_enabled = true
	_modal_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_modal_info)


func _difficulty_desc(diff: int) -> String:
	match diff:
		1: return "Fácil (gestión local simple)"
		2: return "Moderada (expansión regional)"
		3: return "Desafiante (mercado nacional)"
		4: return "Difícil (presión y contratos altos)"
		_: return "Muy Difícil (presión mediática y financiera)"


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")
