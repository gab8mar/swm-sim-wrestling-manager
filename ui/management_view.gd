class_name ManagementView
extends Control
## Vista de Gestión de la Fase 2: Finanzas, Marcas/Títulos N:M, Fichajes, Tryouts y Oficina del Booker.

signal data_changed()

var _company_id: int = -1
var _header_label: Label
var _msg_label: Label
var _sub_tabs: TabContainer

# Sub-tab 1: Finanzas y Demandas
var _fin_summary: Label
var _buy_gym_btn: Button
var _lawsuits_list: ItemList
var _cached_lawsuits: Array = []

# Sub-tab 2: Marcas, Títulos y N:M
var _new_brand_name: LineEdit
var _new_brand_day: OptionButton
var _new_brand_dev: CheckBox
var _title_brand_opt: OptionButton
var _new_title_name: LineEdit
var _new_title_tier: OptionButton
var _nm_wrestler_opt: OptionButton
var _nm_checks_box: VBoxContainer
var _nm_brand_checks: Dictionary = {} # brand_id -> CheckBox
var _titles_list: ItemList

# Sub-tab 3: Mercado / Fichajes
var _market_brand_opt: OptionButton
var _market_list: ItemList
var _market_info: Label
var _cached_market: Array = []

# Sub-tab 4: Tryouts
var _tryout_brand_opt: OptionButton
var _tryout_count_spin: SpinBox
var _tryout_months_spin: SpinBox
var _tryout_cost_lbl: Label
var _tryout_active_list: ItemList
var _prospects_list: ItemList
var _hire_brand_opt: OptionButton
var _cached_prospects: Array = []

# Sub-tab 5: Staff y Oficina del Booker
var _staff_list: ItemList
var _candidates_list: ItemList
var _riv_brand_opt: OptionButton
var _riv_a_opt: OptionButton
var _riv_b_opt: OptionButton
var _riv_title_opt: OptionButton
var _riv_booker_opt: OptionButton
var _riv_weeks_spin: SpinBox
var _rivalries_list: ItemList
var _reassign_booker_opt: OptionButton

var _cached_brands: Array = []
var _cached_wrestlers: Array = []
var _cached_titles: Array = []
var _cached_staff: Array = []
var _cached_candidates: Array = []
var _cached_rivalries: Array = []


func _ready() -> void:
	_build_ui()


func refresh_view(company_id: int = -1) -> void:
	var db := _get_db()
	if db == null or not db.is_open():
		return
	if company_id > 0:
		_company_id = company_id
	else:
		var player_comp: Dictionary = BrandManager.get_player_company(db)
		_company_id = int(player_comp.get("id", -1))

	if _company_id <= 0:
		_header_label.text = "Sin empresa seleccionada. Crea o toma el control de una empresa en Universo."
		return

	var comp: Dictionary = db.get_by_id("companies", _company_id)
	if comp.is_empty():
		return
	_header_label.text = "Gestionando: %s (%s | %s) — Presupuesto: $%d | Prestigio: %d" % [
		str(comp["name"]),
		str(comp["country"]),
		GameCatalog.get_tier_label(str(comp["tier"])),
		int(comp["budget"]),
		int(comp["prestige"]),
	]

	_cached_brands = BrandManager.get_company_brands(db, _company_id)
	_cached_wrestlers = BrandManager.get_company_wrestlers(db, _company_id)
	_cached_titles = BrandManager.get_company_titles(db, _company_id)
	_cached_staff = StaffOffice.get_company_staff(db, _company_id)

	_refresh_finances(db, comp)
	_refresh_brands_tab(db)
	_refresh_market_tab(db)
	_refresh_tryouts_tab(db)
	_refresh_staff_office_tab(db, comp)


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

	_header_label = Label.new()
	_header_label.text = "Gestión Empresarial"
	_header_label.add_theme_font_size_override("font_size", 17)
	_header_label.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	_header_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_header_label)

	_msg_label = Label.new()
	_msg_label.visible = false
	_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_msg_label)

	_sub_tabs = TabContainer.new()
	_sub_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_sub_tabs)

	_build_finances_tab()
	_build_brands_tab()
	_build_market_tab()
	_build_tryouts_tab()
	_build_staff_office_tab()


