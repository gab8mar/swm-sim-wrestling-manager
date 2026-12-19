extends Control
## Escena 3: Interfaz en Partida (GameDashboard.tscn) — Navegación AMOLED + Amarillo Nirvana.

const SWM_LOGO := preload("res://assets/logo/swm_logo.png")

var _company_id: int = -1
var _selected_brand_id: int = -1
var _cached_brands: Array = []
var _cached_roster: Array = []
var _cached_titles: Array = []
var _cached_teams: Array = []
var _cached_market: Array = []
var _cached_prospects: Array = []

# Barra superior fija
var _top_company_lbl: Label
var _top_week_lbl: Label
var _top_budget_lbl: Label
var _notif_btn: Button
var _banner_lbl: Label
var _nav_tabs: TabContainer

# 1) COMBATES
var _card_brand_opt: OptionButton
var _matches_box: VBoxContainer
var _pending_card: Array = []
var _last_match_results: Array = []
var _last_report: Dictionary = {}

# 2) ROSTER
var _roster_list: ItemList
var _roster_doll: PaperDollView
var _roster_name_lbl: Label
var _roster_stats_lbl: RichTextLabel
var _roster_target_opt: OptionButton
var _selected_wrestler_id: int = -1

# 3) EQUIPOS
var _teams_list: ItemList
var _team_name_in: LineEdit
var _team_role_opt: OptionButton
var _team_cohesion_spin: SpinBox
var _team_members_box: VBoxContainer
var _team_member_checks: Dictionary = {}
var _editing_team_id: int = -1

# 4) CALENDARIO
var _cal_grid: GridContainer
var _cal_month_lbl: Label
var _show_wizard_modal: Window
var _wiz_editing_brand_id: int = -1
var _wiz_day: String = "Viernes"
var _wiz_name_in: LineEdit
var _wiz_color_opt: OptionButton
var _wiz_logo_opt: OptionButton
var _wiz_cat_opt: OptionButton
var _wiz_title_mode_opt: OptionButton
var _wiz_shared_title_opt: OptionButton
var _wiz_match_count_spin: SpinBox
var _wiz_roster_box: VBoxContainer
var _wiz_roster_checks: Dictionary = {} # wrestler_id -> {include: CheckBox, mode: OptionButton}

# 5) FICHAJES Y TRYOUTS
var _mkt_filter_opt: OptionButton
var _mkt_brand_opt: OptionButton
var _mkt_list: ItemList
var _mkt_info_lbl: Label
var _mkt_bonus_spin: SpinBox
var _mkt_salary_spin: SpinBox
var _try_brand_opt: OptionButton
var _try_count_spin: SpinBox
var _try_months_spin: SpinBox
var _try_cost_lbl: Label
var _try_active_list: ItemList
var _try_prospects_list: ItemList
var _try_hire_brand_opt: OptionButton

# Modales auxiliares
var _requests_modal: Window
var _requests_text: RichTextLabel
var _office_modal: Window
var _office_fin_lbl: Label
var _office_buy_gym_btn: Button
var _office_laws_list: ItemList
var _office_staff_list: ItemList
var _office_cand_list: ItemList
var _office_title_hist_list: ItemList
var _office_show_hist_list: ItemList
var _cached_laws: Array = []
var _cached_staff: Array = []
var _cached_cands: Array = []

var _arena_modal: Window
var _arena_match_opt: OptionButton
var _arena_view: MatchArenaView


func _ready() -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	theme = UITheme.build_theme(int(sm.font_size) if sm != null else 16)

	var db := _get_db()
	if db == null:
		return
	if not db.is_open():
		SaveManager.ensure_master_ready(db)

	var player_comp: Dictionary = BrandManager.get_player_company(db)
	_company_id = int(player_comp.get("id", -1))

	_build_ui()
	_refresh_all(true)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	# --- BARRA SUPERIOR FIJA (Estilo SvR 2011) ---
	var top_panel := PanelContainer.new()
	var top_sb := UITheme.make_panel_box(UITheme.COL_PANEL, UITheme.COL_BORDER, 6, 12)
	top_sb.border_width_bottom = 3
	top_sb.border_color = UITheme.COL_ACCENT
	top_panel.add_theme_stylebox_override("panel", top_sb)
	root.add_child(top_panel)

	var top_flow := HFlowContainer.new()
	top_flow.add_theme_constant_override("h_separation", 10)
	top_flow.add_theme_constant_override("v_separation", 8)
	top_panel.add_child(top_flow)

	var mini_logo := TextureRect.new()
	mini_logo.texture = SWM_LOGO
	mini_logo.custom_minimum_size = Vector2(40, 40)
	mini_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mini_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_flow.add_child(mini_logo)

	_top_company_lbl = Label.new()
	_top_company_lbl.add_theme_font_size_override("font_size", 21)
	_top_company_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	top_flow.add_child(_top_company_lbl)

	_top_week_lbl = Label.new()
	_top_week_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
	top_flow.add_child(_top_week_lbl)

	_top_budget_lbl = Label.new()
	_top_budget_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_budget_lbl.add_theme_color_override("font_color", UITheme.COL_SUCCESS)
	top_flow.add_child(_top_budget_lbl)

	_notif_btn = Button.new()
	_notif_btn.text = "Solicitudes / Asistente (0)"
	UITheme.apply_surface_button(_notif_btn)
	_notif_btn.pressed.connect(func():
		_refresh_requests_modal()
		_requests_modal.popup_centered()
	)
	top_flow.add_child(_notif_btn)

	var office_btn := Button.new()
	office_btn.text = "Oficina / Finanzas"
	UITheme.apply_surface_button(office_btn)
	office_btn.pressed.connect(func():
		_refresh_office_modal()
		_office_modal.popup_centered()
	)
	top_flow.add_child(office_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Menú"
	UITheme.apply_surface_button(menu_btn)
	menu_btn.pressed.connect(func():
		var db := _get_db()
		if db != null and not db.active_save_path.is_empty():
			SaveManager.update_save_meta(db, db.active_save_path)
		get_tree().change_scene_to_file("res://ui/MainMenu.tscn")
	)
	top_flow.add_child(menu_btn)

	var sim_btn := Button.new()
	sim_btn.text = "Avanzar Semana / Simular Show"
	sim_btn.custom_minimum_size = Vector2(230, 48)
	UITheme.apply_accent_button(sim_btn)
	sim_btn.pressed.connect(_on_simulate_show_pressed)
	top_flow.add_child(sim_btn)

	_banner_lbl = Label.new()
	_banner_lbl.visible = false
	_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_banner_lbl)

	# --- NAVEGACIÓN PRINCIPAL EN ORDEN EXACTO ---
	_nav_tabs = TabContainer.new()
	_nav_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_nav_tabs)

	_build_tab_combates()
	_build_tab_roster()
	_build_tab_equipos()
	_build_tab_calendario()
	_build_tab_fichajes()

	_nav_tabs.current_tab = 0 # 1) COMBATES por defecto

	_build_requests_modal()
	_build_office_modal()
	_build_arena_modal()
	_build_show_wizard_modal()


# ====================================================================
# 1) COMBATES
# ====================================================================
func _build_tab_combates() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "1. Combates"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_nav_tabs.add_child(scroll)

	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(m)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	m.add_child(vbox)

	var hdr := HFlowContainer.new()
	hdr.add_theme_constant_override("h_separation", 10)
	hdr.add_theme_constant_override("v_separation", 8)
	vbox.add_child(hdr)

	_card_brand_opt = OptionButton.new()
	_card_brand_opt.custom_minimum_size = Vector2(240, 48)
	_card_brand_opt.item_selected.connect(func(_i: int):
		_selected_brand_id = int(_card_brand_opt.get_item_metadata(_card_brand_opt.selected))
		_rebuild_suggested_card()
	)
	hdr.add_child(_card_brand_opt)

	var sug_btn := Button.new()
	sug_btn.text = "Sugerir Cartelera (Bookers)"
	UITheme.apply_surface_button(sug_btn)
	sug_btn.pressed.connect(_rebuild_suggested_card)
	hdr.add_child(sug_btn)

	var add_btn := Button.new()
	add_btn.text = "+ Añadir Combate (Máx. 7)"
	UITheme.apply_surface_button(add_btn)
	add_btn.pressed.connect(_on_add_match_card)
	hdr.add_child(add_btn)

	var live_btn := Button.new()
	live_btn.text = "Ver Último Show (Opción B)"
	UITheme.apply_surface_button(live_btn)
	live_btn.pressed.connect(func():
		if not _last_match_results.is_empty():
			_arena_modal.popup_centered()
		else:
			_set_banner("Simula un show primero para ver los retratos chocando en vivo.", false)
	)
	hdr.add_child(live_btn)

	_matches_box = VBoxContainer.new()
	_matches_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_matches_box.add_theme_constant_override("separation", 12)
	vbox.add_child(_matches_box)