func _build_finances_tab() -> void:
	var scroll := _make_tab_scroll("Finanzas y Demandas")
	var vbox := _make_tab_vbox(scroll)

	var gym_panel := PanelContainer.new()
	vbox.add_child(gym_panel)
	var gym_box := VBoxContainer.new()
	gym_box.add_theme_constant_override("separation", 8)
	gym_panel.add_child(gym_box)

	_fin_summary = Label.new()
	_fin_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gym_box.add_child(_fin_summary)

	_buy_gym_btn = Button.new()
	_buy_gym_btn.text = "Comprar Gimnasio Propio"
	_buy_gym_btn.custom_minimum_size = Vector2(240, 42)
	_buy_gym_btn.pressed.connect(_on_buy_gym_pressed)
	gym_box.add_child(_buy_gym_btn)

	var law_panel := PanelContainer.new()
	vbox.add_child(law_panel)
	var law_box := VBoxContainer.new()
	law_box.add_theme_constant_override("separation", 8)
	law_panel.add_child(law_box)

	var law_title := Label.new()
	law_title.text = "Demandas Legales Abiertas"
	law_title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	law_box.add_child(law_title)

	_lawsuits_list = ItemList.new()
	_lawsuits_list.custom_minimum_size = Vector2(200, 150)
	law_box.add_child(_lawsuits_list)

	var settle_btn := Button.new()
	settle_btn.text = "Pagar Indemnización (Cerrar Demanda)"
	settle_btn.custom_minimum_size = Vector2(260, 42)
	settle_btn.pressed.connect(_on_settle_lawsuit_pressed)
	law_box.add_child(settle_btn)


func _build_brands_tab() -> void:
	var scroll := _make_tab_scroll("Marcas y Títulos")
	var vbox := _make_tab_vbox(scroll)

	# Crear Marca
	var p1 := PanelContainer.new()
	vbox.add_child(p1)
	var b1 := VBoxContainer.new()
	b1.add_theme_constant_override("separation", 8)
	p1.add_child(b1)
	var t1 := Label.new()
	t1.text = "Crear Nueva Marca / Show"
	t1.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	b1.add_child(t1)

	var row_b := HBoxContainer.new()
	row_b.add_theme_constant_override("separation", 8)
	b1.add_child(row_b)
	_new_brand_name = LineEdit.new()
	_new_brand_name.placeholder_text = "Nombre de la marca (ej. Noche Extrema)"
	_new_brand_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_brand_name.custom_minimum_size.y = 40
	row_b.add_child(_new_brand_name)

	_new_brand_day = OptionButton.new()
	_new_brand_day.custom_minimum_size.y = 40
	for d in GameCatalog.SHOW_DAYS:
		_new_brand_day.add_item(d)
	row_b.add_child(_new_brand_day)

	_new_brand_dev = CheckBox.new()
	_new_brand_dev.text = "Filial / Tryout"
	b1.add_child(_new_brand_dev)

	var add_brand_btn := Button.new()
	add_brand_btn.text = "Crear Marca"
	add_brand_btn.custom_minimum_size.y = 42
	add_brand_btn.pressed.connect(_on_create_brand_pressed)
	b1.add_child(add_brand_btn)

	# Crear Título
	var p2 := PanelContainer.new()
	vbox.add_child(p2)
	var b2 := VBoxContainer.new()
	b2.add_theme_constant_override("separation", 8)
	p2.add_child(b2)
	var t2 := Label.new()
	t2.text = "Títulos por Marca y Tier"
	t2.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	b2.add_child(t2)

	var row_t := HBoxContainer.new()
	row_t.add_theme_constant_override("separation", 8)
	b2.add_child(row_t)
	_title_brand_opt = OptionButton.new()
	_title_brand_opt.custom_minimum_size.y = 40
	row_t.add_child(_title_brand_opt)
	_new_title_name = LineEdit.new()
	_new_title_name.placeholder_text = "Nombre del campeonato"
	_new_title_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_title_name.custom_minimum_size.y = 40
	row_t.add_child(_new_title_name)
	_new_title_tier = OptionButton.new()
	_new_title_tier.custom_minimum_size.y = 40
	for tt in GameCatalog.TITLE_TIERS:
		_new_title_tier.add_item(tt["label"])
	row_t.add_child(_new_title_tier)

	var add_title_btn := Button.new()
	add_title_btn.text = "Crear Título"
	add_title_btn.custom_minimum_size.y = 42
	add_title_btn.pressed.connect(_on_create_title_pressed)
	b2.add_child(add_title_btn)

	_titles_list = ItemList.new()
	_titles_list.custom_minimum_size = Vector2(200, 110)
	b2.add_child(_titles_list)

	# Asignación N:M
	var p3 := PanelContainer.new()
	vbox.add_child(p3)
	var b3 := VBoxContainer.new()
	b3.add_theme_constant_override("separation", 8)
	p3.add_child(b3)
	var t3 := Label.new()
	t3.text = "Asignación N:M de Luchadores a Múltiples Marcas"
	t3.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	b3.add_child(t3)

	_nm_wrestler_opt = OptionButton.new()
	_nm_wrestler_opt.custom_minimum_size.y = 40
	_nm_wrestler_opt.item_selected.connect(func(_i: int): _load_nm_checkboxes())
	b3.add_child(_nm_wrestler_opt)

	_nm_checks_box = VBoxContainer.new()
	b3.add_child(_nm_checks_box)

	var save_nm_btn := Button.new()
	save_nm_btn.text = "Guardar Asignación de Marcas"
	save_nm_btn.custom_minimum_size.y = 42
	save_nm_btn.pressed.connect(_on_save_nm_pressed)
	b3.add_child(save_nm_btn)