func _rebuild_suggested_card() -> void:
	var db := _get_db()
	if db == null or _selected_brand_id <= 0:
		return
	var comp: Dictionary = db.get_by_id("companies", _company_id)
	_pending_card = AIAndWorld.generate_auto_card(db, _selected_brand_id, int(comp.get("budget", 10000)))
	_render_match_cards()


func _on_add_match_card() -> void:
	if _pending_card.size() >= 7:
		_set_banner("Máximo 7 combates permitidos por show.", true)
		return
	if _cached_roster.size() < 2:
		_set_banner("Se necesitan al menos 2 luchadores en la empresa.", true)
		return
	_pending_card.append({
		"wrestler_a_id": int(_cached_roster[0]["id"]),
		"wrestler_b_id": int(_cached_roster[1]["id"]),
		"rivalry_id": -1,
		"title_id": -1,
		"stipulation": "1v1",
		"ring_type": GameCatalog.RING_TYPES[0],
		"arena": GameCatalog.ARENAS[2],
		"modality": GameCatalog.MODALITIES[0],
		"booked_winner_id": -1,
		"is_main_event": false,
	})
	_render_match_cards()


func _render_match_cards() -> void:
	for ch in _matches_box.get_children():
		ch.queue_free()

	var brand_titles: Array = BrandManager.get_brand_titles(_get_db(), _selected_brand_id)

	for i in range(_pending_card.size()):
		var m: Dictionary = _pending_card[i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_matches_box.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)

		# Encabezado de combate
		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 8)
		cv.add_child(top_r)

		var lbl := Label.new()
		var me_txt := " ★ EVENTO ESTELAR" if bool(m.get("is_main_event", i == _pending_card.size() - 1)) else ""
		lbl.text = "Combate #%d%s" % [i + 1, me_txt]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
		top_r.add_child(lbl)

		var del_btn := Button.new()
		del_btn.text = "Quitar"
		del_btn.custom_minimum_size = Vector2(90, 48)
		var idx_capture := i
		del_btn.pressed.connect(func():
			if _pending_card.size() > 1:
				_pending_card.remove_at(idx_capture)
				_render_match_cards()
		)
		top_r.add_child(del_btn)

		# Participantes + Selector directo ✓ verde / ✗ rojo debajo de cada uno
		var vs_row := HBoxContainer.new()
		vs_row.add_theme_constant_override("separation", 12)
		cv.add_child(vs_row)

		var side_a := VBoxContainer.new()
		side_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side_a.add_theme_constant_override("separation", 6)
		vs_row.add_child(side_a)

		var opt_a := OptionButton.new()
		opt_a.custom_minimum_size.y = 48
		_fill_wrestler_option(opt_a, int(m["wrestler_a_id"]))
		opt_a.item_selected.connect(func(sel_i: int):
			_pending_card[idx_capture]["wrestler_a_id"] = int(opt_a.get_item_metadata(sel_i))
			_render_match_cards()
		)
		side_a.add_child(opt_a)

		var win_a_btn := Button.new()
		side_a.add_child(win_a_btn)

		var vs_lbl := Label.new()
		vs_lbl.text = "VS"
		vs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		vs_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
		vs_row.add_child(vs_lbl)

		var side_b := VBoxContainer.new()
		side_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side_b.add_theme_constant_override("separation", 6)
		vs_row.add_child(side_b)

		var opt_b := OptionButton.new()
		opt_b.custom_minimum_size.y = 48
		_fill_wrestler_option(opt_b, int(m["wrestler_b_id"]))
		opt_b.item_selected.connect(func(sel_i: int):
			_pending_card[idx_capture]["wrestler_b_id"] = int(opt_b.get_item_metadata(sel_i))
			_render_match_cards()
		)
		side_b.add_child(opt_b)

		var win_b_btn := Button.new()
		side_b.add_child(win_b_btn)

		var booked_w := int(m.get("booked_winner_id", -1))
		var id_a := int(m["wrestler_a_id"])
		var id_b := int(m["wrestler_b_id"])
		_style_outcome_box(win_a_btn, booked_w == id_a, booked_w != -1 and booked_w != id_a)
		_style_outcome_box(win_b_btn, booked_w == id_b, booked_w != -1 and booked_w != id_b)

		win_a_btn.pressed.connect(func():
			_pending_card[idx_capture]["booked_winner_id"] = id_a
			_render_match_cards()
		)
		win_b_btn.pressed.connect(func():
			_pending_card[idx_capture]["booked_winner_id"] = id_b
			_render_match_cards()
		)

		# Estipulación, Ring, Arena, Modalidad, Título
		var cfg_grid := GridContainer.new()
		cfg_grid.columns = 2
		cfg_grid.add_theme_constant_override("h_separation", 8)
		cfg_grid.add_theme_constant_override("v_separation", 6)
		cv.add_child(cfg_grid)

		var stip_opt := _make_cfg_opt(cfg_grid, "Estipulación", GameCatalog.STIPULATIONS, str(m.get("stipulation", "1v1")))
		stip_opt.item_selected.connect(func(si: int): _pending_card[idx_capture]["stipulation"] = stip_opt.get_item_text(si))

		var ring_opt := _make_cfg_opt(cfg_grid, "Tipo de Ring", GameCatalog.RING_TYPES, str(m.get("ring_type", GameCatalog.RING_TYPES[0])))
		ring_opt.item_selected.connect(func(si: int): _pending_card[idx_capture]["ring_type"] = ring_opt.get_item_text(si))

		var arena_opt := _make_cfg_opt(cfg_grid, "Arena", GameCatalog.ARENAS, str(m.get("arena", GameCatalog.ARENAS[2])))
		arena_opt.item_selected.connect(func(si: int): _pending_card[idx_capture]["arena"] = arena_opt.get_item_text(si))

		var mod_opt := _make_cfg_opt(cfg_grid, "Modalidad", GameCatalog.MODALITIES, str(m.get("modality", GameCatalog.MODALITIES[0])))
		mod_opt.item_selected.connect(func(si: int): _pending_card[idx_capture]["modality"] = mod_opt.get_item_text(si))

		var title_box := VBoxContainer.new()
		var t_lbl := Label.new()
		t_lbl.text = "Campeonato en juego"
		t_lbl.add_theme_font_size_override("font_size", 12)
		title_box.add_child(t_lbl)
		var t_opt := OptionButton.new()
		t_opt.custom_minimum_size.y = 48
		t_opt.add_item("Sin título (Combate estándar)")
		t_opt.set_item_metadata(0, -1)
		var cur_tid := int(m.get("title_id", -1))
		var sel_t := 0
		for ti in range(brand_titles.size()):
			var t_dict: Dictionary = brand_titles[ti]
			t_opt.add_item(str(t_dict["name"]))
			t_opt.set_item_metadata(ti + 1, int(t_dict["id"]))
			if int(t_dict["id"]) == cur_tid:
				sel_t = ti + 1
		t_opt.select(sel_t)
		t_opt.item_selected.connect(func(si: int): _pending_card[idx_capture]["title_id"] = int(t_opt.get_item_metadata(si)))
		title_box.add_child(t_opt)
		cv.add_child(title_box)


func _style_outcome_box(btn: Button, is_winner: bool, is_loser: bool) -> void:
	btn.custom_minimum_size.y = 48
	if is_winner:
		btn.text = "✓ GANADOR"
		btn.add_theme_stylebox_override("normal", UITheme.make_panel_box(Color("#0d3b1e"), UITheme.COL_SUCCESS, 6, 8))
		btn.add_theme_color_override("font_color", UITheme.COL_SUCCESS)
	elif is_loser:
		btn.text = "✗ PERDEDOR"
		btn.add_theme_stylebox_override("normal", UITheme.make_panel_box(Color("#3b0d0d"), UITheme.COL_DANGER, 6, 8))
		btn.add_theme_color_override("font_color", UITheme.COL_DANGER)
	else:
		btn.text = "Marcar Ganador (✓ / ✗)"
		btn.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)