func _build_market_tab() -> void:
	var scroll := _make_tab_scroll("Mercado / Fichajes")
	var vbox := _make_tab_vbox(scroll)

	var p := PanelContainer.new()
	vbox.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	p.add_child(box)

	var lbl := Label.new()
	lbl.text = "Fichaje de Agentes Libres y Robo de Talento Rival"
	lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	box.add_child(lbl)

	_market_brand_opt = OptionButton.new()
	_market_brand_opt.custom_minimum_size.y = 40
	box.add_child(_market_brand_opt)

	_market_list = ItemList.new()
	_market_list.custom_minimum_size = Vector2(220, 220)
	_market_list.item_selected.connect(_on_market_selected)
	box.add_child(_market_list)

	_market_info = Label.new()
	_market_info.text = "Selecciona un luchador del mercado para ver su costo de fichaje."
	_market_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_market_info)

	var sign_btn := Button.new()
	sign_btn.text = "Fichar / Robar Talento"
	sign_btn.custom_minimum_size.y = 44
	sign_btn.pressed.connect(_on_sign_market_pressed)
	box.add_child(sign_btn)


func _build_tryouts_tab() -> void:
	var scroll := _make_tab_scroll("Tryouts y Regens")
	var vbox := _make_tab_vbox(scroll)

	var p1 := PanelContainer.new()
	vbox.add_child(p1)
	var b1 := VBoxContainer.new()
	b1.add_theme_constant_override("separation", 8)
	p1.add_child(b1)

	var t1 := Label.new()
	t1.text = "Convocar Tryout (1-20 prospectos, incluye Regens de retirados)"
	t1.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	b1.add_child(t1)

	_tryout_brand_opt = OptionButton.new()
	_tryout_brand_opt.custom_minimum_size.y = 40
	b1.add_child(_tryout_brand_opt)

	var params := HBoxContainer.new()
	params.add_theme_constant_override("separation", 10)
	b1.add_child(params)
	_tryout_count_spin = SpinBox.new()
	_tryout_count_spin.min_value = 1
	_tryout_count_spin.max_value = 20
	_tryout_count_spin.value = 5
	_tryout_count_spin.prefix = "Prospectos: "
	_tryout_count_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tryout_count_spin.custom_minimum_size.y = 40
	_tryout_count_spin.value_changed.connect(func(_v: float): _update_tryout_cost_preview())
	params.add_child(_tryout_count_spin)

	_tryout_months_spin = SpinBox.new()
	_tryout_months_spin.min_value = 1
	_tryout_months_spin.max_value = 6
	_tryout_months_spin.value = 3
	_tryout_months_spin.prefix = "Meses: "
	_tryout_months_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tryout_months_spin.custom_minimum_size.y = 40
	_tryout_months_spin.value_changed.connect(func(_v: float): _update_tryout_cost_preview())
	params.add_child(_tryout_months_spin)

	_tryout_cost_lbl = Label.new()
	b1.add_child(_tryout_cost_lbl)
	_update_tryout_cost_preview()

	var start_btn := Button.new()
	start_btn.text = "Iniciar Tryout"
	start_btn.custom_minimum_size.y = 42
	start_btn.pressed.connect(_on_start_tryout_pressed)
	b1.add_child(start_btn)

	_tryout_active_list = ItemList.new()
	_tryout_active_list.custom_minimum_size = Vector2(200, 90)
	b1.add_child(_tryout_active_list)

	var p2 := PanelContainer.new()
	vbox.add_child(p2)
	var b2 := VBoxContainer.new()
	b2.add_theme_constant_override("separation", 8)
	p2.add_child(b2)
	var t2 := Label.new()
	t2.text = "Prospectos en Evaluación"
	t2.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	b2.add_child(t2)

	_prospects_list = ItemList.new()
	_prospects_list.custom_minimum_size = Vector2(200, 150)
	b2.add_child(_prospects_list)

	_hire_brand_opt = OptionButton.new()
	_hire_brand_opt.custom_minimum_size.y = 40
	b2.add_child(_hire_brand_opt)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	b2.add_child(act_row)
	var hire_btn := Button.new()
	hire_btn.text = "Contratar al Elenco (Lowcard)"
	hire_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hire_btn.custom_minimum_size.y = 42
	hire_btn.pressed.connect(_on_hire_prospect_pressed)
	act_row.add_child(hire_btn)

	var rel_btn := Button.new()
	rel_btn.text = "Liberar (Agente Libre)"
	rel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rel_btn.custom_minimum_size.y = 42
	rel_btn.pressed.connect(_on_release_prospect_pressed)
	act_row.add_child(rel_btn)


func _build_staff_office_tab() -> void:
	var scroll := _make_tab_scroll("Staff y Oficina del Booker")
	var vbox := _make_tab_vbox(scroll)

	var p1 := PanelContainer.new()
	vbox.add_child(p1)
	var b1 := VBoxContainer.new()
	b1.add_theme_constant_override("separation", 8)
	p1.add_child(b1)
	var t1 := Label.new()
	t1.text = "Staff Contratado y Bolsa de Candidatos"
	t1.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	b1.add_child(t1)

	_staff_list = ItemList.new()
	_staff_list.custom_minimum_size = Vector2(200, 110)
	b1.add_child(_staff_list)

	var fire_btn := Button.new()
	fire_btn.text = "Despedir Staff Seleccionado"
	fire_btn.custom_minimum_size.y = 40
	fire_btn.pressed.connect(_on_fire_staff_pressed)
	b1.add_child(fire_btn)

	_candidates_list = ItemList.new()
	_candidates_list.custom_minimum_size = Vector2(200, 130)
	b1.add_child(_candidates_list)

	var hire_staff_btn := Button.new()
	hire_staff_btn.text = "Contratar Candidato de Staff"
	hire_staff_btn.custom_minimum_size.y = 42
	hire_staff_btn.pressed.connect(_on_hire_staff_pressed)
	b1.add_child(hire_staff_btn)

	var p2 := PanelContainer.new()
	vbox.add_child(p2)
	var b2 := VBoxContainer.new()
	b2.add_theme_constant_override("separation", 8)
	p2.add_child(b2)
	var t2 := Label.new()
	t2.text = "Oficina del Booker — Rivalidades y Delegación"
	t2.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	b2.add_child(t2)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	b2.add_child(grid)

	_riv_brand_opt = _make_grid_opt(grid, "Marca")
	_riv_title_opt = _make_grid_opt(grid, "Título en juego (opcional)")
	_riv_a_opt = _make_grid_opt(grid, "Luchador A")
	_riv_b_opt = _make_grid_opt(grid, "Luchador B")
	_riv_booker_opt = _make_grid_opt(grid, "Encargado (Booker)")

	var wbox := VBoxContainer.new()
	var wlbl := Label.new()
	wlbl.text = "Duración (semanas)"
	wbox.add_child(wlbl)
	_riv_weeks_spin = SpinBox.new()
	_riv_weeks_spin.min_value = 3
	_riv_weeks_spin.max_value = 16
	_riv_weeks_spin.value = 6
	_riv_weeks_spin.custom_minimum_size.y = 40
	wbox.add_child(_riv_weeks_spin)
	grid.add_child(wbox)

	var add_riv_btn := Button.new()
	add_riv_btn.text = "Iniciar Rivalidad"
	add_riv_btn.custom_minimum_size.y = 42
	add_riv_btn.pressed.connect(_on_create_rivalry_pressed)
	b2.add_child(add_riv_btn)

	_rivalries_list = ItemList.new()
	_rivalries_list.custom_minimum_size = Vector2(200, 120)
	b2.add_child(_rivalries_list)

	var del_row := HBoxContainer.new()
	del_row.add_theme_constant_override("separation", 8)
	b2.add_child(del_row)
	_reassign_booker_opt = OptionButton.new()
	_reassign_booker_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reassign_booker_opt.custom_minimum_size.y = 40
	del_row.add_child(_reassign_booker_opt)

	var reassign_btn := Button.new()
	reassign_btn.text = "Delegar Rivalidad Seleccionada"
	reassign_btn.custom_minimum_size.y = 40
	reassign_btn.pressed.connect(_on_reassign_rivalry_pressed)
	del_row.add_child(reassign_btn)