# ====================================================================
# 2) ROSTER
# ====================================================================
func _build_tab_roster() -> void:
	var pad := MarginContainer.new()
	pad.name = "2. Roster"
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	_nav_tabs.add_child(pad)

	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	pad.add_child(split)

	_roster_list = ItemList.new()
	_roster_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_roster_list.custom_minimum_size = Vector2(260, 320)
	_roster_list.size_flags_stretch_ratio = 0.85
	_roster_list.item_selected.connect(_on_roster_selected)
	split.add_child(_roster_list)

	var right_p := PanelContainer.new()
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_p.size_flags_stretch_ratio = 1.4
	split.add_child(right_p)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_p.add_child(scroll)

	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 10)
	scroll.add_child(rv)

	_roster_doll = PaperDollView.new()
	_roster_doll.custom_minimum_size = Vector2(180, 180)
	_roster_doll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rv.add_child(_roster_doll)

	_roster_name_lbl = Label.new()
	_roster_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roster_name_lbl.add_theme_font_size_override("font_size", 20)
	_roster_name_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	rv.add_child(_roster_name_lbl)

	_roster_stats_lbl = RichTextLabel.new()
	_roster_stats_lbl.bbcode_enabled = true
	_roster_stats_lbl.fit_content = true
	_roster_stats_lbl.scroll_active = false
	rv.add_child(_roster_stats_lbl)

	var act_lbl := Label.new()
	act_lbl.text = "Acciones de Relación (Rival / Aliado)"
	act_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	rv.add_child(act_lbl)

	_roster_target_opt = OptionButton.new()
	_roster_target_opt.custom_minimum_size.y = 48
	rv.add_child(_roster_target_opt)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	rv.add_child(act_row)

	var riv_btn := Button.new()
	riv_btn.text = "+ Añadir Rivalidad"
	riv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_surface_button(riv_btn)
	riv_btn.pressed.connect(_on_roster_add_rivalry)
	act_row.add_child(riv_btn)

	var ally_btn := Button.new()
	ally_btn.text = "+ Añadir Aliado"
	ally_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_surface_button(ally_btn)
	ally_btn.pressed.connect(_on_roster_add_ally)
	act_row.add_child(ally_btn)


func _on_roster_selected(idx: int) -> void:
	if idx < 0 or idx >= _cached_roster.size():
		return
	var db := _get_db()
	var w: Dictionary = _cached_roster[idx]
	_selected_wrestler_id = int(w["id"])
	var parsed = JSON.parse_string(str(w.get("appearance_json", "{}")))
	_roster_doll.set_appearance(parsed if typeof(parsed) == TYPE_DICTIONARY else GameCatalog.default_appearance())
	_roster_name_lbl.text = "%s (%s)" % [str(w["gimmick_name"]), str(w["real_name"])]

	var health_txt := "Lesionado (%d sem)" % int(w["injury_weeks"]) if str(w["status"]) == "INJURED" else "Saludable (100%)"
	var rumble_txt := " | [color=#FFE600]★ Oportunidad Royal Rumble[/color]" if int(w.get("has_rumble_shot", 0)) == 1 else ""
	var allies := TeamManager.get_allies(db, _selected_wrestler_id)
	var ally_names: PackedStringArray = []
	for a in allies:
		ally_names.append(str(a["gimmick_name"]))
	var ally_str := ", ".join(ally_names) if not ally_names.is_empty() else "Ninguno"

	var reigns := TeamManager.get_wrestler_reigns(db, _selected_wrestler_id)
	var reign_lines: PackedStringArray = []
	for r in reigns:
		var end_s := "Campeón Actual" if r.get("end_week") == null else "Sem %d" % int(r["end_week"])
		reign_lines.append("• %s (Sem %d - %s, %d def.)" % [str(r["title_name"]), int(r["start_week"]), end_s, int(r["defenses"])])
	var reign_str := "\n".join(reign_lines) if not reign_lines.is_empty() else "Sin títulos ganados aún en la empresa."

	_roster_stats_lbl.clear()
	_roster_stats_lbl.append_text((
		"Estatus: %s | Rol: %s | Estilo: %s%s\n"
		+ "Salud: %s | Felicidad: %d/100 | Lealtad: %d/100 | Enemistad: %d\n"
		+ "Récord: %dV - %dD | Salario: $%d | Aliados: %s\n\n"
		+ "[color=#FFE600][b]Atributos[/b][/color]\n"
		+ "Fuerza: %d | Velocidad: %d | Técnica: %d | Agilidad: %d | Salto: %d | Carisma: %d | Popularidad: %d\n\n"
		+ "[color=#FFE600][b]Historial de Campeonatos (%d reinados)[/b][/color]\n%s"
	) % [
		GameCatalog.get_status_label(str(w["status"])),
		GameCatalog.get_role_label(str(w["role"])),
		str(w["fighting_style"]),
		rumble_txt,
		health_txt,
		int(w["happiness"]),
		int(w.get("loyalty", 50)),
		int(w.get("enemity", 0)),
		int(w.get("wins", 0)),
		int(w.get("losses", 0)),
		int(w["salary"]),
		ally_str,
		int(w["strength"]),
		int(w["speed"]),
		int(w["in_ring"]),
		int(w.get("agility", 50)),
		int(w.get("jumping", 50)),
		int(w["charisma"]),
		int(w["popularity"]),
		reigns.size(),
		reign_str,
	])


func _on_roster_add_rivalry() -> void:
	if _selected_wrestler_id <= 0 or _roster_target_opt.item_count == 0 or _selected_brand_id <= 0:
		return
	var other_id := int(_roster_target_opt.get_item_metadata(_roster_target_opt.selected))
	if StaffOffice.create_rivalry(_get_db(), _selected_brand_id, _selected_wrestler_id, other_id, 8) > 0:
		_set_banner("Nueva rivalidad iniciada en el roster.", false)
	else:
		_set_banner("Elige un luchador distinto para la rivalidad.", true)


func _on_roster_add_ally() -> void:
	if _selected_wrestler_id <= 0 or _roster_target_opt.item_count == 0:
		return
	var other_id := int(_roster_target_opt.get_item_metadata(_roster_target_opt.selected))
	if TeamManager.add_ally(_get_db(), _selected_wrestler_id, other_id):
		_set_banner("Alianza registrada.", false)
		_on_roster_selected(_roster_list.get_selected_items()[0])


# ====================================================================
# 3) EQUIPOS
# ====================================================================
func _build_tab_equipos() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "3. Equipos"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_nav_tabs.add_child(scroll)

	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 10)
	scroll.add_child(m)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var p := PanelContainer.new()
	v.add_child(p)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 8)
	p.add_child(fv)

	var hdr := Label.new()
	hdr.text = "Facciones y Equipos de la Empresa"
	hdr.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	fv.add_child(hdr)

	_teams_list = ItemList.new()
	_teams_list.custom_minimum_size = Vector2(220, 140)
	_teams_list.item_selected.connect(_on_team_selected)
	fv.add_child(_teams_list)

	_team_name_in = LineEdit.new()
	_team_name_in.placeholder_text = "Nombre del equipo o facción"
	_team_name_in.custom_minimum_size.y = 48
	fv.add_child(_team_name_in)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	fv.add_child(row)
	_team_role_opt = OptionButton.new()
	_team_role_opt.custom_minimum_size.y = 48
	_team_role_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for r in GameCatalog.WRESTLER_ROLES:
		_team_role_opt.add_item(r["label"])
	row.add_child(_team_role_opt)

	_team_cohesion_spin = SpinBox.new()
	_team_cohesion_spin.min_value = 0
	_team_cohesion_spin.max_value = 100
	_team_cohesion_spin.value = 70
	_team_cohesion_spin.prefix = "Cohesión: "
	_team_cohesion_spin.custom_minimum_size.y = 48
	row.add_child(_team_cohesion_spin)

	var mem_lbl := Label.new()
	mem_lbl.text = "Integrantes del equipo:"
	fv.add_child(mem_lbl)

	_team_members_box = VBoxContainer.new()
	fv.add_child(_team_members_box)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	fv.add_child(btns)

	var save_t_btn := Button.new()
	save_t_btn.text = "Guardar Equipo"
	save_t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_accent_button(save_t_btn)
	save_t_btn.pressed.connect(_on_save_team_pressed)
	btns.add_child(save_t_btn)

	var new_t_btn := Button.new()
	new_t_btn.text = "Nuevo"
	UITheme.apply_surface_button(new_t_btn)
	new_t_btn.pressed.connect(func():
		_editing_team_id = -1
		_team_name_in.text = ""
		_refresh_teams_tab(_get_db())
	)
	btns.add_child(new_t_btn)

	var del_t_btn := Button.new()
	del_t_btn.text = "Eliminar"
	UITheme.apply_surface_button(del_t_btn)
	del_t_btn.pressed.connect(_on_delete_team_pressed)
	btns.add_child(del_t_btn)