func _refresh_finances(db: Node, comp: Dictionary) -> void:
	var gym_status: String = str(comp.get("gym_status", "RENTED"))
	var gym_buy_cost: int = EconomyManager.get_gym_purchase_cost(comp)
	var venue: Dictionary = EconomyManager.get_tier_venue(str(comp.get("tier", "LOCAL")))
	var staff_cost_rows: Array = db.query("SELECT COALESCE(SUM(salary),0) AS s FROM staff WHERE company_id = ?;", [_company_id])
	var staff_weekly: int = int(staff_cost_rows[0]["s"]) if not staff_cost_rows.is_empty() else 0

	var gym_txt := "PROPIO (sin renta)" if gym_status == "OWNED" else "RENTADO ($%d cada 4 semanas | Compra: $%d)" % [int(comp["gym_monthly_cost"]), gym_buy_cost]
	_fin_summary.text = (
		"Recinto actual (%s): aforo %d | boleto $%d\n"
		+ "Gimnasio: %s\n"
		+ "Nómina semanal fija de Staff: $%d | Elenco activo: %d luchadores"
	) % [str(venue["label"]), int(venue["capacity"]), int(venue["ticket_price"]), gym_txt, staff_weekly, _cached_wrestlers.size()]

	_buy_gym_btn.disabled = (gym_status == "OWNED") or (int(comp["budget"]) < gym_buy_cost)
	_buy_gym_btn.text = "Gimnasio Propio Adquirido" if gym_status == "OWNED" else "Comprar Gimnasio Propio ($%d)" % gym_buy_cost

	_lawsuits_list.clear()
	_cached_lawsuits = db.query("SELECT * FROM lawsuits WHERE company_id = ? AND status = 'OPEN' ORDER BY id DESC;", [_company_id])
	for law in _cached_lawsuits:
		_lawsuits_list.add_item("%s | Indemnización: $%d | Honorarios/sem: $%d" % [
			str(law["reason"]), int(law["settlement_cost"]), int(law["legal_fees_per_week"])
		])


func _refresh_brands_tab(db: Node) -> void:
	_title_brand_opt.clear()
	for i in range(_cached_brands.size()):
		var b: Dictionary = _cached_brands[i]
		_title_brand_opt.add_item("%s (%s)" % [str(b["name"]), str(b["show_day"])])
		_title_brand_opt.set_item_metadata(i, int(b["id"]))

	_titles_list.clear()
	for t in _cached_titles:
		var holder := str(t["holder_name"]) if t.get("holder_name") != null else "Vacante"
		_titles_list.add_item("[%s] %s (%s) — Campeón: %s" % [str(t["tier"]), str(t["name"]), str(t["brand_name"]), holder])

	_nm_wrestler_opt.clear()
	for i in range(_cached_wrestlers.size()):
		var w: Dictionary = _cached_wrestlers[i]
		_nm_wrestler_opt.add_item(str(w["gimmick_name"]))
		_nm_wrestler_opt.set_item_metadata(i, int(w["id"]))
	_load_nm_checkboxes(db)


func _load_nm_checkboxes(db_override: Node = null) -> void:
	for child in _nm_checks_box.get_children():
		child.queue_free()
	_nm_brand_checks.clear()
	if _nm_wrestler_opt.item_count == 0:
		return
	var db := db_override if db_override != null else _get_db()
	if db == null:
		return
	var w_id: int = int(_nm_wrestler_opt.get_item_metadata(_nm_wrestler_opt.selected))
	var assigned: Array = db.get_wrestler_brand_ids(w_id)
	for b in _cached_brands:
		var b_id: int = int(b["id"])
		var cb := CheckBox.new()
		cb.text = "%s (%s)%s" % [str(b["name"]), str(b["show_day"]), " [Filial]" if int(b["is_developmental"]) == 1 else ""]
		cb.button_pressed = assigned.has(b_id)
		_nm_checks_box.add_child(cb)
		_nm_brand_checks[b_id] = cb


func _refresh_market_tab(db: Node) -> void:
	_market_brand_opt.clear()
	for i in range(_cached_brands.size()):
		_market_brand_opt.add_item(str(_cached_brands[i]["name"]))
		_market_brand_opt.set_item_metadata(i, int(_cached_brands[i]["id"]))

	_market_list.clear()
	_cached_market = BrandManager.get_market_wrestlers(db, _company_id)
	for w in _cached_market:
		var origin := "Agente Libre" if bool(w.get("is_free_agent", true)) else "En: %s [ROBO]" % str(w["current_company_name"])
		_market_list.add_item("%s (%s) | Pop %d | Salario $%d | %s" % [
			str(w["gimmick_name"]), str(w["country"]), int(w["popularity"]), int(w["salary"]), origin
		])


func _refresh_tryouts_tab(db: Node) -> void:
	_tryout_brand_opt.clear()
	_hire_brand_opt.clear()
	for i in range(_cached_brands.size()):
		var b: Dictionary = _cached_brands[i]
		var lbl := str(b["name"]) + (" [Filial]" if int(b["is_developmental"]) == 1 else "")
		_tryout_brand_opt.add_item(lbl)
		_tryout_brand_opt.set_item_metadata(i, int(b["id"]))
		_hire_brand_opt.add_item(str(b["name"]))
		_hire_brand_opt.set_item_metadata(i, int(b["id"]))
	# Seleccionar filial por defecto si existe
	for i in range(_cached_brands.size()):
		if int(_cached_brands[i]["is_developmental"]) == 1:
			_tryout_brand_opt.select(i)
			break

	_tryout_active_list.clear()
	for t in TryoutManager.get_active_tryouts(db, _company_id):
		_tryout_active_list.add_item("Tryout #%d (%s): %d prospectos | %d sem. restantes" % [
			int(t["id"]), str(t["brand_name"]), int(t["prospect_count"]), int(t["weeks_remaining"])
		])

	_prospects_list.clear()
	_cached_prospects = TryoutManager.get_company_prospects(db, _company_id)
	for p in _cached_prospects:
		var regen_tag := " [REGEN]" if int(p.get("is_regen", 0)) == 1 else ""
		_prospects_list.add_item("%s%s (%s) | FUE %d VEL %d IN-RING %d" % [
			str(p["gimmick_name"]), regen_tag, str(p["brand_name"]),
			int(p["strength"]), int(p["speed"]), int(p["in_ring"])
		])