func _on_team_selected(idx: int) -> void:
	if idx < 0 or idx >= _cached_teams.size():
		return
	var t: Dictionary = _cached_teams[idx]
	_editing_team_id = int(t["id"])
	_team_name_in.text = str(t["name"])
	_team_cohesion_spin.value = int(t["cohesion"])
	for i in range(GameCatalog.WRESTLER_ROLES.size()):
		if GameCatalog.WRESTLER_ROLES[i]["code"] == str(t["role"]):
			_team_role_opt.select(i)
	var mem_set := {}
	for m in t.get("members", []):
		mem_set[int(m["id"])] = true
	for wid in _team_member_checks.keys():
		var cb: CheckBox = _team_member_checks[wid]
		cb.button_pressed = mem_set.has(int(wid))


func _on_save_team_pressed() -> void:
	var t_name := _team_name_in.text.strip_edges()
	if t_name.is_empty():
		_set_banner("Escribe un nombre para el equipo.", true)
		return
	var role_code: String = GameCatalog.WRESTLER_ROLES[_team_role_opt.selected]["code"]
	var members: Array = []
	for wid in _team_member_checks.keys():
		var cb: CheckBox = _team_member_checks[wid]
		if cb.button_pressed:
			members.append(int(wid))
	if _editing_team_id > 0:
		TeamManager.update_team(_get_db(), _editing_team_id, t_name, role_code, int(_team_cohesion_spin.value), members)
	else:
		TeamManager.create_team(_get_db(), _company_id, t_name, role_code, int(_team_cohesion_spin.value), members)
	_editing_team_id = -1
	_team_name_in.text = ""
	_set_banner("Equipo '%s' guardado." % t_name, false)
	_refresh_all(false)


func _on_delete_team_pressed() -> void:
	if _editing_team_id <= 0:
		return
	TeamManager.delete_team(_get_db(), _editing_team_id)
	_editing_team_id = -1
	_team_name_in.text = ""
	_refresh_all(false)


# ====================================================================
# 4) CALENDARIO (MODO UNIVERSO SVR 2011)
# ====================================================================
func _build_tab_calendario() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "4. Calendario"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_nav_tabs.add_child(scroll)

	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 10)
	scroll.add_child(m)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	_cal_month_lbl = Label.new()
	_cal_month_lbl.text = "Calendario Mensual (Pulsa en un show para editarlo o en un día libre para Crear Nuevo Show)"
	_cal_month_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cal_month_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	v.add_child(_cal_month_lbl)

	_cal_grid = GridContainer.new()
	_cal_grid.columns = 7
	_cal_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cal_grid.add_theme_constant_override("h_separation", 6)
	_cal_grid.add_theme_constant_override("v_separation", 6)
	v.add_child(_cal_grid)


func _refresh_calendar_grid() -> void:
	for ch in _cal_grid.get_children():
		ch.queue_free()

	for d in GameCatalog.SHOW_DAYS:
		var h := Label.new()
		h.text = d
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_theme_color_override("font_color", UITheme.COL_ACCENT)
		_cal_grid.add_child(h)

	var day_shows := {}
	for d in GameCatalog.SHOW_DAYS:
		day_shows[d] = []
	for b in _cached_brands:
		var sday := str(b.get("show_day", "Viernes"))
		if day_shows.has(sday):
			day_shows[sday].append(b)

	for week_row in range(4):
		for col in range(7):
			var day_name: String = GameCatalog.SHOW_DAYS[col]
			var cell := PanelContainer.new()
			cell.custom_minimum_size = Vector2(110, 108)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_cal_grid.add_child(cell)

			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 4)
			cell.add_child(cv)

			var day_num := week_row * 7 + col + 1
			var num_lbl := Label.new()
			num_lbl.text = "Día %d" % day_num
			num_lbl.add_theme_font_size_override("font_size", 12)
			num_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
			cv.add_child(num_lbl)

			var shows_here: Array = day_shows[day_name]
			for s in shows_here:
				var sb := Button.new()
				var col_hex := str(s.get("color_hex", "#FFE600"))
				var cat_lbl := GameCatalog.get_category_label(str(s.get("category", "MAIN")))
				sb.text = "%s\n(%s)" % [str(s["name"]), cat_lbl]
				sb.custom_minimum_size.y = 48
				sb.add_theme_stylebox_override("normal", UITheme.make_panel_box(Color.html(col_hex) * Color(0.25, 0.25, 0.25, 1.0), Color.html(col_hex), 6, 4))
				var s_copy: Dictionary = s
				sb.pressed.connect(func(): _open_show_wizard(day_name, s_copy))
				cv.add_child(sb)

			if week_row == 3 and col == 6:
				var ppv := Label.new()
				ppv.text = "★ PPV ESTELAR"
				ppv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				ppv.add_theme_font_size_override("font_size", 12)
				ppv.add_theme_color_override("font_color", UITheme.COL_ACCENT)
				cv.add_child(ppv)

			if shows_here.is_empty():
				var empty_btn := Button.new()
				empty_btn.text = "+ Show"
				empty_btn.custom_minimum_size.y = 48
				empty_btn.pressed.connect(func(): _open_show_wizard(day_name, {}))
				cv.add_child(empty_btn)


func _build_show_wizard_modal() -> void:
	_show_wizard_modal = Window.new()
	_show_wizard_modal.title = "Configurar / Crear Nuevo Show"
	_show_wizard_modal.size = Vector2i(580, 620)
	_show_wizard_modal.visible = false
	_show_wizard_modal.close_requested.connect(func(): _show_wizard_modal.hide())
	add_child(_show_wizard_modal)

	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_show_wizard_modal.add_child(bg)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_show_wizard_modal.add_child(scroll)

	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(m)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	v.add_child(_lbl("1. Nombre del Show, Color y Logo"))
	_wiz_name_in = LineEdit.new()
	_wiz_name_in.placeholder_text = "Ej. Noche de Alto Voltaje"
	_wiz_name_in.custom_minimum_size.y = 48
	v.add_child(_wiz_name_in)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	v.add_child(row1)
	_wiz_color_opt = OptionButton.new()
	_wiz_color_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wiz_color_opt.custom_minimum_size.y = 48
	for i in range(GameCatalog.BRAND_COLORS.size()):
		_wiz_color_opt.add_item(GameCatalog.BRAND_COLORS[i]["name"])
		_wiz_color_opt.set_item_metadata(i, GameCatalog.BRAND_COLORS[i]["hex"])
	row1.add_child(_wiz_color_opt)

	_wiz_logo_opt = OptionButton.new()
	_wiz_logo_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wiz_logo_opt.custom_minimum_size.y = 48
	for lg in ["ring", "corona", "estrella", "calavera", "tryout"]:
		_wiz_logo_opt.add_item("Logo: " + lg)
	row1.add_child(_wiz_logo_opt)

	v.add_child(_lbl("2. Categoría del Show"))
	_wiz_cat_opt = OptionButton.new()
	_wiz_cat_opt.custom_minimum_size.y = 48
	for c in GameCatalog.SHOW_CATEGORIES:
		_wiz_cat_opt.add_item(c["label"])
	v.add_child(_wiz_cat_opt)

	v.add_child(_lbl("3. Títulos (Propios o Compartidos con otra marca)"))
	_wiz_title_mode_opt = OptionButton.new()
	_wiz_title_mode_opt.custom_minimum_size.y = 48
	_wiz_title_mode_opt.add_item("Títulos propios del show")
	_wiz_title_mode_opt.add_item("Compartir título existente (afecta su ranking)")
	_wiz_title_mode_opt.item_selected.connect(func(idx: int): _wiz_shared_title_opt.visible = (idx == 1))
	v.add_child(_wiz_title_mode_opt)

	_wiz_shared_title_opt = OptionButton.new()
	_wiz_shared_title_opt.custom_minimum_size.y = 48
	_wiz_shared_title_opt.visible = false
	v.add_child(_wiz_shared_title_opt)

	v.add_child(_lbl("4. Asignación de Luchadores (Exclusivo vs Doble Marca)"))
	_wiz_roster_box = VBoxContainer.new()
	_wiz_roster_box.add_theme_constant_override("separation", 6)
	v.add_child(_wiz_roster_box)

	v.add_child(_lbl("5. Cantidad de Combates por Show (Máximo 7)"))
	_wiz_match_count_spin = SpinBox.new()
	_wiz_match_count_spin.min_value = 3
	_wiz_match_count_spin.max_value = 7
	_wiz_match_count_spin.value = 4
	_wiz_match_count_spin.custom_minimum_size.y = 48
	v.add_child(_wiz_match_count_spin)

	var save_btn := Button.new()
	save_btn.text = "Guardar Show en Calendario"
	UITheme.apply_accent_button(save_btn)
	save_btn.pressed.connect(_on_save_show_wizard)
	v.add_child(save_btn)


func _open_show_wizard(day_name: String, existing: Dictionary) -> void:
	_wiz_day = day_name
	_wiz_editing_brand_id = int(existing.get("id", -1)) if not existing.is_empty() else -1
	_show_wizard_modal.title = ("Editar Show (%s)" % day_name) if _wiz_editing_brand_id > 0 else ("Crear Nuevo Show (%s)" % day_name)
	_wiz_name_in.text = str(existing.get("name", ""))
	_wiz_match_count_spin.value = int(existing.get("match_count", 4))

	_wiz_shared_title_opt.clear()
	for i in range(_cached_titles.size()):
		_wiz_shared_title_opt.add_item("%s (%s)" % [str(_cached_titles[i]["name"]), str(_cached_titles[i]["brand_name"])])
		_wiz_shared_title_opt.set_item_metadata(i, int(_cached_titles[i]["id"]))

	for ch in _wiz_roster_box.get_children():
		ch.queue_free()
	_wiz_roster_checks.clear()

	var db := _get_db()
	for w in _cached_roster:
		var wid := int(w["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_wiz_roster_box.add_child(row)

		var cb := CheckBox.new()
		cb.text = str(w["gimmick_name"])
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cur_brands: Array = db.get_wrestler_brand_ids(wid)
		if _wiz_editing_brand_id > 0:
			cb.button_pressed = cur_brands.has(_wiz_editing_brand_id)
		row.add_child(cb)

		var mode := OptionButton.new()
		mode.custom_minimum_size.y = 40
		mode.add_item("Exclusivo de esta marca")
		mode.add_item("Doble Marca (Multi-marca)")
		if cur_brands.size() > 1:
			mode.select(1)
		row.add_child(mode)
		_wiz_roster_checks[wid] = {"include": cb, "mode": mode}

	_show_wizard_modal.popup_centered()


func _on_save_show_wizard() -> void:
	var s_name := _wiz_name_in.text.strip_edges()
	if s_name.is_empty():
		return
	var db := _get_db()
	var col_hex := str(_wiz_color_opt.get_item_metadata(_wiz_color_opt.selected))
	var logo_key := _wiz_logo_opt.get_item_text(_wiz_logo_opt.selected).replace("Logo: ", "")
	var cat_code: String = GameCatalog.SHOW_CATEGORIES[_wiz_cat_opt.selected]["code"]
	var m_count := int(_wiz_match_count_spin.value)

	var brand_id := _wiz_editing_brand_id
	if brand_id > 0:
		BrandManager.update_brand(db, brand_id, s_name, _wiz_day, cat_code, col_hex, logo_key, m_count)
	else:
		brand_id = BrandManager.create_brand(db, _company_id, s_name, _wiz_day, cat_code == "DEVELOPMENTAL", cat_code, col_hex, logo_key, m_count)
		if brand_id > 0 and _wiz_title_mode_opt.selected == 0:
			BrandManager.create_title(db, brand_id, "Campeonato de %s" % s_name, "MIDCARD")

	if brand_id > 0 and _wiz_title_mode_opt.selected == 1 and _wiz_shared_title_opt.item_count > 0:
		var t_id := int(_wiz_shared_title_opt.get_item_metadata(_wiz_shared_title_opt.selected))
		var t_brands := BrandManager.get_title_brand_ids(db, t_id)
		if not t_brands.has(brand_id):
			t_brands.append(brand_id)
		BrandManager.set_title_brands(db, t_id, t_brands)

	if brand_id > 0:
		for wid in _wiz_roster_checks.keys():
			var pair: Dictionary = _wiz_roster_checks[wid]
			var cb: CheckBox = pair["include"]
			var mode: OptionButton = pair["mode"]
			if not cb.button_pressed:
				continue
			if mode.selected == 0:
				BrandManager.set_wrestler_brands(db, int(wid), [brand_id])
			else:
				var cur: Array = db.get_wrestler_brand_ids(int(wid))
				if not cur.has(brand_id):
					cur.append(brand_id)
				BrandManager.set_wrestler_brands(db, int(wid), cur)

	_show_wizard_modal.hide()
	_set_banner("Show '%s' guardado en el calendario." % s_name, false)
	_refresh_all(true)


# ====================================================================
# 5) FICHAJES Y TRYOUTS
# ====================================================================
func _build_tab_fichajes() -> void:
	var sub_tabs := TabContainer.new()
	sub_tabs.name = "5. Fichajes y Tryouts"
	_nav_tabs.add_child(sub_tabs)

	# Sub-pestaña A: Mercado de Talentos
	var mkt_scroll := ScrollContainer.new()
	mkt_scroll.name = "Mercado de Talentos"
	mkt_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sub_tabs.add_child(mkt_scroll)
	var mm := MarginContainer.new()
	mm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mm.add_theme_constant_override("margin_left", 10)
	mm.add_theme_constant_override("margin_right", 10)
	mm.add_theme_constant_override("margin_top", 10)
	mkt_scroll.add_child(mm)
	var mv := VBoxContainer.new()
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.add_theme_constant_override("separation", 8)
	mm.add_child(mv)

	var flt_row := HBoxContainer.new()
	flt_row.add_theme_constant_override("separation", 8)
	mv.add_child(flt_row)
	_mkt_filter_opt = OptionButton.new()
	_mkt_filter_opt.custom_minimum_size.y = 48
	_mkt_filter_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mkt_filter_opt.add_item("Ordenar por Popularidad")
	_mkt_filter_opt.set_item_metadata(0, "POPULARITY")
	_mkt_filter_opt.add_item("Interesados en un cambio")
	_mkt_filter_opt.set_item_metadata(1, "WANTS_CHANGE")
	_mkt_filter_opt.add_item("Menor Costo / Salario")
	_mkt_filter_opt.set_item_metadata(2, "COST")
	_mkt_filter_opt.item_selected.connect(func(_i: int): _refresh_market())
	flt_row.add_child(_mkt_filter_opt)

	_mkt_brand_opt = OptionButton.new()
	_mkt_brand_opt.custom_minimum_size.y = 48
	_mkt_brand_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flt_row.add_child(_mkt_brand_opt)

	_mkt_list = ItemList.new()
	_mkt_list.custom_minimum_size = Vector2(240, 210)
	_mkt_list.item_selected.connect(_on_mkt_selected)
	mv.add_child(_mkt_list)

	_mkt_info_lbl = Label.new()
	_mkt_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(_mkt_info_lbl)

	var neg_row := HBoxContainer.new()
	neg_row.add_theme_constant_override("separation", 8)
	mv.add_child(neg_row)
	_mkt_bonus_spin = SpinBox.new()
	_mkt_bonus_spin.min_value = 0
	_mkt_bonus_spin.max_value = 500000
	_mkt_bonus_spin.step = 250
	_mkt_bonus_spin.prefix = "Prima $: "
	_mkt_bonus_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mkt_bonus_spin.custom_minimum_size.y = 48
	neg_row.add_child(_mkt_bonus_spin)

	_mkt_salary_spin = SpinBox.new()
	_mkt_salary_spin.min_value = 100
	_mkt_salary_spin.max_value = 100000
	_mkt_salary_spin.step = 50
	_mkt_salary_spin.prefix = "Salario $: "
	_mkt_salary_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mkt_salary_spin.custom_minimum_size.y = 48
	neg_row.add_child(_mkt_salary_spin)

	var sign_btn := Button.new()
	sign_btn.text = "Enviar Oferta de Fichaje / Robo"
	UITheme.apply_accent_button(sign_btn)
	sign_btn.pressed.connect(_on_mkt_sign_pressed)
	mv.add_child(sign_btn)

	# Sub-pestaña B: Tryouts (Reclutamiento)
	var try_scroll := ScrollContainer.new()
	try_scroll.name = "Tryouts (Reclutamiento)"
	try_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sub_tabs.add_child(try_scroll)
	var tm := MarginContainer.new()
	tm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tm.add_theme_constant_override("margin_left", 10)
	tm.add_theme_constant_override("margin_right", 10)
	tm.add_theme_constant_override("margin_top", 10)
	try_scroll.add_child(tm)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 8)
	tm.add_child(tv)

	_try_brand_opt = OptionButton.new()
	_try_brand_opt.custom_minimum_size.y = 48
	tv.add_child(_try_brand_opt)

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 8)
	tv.add_child(t_row)
	_try_count_spin = SpinBox.new()
	_try_count_spin.min_value = 1
	_try_count_spin.max_value = 20
	_try_count_spin.value = 5
	_try_count_spin.prefix = "Prospectos: "
	_try_count_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_try_count_spin.custom_minimum_size.y = 48
	_try_count_spin.value_changed.connect(func(_v: float): _update_tryout_preview())
	t_row.add_child(_try_count_spin)

	_try_months_spin = SpinBox.new()
	_try_months_spin.min_value = 1
	_try_months_spin.max_value = 6
	_try_months_spin.value = 3
	_try_months_spin.prefix = "Meses: "
	_try_months_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_try_months_spin.custom_minimum_size.y = 48
	_try_months_spin.value_changed.connect(func(_v: float): _update_tryout_preview())
	t_row.add_child(_try_months_spin)

	_try_cost_lbl = Label.new()
	tv.add_child(_try_cost_lbl)

	var start_t_btn := Button.new()
	start_t_btn.text = "Abrir Convocatoria Tryout"
	UITheme.apply_accent_button(start_t_btn)
	start_t_btn.pressed.connect(_on_start_tryout_pressed)
	tv.add_child(start_t_btn)

	_try_active_list = ItemList.new()
	_try_active_list.custom_minimum_size = Vector2(200, 90)
	tv.add_child(_try_active_list)

	_try_prospects_list = ItemList.new()
	_try_prospects_list.custom_minimum_size = Vector2(200, 140)
	tv.add_child(_try_prospects_list)

	_try_hire_brand_opt = OptionButton.new()
	_try_hire_brand_opt.custom_minimum_size.y = 48
	tv.add_child(_try_hire_brand_opt)

	var h_row := HBoxContainer.new()
	h_row.add_theme_constant_override("separation", 8)
	tv.add_child(h_row)
	var hire_btn := Button.new()
	hire_btn.text = "Contratar Prospecto"
	hire_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_surface_button(hire_btn)
	hire_btn.pressed.connect(_on_hire_prospect_pressed)
	h_row.add_child(hire_btn)

	var rel_btn := Button.new()
	rel_btn.text = "Liberar Prospecto"
	rel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_surface_button(rel_btn)
	rel_btn.pressed.connect(_on_release_prospect_pressed)
	h_row.add_child(rel_btn)