func _refresh_staff_office_tab(db: Node, comp: Dictionary) -> void:
	_staff_list.clear()
	for s in _cached_staff:
		_staff_list.add_item("[%s] %s — Nivel %d/20 | $%d/sem" % [
			StaffOffice.get_role_label(str(s["role"])), str(s["name"]), int(s["skill_level"]), int(s["salary"])
		])

	if _cached_candidates.is_empty():
		_cached_candidates = StaffOffice.generate_staff_candidates(str(comp["country"]), 8)
	_candidates_list.clear()
	for c in _cached_candidates:
		_candidates_list.add_item("[%s] %s — Nivel %d/20 | $%d/sem" % [
			str(c["role_label"]), str(c["name"]), int(c["skill_level"]), int(c["salary"])
		])

	_riv_brand_opt.clear()
	for i in range(_cached_brands.size()):
		_riv_brand_opt.add_item(str(_cached_brands[i]["name"]))
		_riv_brand_opt.set_item_metadata(i, int(_cached_brands[i]["id"]))

	_riv_title_opt.clear()
	_riv_title_opt.add_item("Sin título en juego")
	_riv_title_opt.set_item_metadata(0, -1)
	for i in range(_cached_titles.size()):
		_riv_title_opt.add_item(str(_cached_titles[i]["name"]))
		_riv_title_opt.set_item_metadata(i + 1, int(_cached_titles[i]["id"]))

	_riv_a_opt.clear()
	_riv_b_opt.clear()
	for i in range(_cached_wrestlers.size()):
		var w: Dictionary = _cached_wrestlers[i]
		_riv_a_opt.add_item(str(w["gimmick_name"]))
		_riv_a_opt.set_item_metadata(i, int(w["id"]))
		_riv_b_opt.add_item(str(w["gimmick_name"]))
		_riv_b_opt.set_item_metadata(i, int(w["id"]))
	if _riv_b_opt.item_count > 1:
		_riv_b_opt.select(1)

	_riv_booker_opt.clear()
	_reassign_booker_opt.clear()
	_riv_booker_opt.add_item("Jugador (Control manual)")
	_riv_booker_opt.set_item_metadata(0, -1)
	_reassign_booker_opt.add_item("Jugador (Control manual)")
	_reassign_booker_opt.set_item_metadata(0, -1)
	var b_idx := 1
	for s in _cached_staff:
		if str(s["role"]) == "BOOKER":
			var txt := "Booker: %s (Nv.%d)" % [str(s["name"]), int(s["skill_level"])]
			_riv_booker_opt.add_item(txt)
			_riv_booker_opt.set_item_metadata(b_idx, int(s["id"]))
			_reassign_booker_opt.add_item(txt)
			_reassign_booker_opt.set_item_metadata(b_idx, int(s["id"]))
			b_idx += 1

	_rivalries_list.clear()
	_cached_rivalries = StaffOffice.get_active_rivalries(db, _company_id)
	for r in _cached_rivalries:
		var owner := str(r["booker_name"]) if r.get("booker_name") != null else "Jugador"
		var t_str := " | Título: %s" % str(r["title_name"]) if r.get("title_name") != null else ""
		_rivalries_list.add_item("%s vs %s (%s)%s | Heat %d | %d/%d sem | Booker: %s" % [
			str(r["name_a"]), str(r["name_b"]), str(r["brand_name"]), t_str,
			int(r["heat"]), int(r["weeks_elapsed"]), int(r["duration_weeks"]), owner
		])


func _on_buy_gym_pressed() -> void:
	var db := _get_db()
	var res: Dictionary = EconomyManager.buy_gym(db, _company_id)
	if res.get("ok", false):
		_set_msg("¡Gimnasio propio adquirido por $%d!" % int(res["cost"]), false)
		data_changed.emit()
	else:
		_set_msg(str(res.get("reason", "Error")), true)


func _on_settle_lawsuit_pressed() -> void:
	var sel := _lawsuits_list.get_selected_items()
	if sel.is_empty():
		_set_msg("Selecciona una demanda para liquidar.", true)
		return
	var law: Dictionary = _cached_lawsuits[sel[0]]
	var res: Dictionary = EconomyManager.settle_lawsuit(_get_db(), int(law["id"]))
	if res.get("ok", false):
		_set_msg("Demanda cerrada mediante indemnización ($%d)." % int(res["cost"]), false)
		data_changed.emit()
	else:
		_set_msg(str(res.get("reason", "Error")), true)