# ====================================================================
# MODALES: SOLICITUDES SIN DIÁLOGOS, OFICINA, ARENA OPCIÓN B
# ====================================================================
func _build_requests_modal() -> void:
	_requests_modal = Window.new()
	_requests_modal.title = "Solicitudes del Vestuario (Sin Diálogos) y Asistente"
	_requests_modal.size = Vector2i(620, 480)
	_requests_modal.visible = false
	_requests_modal.close_requested.connect(func(): _requests_modal.hide())
	add_child(_requests_modal)

	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_requests_modal.add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	_requests_modal.add_child(m)

	_requests_text = RichTextLabel.new()
	_requests_text.bbcode_enabled = true
	m.add_child(_requests_text)


func _refresh_requests_modal() -> void:
	var db := _get_db()
	_requests_text.clear()
	_requests_text.append_text("[color=#FFE600][b]SOLICITUDES ACTIVAS (RESPONDE CON TUS ACCIONES EN CARTELERA)[/b][/color]\n")
	var reqs: Array = RequestManager.get_open_requests(db, _company_id)
	if reqs.is_empty():
		_requests_text.append_text("• No hay solicitudes pendientes en el vestuario.\n")
	else:
		for r in reqs:
			_requests_text.append_text("• [b]%s[/b] (vence Sem %d | Lealtad %d): %s\n" % [
				str(r["gimmick_name"]), int(r["deadline_week"]), int(r.get("loyalty", 50)), str(r["message"])
			])

	var rep := _last_report
	if rep.is_empty():
		rep = WeeklyAssistant.build_report(db, _company_id, int(db.get_db_meta("current_week", "1")))
	_requests_text.append_text("\n[color=#FFE600][b]ASISTENTE SEMANAL — SEMANA %d[/b][/color]\n" % int(rep.get("week", 1)))
	for line in rep.get("summary_lines", []):
		_requests_text.append_text(str(line) + "\n")
	_requests_text.append_text("\n[color=#FFE600][b]Alertas Proactivas:[/b][/color]\n")
	for al in rep.get("alerts", []):
		_requests_text.append_text("• " + str(al) + "\n")
	_requests_text.append_text("\n[color=#22C55E][b]Pendientes:[/b][/color]\n")
	for pe in rep.get("pending_items", []):
		_requests_text.append_text("• " + str(pe) + "\n")


func _build_office_modal() -> void:
	_office_modal = Window.new()
	_office_modal.title = "Oficina: Finanzas, Gimnasio, Staff e Historial de Campeonatos"
	_office_modal.size = Vector2i(660, 560)
	_office_modal.visible = false
	_office_modal.close_requested.connect(func(): _office_modal.hide())
	add_child(_office_modal)

	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_office_modal.add_child(bg)

	var tabs := TabContainer.new()
	tabs.set_anchors_preset(Control.PRESET_FULL_RECT)
	_office_modal.add_child(tabs)

	# Finanzas y Demandas
	var fv := VBoxContainer.new()
	fv.name = "Finanzas y Demandas"
	fv.add_theme_constant_override("separation", 8)
	tabs.add_child(fv)
	_office_fin_lbl = Label.new()
	_office_fin_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fv.add_child(_office_fin_lbl)
	_office_buy_gym_btn = Button.new()
	_office_buy_gym_btn.text = "Comprar Gimnasio"
	UITheme.apply_accent_button(_office_buy_gym_btn)
	_office_buy_gym_btn.pressed.connect(func():
		var res := EconomyManager.buy_gym(_get_db(), _company_id)
		if res.get("ok", false):
			_set_banner("Gimnasio propio adquirido.", false)
			_refresh_all(false)
			_refresh_office_modal()
	)
	fv.add_child(_office_buy_gym_btn)
	_office_laws_list = ItemList.new()
	_office_laws_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fv.add_child(_office_laws_list)
	var settle_btn := Button.new()
	settle_btn.text = "Pagar Indemnización"
	UITheme.apply_surface_button(settle_btn)
	settle_btn.pressed.connect(func():
		var sel := _office_laws_list.get_selected_items()
		if not sel.is_empty():
			EconomyManager.settle_lawsuit(_get_db(), int(_cached_laws[sel[0]]["id"]))
			_refresh_all(false)
			_refresh_office_modal()
	)
	fv.add_child(settle_btn)

	# Staff
	var sv := VBoxContainer.new()
	sv.name = "Staff"
	sv.add_theme_constant_override("separation", 8)
	tabs.add_child(sv)
	_office_staff_list = ItemList.new()
	_office_staff_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.add_child(_office_staff_list)
	_office_cand_list = ItemList.new()
	_office_cand_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.add_child(_office_cand_list)
	var hire_s_btn := Button.new()
	hire_s_btn.text = "Contratar Candidato"
	UITheme.apply_accent_button(hire_s_btn)
	hire_s_btn.pressed.connect(func():
		var sel := _office_cand_list.get_selected_items()
		if not sel.is_empty():
			var c: Dictionary = _cached_cands[sel[0]]
			StaffOffice.hire_staff(_get_db(), _company_id, str(c["name"]), str(c["role"]), int(c["skill_level"]), int(c["salary"]))
			_cached_cands.remove_at(sel[0])
			_refresh_office_modal()
	)
	sv.add_child(hire_s_btn)

	# Historial de Campeonatos y Shows
	var hv := VBoxContainer.new()
	hv.name = "Historial de Títulos y Shows"
	hv.add_theme_constant_override("separation", 8)
	tabs.add_child(hv)
	_office_title_hist_list = ItemList.new()
	_office_title_hist_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hv.add_child(_office_title_hist_list)
	_office_show_hist_list = ItemList.new()
	_office_show_hist_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hv.add_child(_office_show_hist_list)


func _refresh_office_modal() -> void:
	var db := _get_db()
	var comp: Dictionary = db.get_by_id("companies", _company_id)
	var g_cost := EconomyManager.get_gym_purchase_cost(comp)
	_office_fin_lbl.text = "Presupuesto: $%d | Gimnasio: %s" % [
		int(comp["budget"]),
		"PROPIO" if str(comp["gym_status"]) == "OWNED" else "RENTADO ($%d/mes | Compra $%d)" % [int(comp["gym_monthly_cost"]), g_cost]
	]
	_office_buy_gym_btn.disabled = (str(comp["gym_status"]) == "OWNED") or (int(comp["budget"]) < g_cost)

	_office_laws_list.clear()
	_cached_laws = db.query("SELECT * FROM lawsuits WHERE company_id = ? AND status = 'OPEN';", [_company_id])
	for l in _cached_laws:
		_office_laws_list.add_item("%s — Indemnización $%d" % [str(l["reason"]), int(l["settlement_cost"])])

	_office_staff_list.clear()
	_cached_staff = StaffOffice.get_company_staff(db, _company_id)
	for s in _cached_staff:
		_office_staff_list.add_item("[%s] %s (Nv.%d | $%d/sem)" % [StaffOffice.get_role_label(str(s["role"])), str(s["name"]), int(s["skill_level"]), int(s["salary"])])

	if _cached_cands.is_empty():
		_cached_cands = StaffOffice.generate_staff_candidates(str(comp["country"]), 8)
	_office_cand_list.clear()
	for c in _cached_cands:
		_office_cand_list.add_item("[%s] %s (Nv.%d | $%d/sem)" % [str(c["role_label"]), str(c["name"]), int(c["skill_level"]), int(c["salary"])])

	_office_title_hist_list.clear()
	for tr in TeamManager.get_company_title_history(db, _company_id):
		var end_s := "Actual" if tr.get("end_week") == null else "Sem %d" % int(tr["end_week"])
		_office_title_hist_list.add_item("[%s] %s — %s (Sem %d - %s | %d def.)" % [
			str(tr["title_tier"]), str(tr["title_name"]), str(tr["champion_name"]), int(tr["start_week"]), end_s, int(tr["defenses"])
		])

	_office_show_hist_list.clear()
	var sh_rows: Array = db.query(
		"SELECT sh.*, b.name AS brand_name FROM shows_history sh INNER JOIN brands b ON b.id = sh.brand_id "
		+ "WHERE b.company_id = ? ORDER BY sh.date_week DESC LIMIT 20;", [_company_id]
	)
	for sh in sh_rows:
		_office_show_hist_list.add_item("Sem %d (%s): %d boletos ($%d) | Rating %d/100" % [
			int(sh["date_week"]), str(sh["brand_name"]), int(sh["tickets_sold"]), int(sh["ticket_revenue"]), int(sh["rating"])
		])


func _build_arena_modal() -> void:
	_arena_modal = Window.new()
	_arena_modal.title = "Simulación en Vivo (Opción B)"
	_arena_modal.size = Vector2i(700, 560)
	_arena_modal.visible = false
	_arena_modal.close_requested.connect(func(): _arena_modal.hide())
	add_child(_arena_modal)

	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arena_modal.add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	_arena_modal.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)

	_arena_match_opt = OptionButton.new()
	_arena_match_opt.custom_minimum_size.y = 48
	_arena_match_opt.item_selected.connect(func(i: int):
		if i >= 0 and i < _last_match_results.size():
			_arena_view.load_match(_last_match_results[i], _get_db())
	)
	v.add_child(_arena_match_opt)

	_arena_view = MatchArenaView.new()
	_arena_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_arena_view)


# ====================================================================
# REFRESH GENERAL Y SIMULACIÓN
# ====================================================================
func _refresh_all(rebuild_card: bool) -> void:
	var db := _get_db()
	if db == null or not db.is_open() or _company_id <= 0:
		return

	var comp: Dictionary = db.get_by_id("companies", _company_id)
	var week: int = int(db.get_db_meta("current_week", "1"))
	var month: int = ((week - 1) / 4) + 1
	var req_cnt: int = RequestManager.count_open_requests(db, _company_id)

	_top_company_lbl.text = str(comp.get("name", "SWM"))
	_top_week_lbl.text = "Mes %d • Semana %d" % [month, week]
	_top_budget_lbl.text = "Caja: $%d" % int(comp.get("budget", 0))
	_notif_btn.text = "Solicitudes / Asistente (%d)" % req_cnt

	_cached_brands = BrandManager.get_company_brands(db, _company_id)
	_cached_roster = BrandManager.get_company_wrestlers(db, _company_id)
	_cached_titles = BrandManager.get_company_titles(db, _company_id)

	_card_brand_opt.clear()
	for i in range(_cached_brands.size()):
		_card_brand_opt.add_item("%s (%s)" % [str(_cached_brands[i]["name"]), str(_cached_brands[i]["show_day"])])
		_card_brand_opt.set_item_metadata(i, int(_cached_brands[i]["id"]))
		if int(_cached_brands[i]["id"]) == _selected_brand_id:
			_card_brand_opt.select(i)
	if _card_brand_opt.item_count > 0 and _selected_brand_id <= 0:
		_selected_brand_id = int(_card_brand_opt.get_item_metadata(0))

	if rebuild_card or _pending_card.is_empty():
		_rebuild_suggested_card()
	else:
		_render_match_cards()

	_refresh_roster_tab()
	_refresh_teams_tab(db)
	_refresh_calendar_grid()
	_refresh_fichajes_tab(db)


func _refresh_roster_tab() -> void:
	_roster_list.clear()
	_roster_target_opt.clear()
	for i in range(_cached_roster.size()):
		var w: Dictionary = _cached_roster[i]
		_roster_list.add_item("%s | Pop %d | Fel %d | Leal %d" % [
			str(w["gimmick_name"]), int(w["popularity"]), int(w["happiness"]), int(w.get("loyalty", 50))
		])
		_roster_target_opt.add_item(str(w["gimmick_name"]))
		_roster_target_opt.set_item_metadata(i, int(w["id"]))
	if not _cached_roster.is_empty():
		_roster_list.select(0)
		_on_roster_selected(0)
	if _roster_target_opt.item_count > 1:
		_roster_target_opt.select(1)


func _refresh_teams_tab(db: Node) -> void:
	_teams_list.clear()
	_cached_teams = TeamManager.get_company_teams(db, _company_id)
	for t in _cached_teams:
		var names: PackedStringArray = []
		for m in t.get("members", []):
			names.append(str(m["gimmick_name"]))
		_teams_list.add_item("%s (%s | Cohesión %d): %s" % [
			str(t["name"]), str(t["role"]), int(t["cohesion"]), ", ".join(names)
		])
	for ch in _team_members_box.get_children():
		ch.queue_free()
	_team_member_checks.clear()
	for w in _cached_roster:
		var cb := CheckBox.new()
		cb.text = str(w["gimmick_name"])
		_team_members_box.add_child(cb)
		_team_member_checks[int(w["id"])] = cb