func _on_create_brand_pressed() -> void:
	var b_name := _new_brand_name.text.strip_edges()
	if b_name.is_empty():
		_set_msg("Escribe el nombre de la nueva marca.", true)
		return
	var day := _new_brand_day.get_item_text(_new_brand_day.selected)
	var b_id := BrandManager.create_brand(_get_db(), _company_id, b_name, day, _new_brand_dev.button_pressed)
	if b_id > 0:
		_new_brand_name.text = ""
		_set_msg("Marca '%s' creada." % b_name, false)
		data_changed.emit()
	else:
		_set_msg("No se pudo crear la marca.", true)


func _on_create_title_pressed() -> void:
	if _title_brand_opt.item_count == 0:
		return
	var t_name := _new_title_name.text.strip_edges()
	if t_name.is_empty():
		_set_msg("Escribe el nombre del título.", true)
		return
	var b_id := int(_title_brand_opt.get_item_metadata(_title_brand_opt.selected))
	var tier_code: String = GameCatalog.TITLE_TIERS[_new_title_tier.selected]["code"]
	var t_id := BrandManager.create_title(_get_db(), b_id, t_name, tier_code)
	if t_id > 0:
		_new_title_name.text = ""
		_set_msg("Título '%s' (%s) creado." % [t_name, tier_code], false)
		data_changed.emit()


func _on_save_nm_pressed() -> void:
	if _nm_wrestler_opt.item_count == 0:
		return
	var w_id := int(_nm_wrestler_opt.get_item_metadata(_nm_wrestler_opt.selected))
	var chosen: Array = []
	for b_id in _nm_brand_checks.keys():
		var cb: CheckBox = _nm_brand_checks[b_id]
		if cb.button_pressed:
			chosen.append(int(b_id))
	if BrandManager.set_wrestler_brands(_get_db(), w_id, chosen):
		_set_msg("Marcas actualizadas para el luchador (%d marcas activas)." % chosen.size(), false)
		data_changed.emit()


func _on_market_selected(idx: int) -> void:
	if idx < 0 or idx >= _cached_market.size():
		return
	var w: Dictionary = _cached_market[idx]
	if bool(w.get("is_free_agent", true)):
		_market_info.text = "Agente Libre: fichaje directo sin prima. Salario por lucha: $%d." % int(w["salary"])
	else:
		var est: Dictionary = EconomyManager.estimate_poach_cost(w)
		_market_info.text = "Robo contractual a %s: Prima $%d | Nuevo salario $%d | Riesgo demanda: %d%% (Indemnización $%d)." % [
			str(w["current_company_name"]), int(est["signing_bonus"]), int(est["new_salary"]),
			int(round(float(est["lawsuit_chance"]) * 100.0)), int(est["settlement_cost"])
		]


func _on_sign_market_pressed() -> void:
	var sel := _market_list.get_selected_items()
	if sel.is_empty() or _market_brand_opt.item_count == 0:
		_set_msg("Selecciona un luchador y una marca destino.", true)
		return
	var w: Dictionary = _cached_market[sel[0]]
	var target_brand_id := int(_market_brand_opt.get_item_metadata(_market_brand_opt.selected))
	var res: Dictionary = EconomyManager.sign_or_poach_wrestler(_get_db(), _company_id, target_brand_id, int(w["id"]))
	if res.get("ok", false):
		var extra := ""
		if int(res.get("lawsuit_id", -1)) > 0:
			extra = " ¡Atención: la empresa rival interpuso una demanda!"
		_set_msg("Fichaje completado (%s).%s" % [str(w["gimmick_name"]), extra], false)
		data_changed.emit()
	else:
		_set_msg(str(res.get("reason", "Error en fichaje")), true)


func _update_tryout_cost_preview() -> void:
	if _tryout_cost_lbl == null:
		return
	var cost := TryoutManager.calculate_tryout_cost(int(_tryout_count_spin.value), int(_tryout_months_spin.value))
	_tryout_cost_lbl.text = "Costo total del Tryout: $%d (%d semanas)" % [cost, int(_tryout_months_spin.value) * 4]


func _on_start_tryout_pressed() -> void:
	if _tryout_brand_opt.item_count == 0:
		return
	var b_id := int(_tryout_brand_opt.get_item_metadata(_tryout_brand_opt.selected))
	var res: Dictionary = TryoutManager.start_tryout(
		_get_db(), _company_id, b_id, int(_tryout_count_spin.value), int(_tryout_months_spin.value)
	)
	if res.get("ok", false):
		_set_msg("Tryout iniciado con %d prospectos ($%d)." % [int(_tryout_count_spin.value), int(res["cost"])], false)
		data_changed.emit()
	else:
		_set_msg(str(res.get("reason", "Error al iniciar tryout")), true)