func _refresh_fichajes_tab(db: Node) -> void:
	_mkt_brand_opt.clear()
	_try_brand_opt.clear()
	_try_hire_brand_opt.clear()
	for i in range(_cached_brands.size()):
		var b: Dictionary = _cached_brands[i]
		_mkt_brand_opt.add_item(str(b["name"]))
		_mkt_brand_opt.set_item_metadata(i, int(b["id"]))
		_try_brand_opt.add_item(str(b["name"]))
		_try_brand_opt.set_item_metadata(i, int(b["id"]))
		_try_hire_brand_opt.add_item(str(b["name"]))
		_try_hire_brand_opt.set_item_metadata(i, int(b["id"]))
	_refresh_market()
	_update_tryout_preview()
	_try_active_list.clear()
	for t in TryoutManager.get_active_tryouts(db, _company_id):
		_try_active_list.add_item("Tryout #%d (%s): %d prospectos | %d sem restantes" % [
			int(t["id"]), str(t["brand_name"]), int(t["prospect_count"]), int(t["weeks_remaining"])
		])
	_try_prospects_list.clear()
	_cached_prospects = TryoutManager.get_company_prospects(db, _company_id)
	for p in _cached_prospects:
		var reg := " [REGEN]" if int(p.get("is_regen", 0)) == 1 else ""
		_try_prospects_list.add_item("%s%s (%s) | FUE %d VEL %d IN-RING %d" % [
			str(p["gimmick_name"]), reg, str(p["brand_name"]), int(p["strength"]), int(p["speed"]), int(p["in_ring"])
		])


func _refresh_market() -> void:
	if _mkt_filter_opt == null:
		return
	var f_mode := str(_mkt_filter_opt.get_item_metadata(_mkt_filter_opt.selected))
	_mkt_list.clear()
	_cached_market = BrandManager.get_market_wrestlers(_get_db(), _company_id, f_mode)
	for w in _cached_market:
		var tag := "Agente Libre" if bool(w.get("is_free_agent", true)) else "En %s [ROBO]" % str(w["current_company_name"])
		var wish := " • Quiere cambiar" if int(w.get("wants_change", 0)) == 1 else ""
		_mkt_list.add_item("%s | Pop %d | Leal %d | $%d | %s%s" % [
			str(w["gimmick_name"]), int(w["popularity"]), int(w.get("loyalty", 50)), int(w["salary"]), tag, wish
		])


func _on_mkt_selected(idx: int) -> void:
	if idx < 0 or idx >= _cached_market.size():
		return
	var w: Dictionary = _cached_market[idx]
	if bool(w.get("is_free_agent", true)):
		_mkt_bonus_spin.value = 0
		_mkt_salary_spin.value = int(w["salary"])
		_mkt_info_lbl.text = "Agente Libre: fichaje directo sin riesgo de demanda."
	else:
		var est := EconomyManager.estimate_poach_cost(w)
		_mkt_bonus_spin.value = int(est["signing_bonus"])
		_mkt_salary_spin.value = int(est["new_salary"])
		_mkt_info_lbl.text = "Robo a %s (Lealtad %d/100) | Riesgo demanda: %d%%" % [
			str(w["current_company_name"]), int(w.get("loyalty", 50)), int(round(float(est["lawsuit_chance"]) * 100.0))
		]


func _on_mkt_sign_pressed() -> void:
	var sel := _mkt_list.get_selected_items()
	if sel.is_empty() or _mkt_brand_opt.item_count == 0:
		return
	var w: Dictionary = _cached_market[sel[0]]
	var b_id := int(_mkt_brand_opt.get_item_metadata(_mkt_brand_opt.selected))
	var res := EconomyManager.sign_or_poach_wrestler(
		_get_db(), _company_id, b_id, int(w["id"]), null, int(_mkt_bonus_spin.value), int(_mkt_salary_spin.value)
	)
	if res.get("ok", false):
		var extra := " (¡Demanda iniciada!)" if int(res.get("lawsuit_id", -1)) > 0 else ""
		_set_banner("Fichaje completado: %s.%s" % [str(w["gimmick_name"]), extra], false)
		_refresh_all(false)
	else:
		_set_banner(str(res.get("reason", "Error en fichaje")), true)


func _update_tryout_preview() -> void:
	if _try_cost_lbl == null:
		return
	var c := TryoutManager.calculate_tryout_cost(int(_try_count_spin.value), int(_try_months_spin.value))
	_try_cost_lbl.text = "Costo Tryout: $%d (%d semanas)" % [c, int(_try_months_spin.value) * 4]


func _on_start_tryout_pressed() -> void:
	if _try_brand_opt.item_count == 0:
		return
	var b_id := int(_try_brand_opt.get_item_metadata(_try_brand_opt.selected))
	var res := TryoutManager.start_tryout(_get_db(), _company_id, b_id, int(_try_count_spin.value), int(_try_months_spin.value))
	if res.get("ok", false):
		_set_banner("Tryout iniciado ($%d)." % int(res["cost"]), false)
		_refresh_all(false)
	else:
		_set_banner(str(res.get("reason", "Error")), true)


func _on_hire_prospect_pressed() -> void:
	var sel := _try_prospects_list.get_selected_items()
	if sel.is_empty() or _try_hire_brand_opt.item_count == 0:
		return
	var p: Dictionary = _cached_prospects[sel[0]]
	var b_id := int(_try_hire_brand_opt.get_item_metadata(_try_hire_brand_opt.selected))
	if TryoutManager.hire_prospect(_get_db(), int(p["id"]), b_id):
		_set_banner("Prospecto '%s' contratado." % str(p["gimmick_name"]), false)
		_refresh_all(false)


func _on_release_prospect_pressed() -> void:
	var sel := _try_prospects_list.get_selected_items()
	if sel.is_empty():
		return
	var p: Dictionary = _cached_prospects[sel[0]]
	if TryoutManager.release_prospect(_get_db(), int(p["id"])):
		_set_banner("Prospecto liberado.", false)
		_refresh_all(false)


func _on_simulate_show_pressed() -> void:
	var db := _get_db()
	if db == null or _selected_brand_id <= 0:
		return
	var res: Dictionary = AIAndWorld.advance_full_week(db, _company_id, _selected_brand_id, _pending_card)
	if not res.get("ok", false):
		_set_banner(str(res.get("reason", "Error al simular")), true)
		return
	_last_match_results = res.get("match_results", [])
	_last_report = res.get("assistant_report", {})

	_arena_match_opt.clear()
	for i in range(_last_match_results.size()):
		var mr: Dictionary = _last_match_results[i]
		_arena_match_opt.add_item("%s vs %s (%s, %d/100)" % [
			str(mr["wrestler_a_name"]), str(mr["wrestler_b_name"]), str(mr.get("stipulation", "1v1")), int(mr["rating"])
		])
	if not _last_match_results.is_empty():
		_arena_match_opt.select(_last_match_results.size() - 1)
		_arena_view.load_match(_last_match_results[_last_match_results.size() - 1], db)

	var sm: Dictionary = res.get("show_summary", {})
	_set_banner("Semana %d simulada: %d boletos ($%d) | Rating %d/100. Pulsa 'Ver Último Show (Opción B)' o revisa Solicitudes." % [
		int(res["week"]), int(sm.get("tickets_sold", 0)), int(sm.get("ticket_revenue", 0)), int(sm.get("rating", 0))
	], false)
	_refresh_all(true)


func _fill_wrestler_option(opt: OptionButton, target_id: int) -> void:
	opt.clear()
	var sel_i := 0
	for i in range(_cached_roster.size()):
		var w: Dictionary = _cached_roster[i]
		opt.add_item("%s (Pop %d)" % [str(w["gimmick_name"]), int(w["popularity"])])
		opt.set_item_metadata(i, int(w["id"]))
		if int(w["id"]) == target_id:
			sel_i = i
	opt.select(sel_i)


func _make_cfg_opt(grid: GridContainer, lbl_txt: String, items: Array[String], cur_val: String) -> OptionButton:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Label.new()
	l.text = lbl_txt
	l.add_theme_font_size_override("font_size", 12)
	box.add_child(l)
	var opt := OptionButton.new()
	opt.custom_minimum_size.y = 48
	var sel := 0
	for i in range(items.size()):
		opt.add_item(items[i])
		if items[i] == cur_val:
			sel = i
	opt.select(sel)
	box.add_child(opt)
	grid.add_child(box)
	return opt


func _lbl(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	return l


func _set_banner(msg: String, is_err: bool) -> void:
	_banner_lbl.text = msg
	_banner_lbl.visible = not msg.is_empty()
	_banner_lbl.add_theme_color_override("font_color", UITheme.COL_DANGER if is_err else UITheme.COL_ACCENT)


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")