func _on_hire_prospect_pressed() -> void:
	var sel := _prospects_list.get_selected_items()
	if sel.is_empty() or _hire_brand_opt.item_count == 0:
		_set_msg("Selecciona un prospecto y marca destino.", true)
		return
	var p: Dictionary = _cached_prospects[sel[0]]
	var b_id := int(_hire_brand_opt.get_item_metadata(_hire_brand_opt.selected))
	if TryoutManager.hire_prospect(_get_db(), int(p["id"]), b_id, "LOWCARD", 200):
		_set_msg("Prospecto '%s' contratado al elenco principal." % str(p["gimmick_name"]), false)
		data_changed.emit()


func _on_release_prospect_pressed() -> void:
	var sel := _prospects_list.get_selected_items()
	if sel.is_empty():
		return
	var p: Dictionary = _cached_prospects[sel[0]]
	if TryoutManager.release_prospect(_get_db(), int(p["id"])):
		_set_msg("Prospecto '%s' liberado al mercado." % str(p["gimmick_name"]), false)
		data_changed.emit()


func _on_hire_staff_pressed() -> void:
	var sel := _candidates_list.get_selected_items()
	if sel.is_empty():
		_set_msg("Selecciona un candidato de staff.", true)
		return
	var c: Dictionary = _cached_candidates[sel[0]]
	var s_id := StaffOffice.hire_staff(_get_db(), _company_id, str(c["name"]), str(c["role"]), int(c["skill_level"]), int(c["salary"]))
	if s_id > 0:
		_cached_candidates.remove_at(sel[0])
		_set_msg("Staff '%s' (%s) contratado." % [str(c["name"]), str(c["role_label"])], false)
		data_changed.emit()


func _on_fire_staff_pressed() -> void:
	var sel := _staff_list.get_selected_items()
	if sel.is_empty():
		return
	var s: Dictionary = _cached_staff[sel[0]]
	if StaffOffice.fire_staff(_get_db(), int(s["id"])):
		_set_msg("Staff '%s' despedido." % str(s["name"]), false)
		data_changed.emit()


func _on_create_rivalry_pressed() -> void:
	if _riv_brand_opt.item_count == 0 or _riv_a_opt.item_count < 2:
		_set_msg("Se necesitan al menos 2 luchadores para crear una rivalidad.", true)
		return
	var b_id := int(_riv_brand_opt.get_item_metadata(_riv_brand_opt.selected))
	var a_id := int(_riv_a_opt.get_item_metadata(_riv_a_opt.selected))
	var b_w_id := int(_riv_b_opt.get_item_metadata(_riv_b_opt.selected))
	var t_id := int(_riv_title_opt.get_item_metadata(_riv_title_opt.selected))
	var booker_id := int(_riv_booker_opt.get_item_metadata(_riv_booker_opt.selected))
	var r_id := StaffOffice.create_rivalry(_get_db(), b_id, a_id, b_w_id, int(_riv_weeks_spin.value), t_id, booker_id)
	if r_id > 0:
		_set_msg("Rivalidad creada (ID #%d)." % r_id, false)
		data_changed.emit()
	else:
		_set_msg("Elige dos luchadores distintos para la rivalidad.", true)


func _on_reassign_rivalry_pressed() -> void:
	var sel := _rivalries_list.get_selected_items()
	if sel.is_empty():
		return
	var r: Dictionary = _cached_rivalries[sel[0]]
	var booker_id := int(_reassign_booker_opt.get_item_metadata(_reassign_booker_opt.selected))
	if StaffOffice.assign_booker_to_rivalry(_get_db(), int(r["id"]), booker_id):
		_set_msg("Rivalidad delegada correctamente.", false)
		data_changed.emit()


func _make_tab_scroll(tab_title: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_sub_tabs.add_child(scroll)
	return scroll


func _make_tab_vbox(scroll: ScrollContainer) -> VBoxContainer:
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
	return vbox


func _make_grid_opt(grid: GridContainer, lbl_txt: String) -> OptionButton:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lbl := Label.new()
	lbl.text = lbl_txt
	lbl.add_theme_font_size_override("font_size", 13)
	box.add_child(lbl)
	var opt := OptionButton.new()
	opt.custom_minimum_size.y = 40
	box.add_child(opt)
	grid.add_child(box)
	return opt


func _set_msg(msg: String, is_err: bool) -> void:
	_msg_label.text = msg
	_msg_label.visible = not msg.is_empty()
	_msg_label.add_theme_color_override("font_color", UITheme.COL_DANGER if is_err else UITheme.COL_SUCCESS)


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")
