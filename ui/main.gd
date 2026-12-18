extends Control
## Pantalla principal de SWM (Fase 1): Explorador del Universo, Modo Creación y Exportación JSON.

const COMPANY_CREATOR_SCENE := preload("res://ui/CompanyCreator.tscn")
const WRESTLER_CREATOR_SCENE := preload("res://ui/WrestlerCreator.tscn")
const MANAGEMENT_VIEW_SCENE := preload("res://ui/ManagementView.tscn")
const SHOW_ASSISTANT_SCENE := preload("res://ui/ShowAndAssistantView.tscn")

var _stats_label: Label
var _status_banner: Label
var _tabs: TabContainer

# Pestaña Universo
var _universe_split: BoxContainer
var _companies_list: ItemList
var _country_filter: OptionButton
var _search_input: LineEdit
var _wrestlers_list: ItemList
var _detail_doll: PaperDollView
var _detail_name: Label
var _detail_meta: Label
var _detail_stats: Label

var _company_creator: CompanyCreator
var _wrestler_creator: WrestlerCreator
var _management_view: ManagementView
var _show_view: ShowAndAssistantView

var _cached_companies: Array = []
var _cached_wrestlers: Array = []


func _ready() -> void:
	theme = UITheme.build_theme()
	_build_ui()
	resized.connect(_update_responsive_layout)
	_update_responsive_layout()

	var db := _get_db()
	if db == null:
		_set_banner("Error crítico: autoload DBManager no disponible.", true)
		return
	if not db.is_open():
		if not db.open():
			_set_banner("Error crítico al abrir SQLite: %s" % str(db.get_last_error()), true)
			return

	if db.count("companies") == 0:
		var seed_res: Dictionary = SeedGenerator.seed_universe(db, 2026, false)
		if seed_res.get("ok", false):
			_set_banner("Universo base sembrado automáticamente (%d empresas, %d luchadores)." % [
				int(seed_res.get("companies", 0)),
				int(seed_res.get("wrestlers", 0)),
			], false)

	_refresh_all()


func _update_responsive_layout() -> void:
	if _universe_split != null:
		_universe_split.vertical = size.x < 860.0


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(root_vbox)

	# --- Barra superior ---
	var top_panel := PanelContainer.new()
	root_vbox.add_child(top_panel)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	top_panel.add_child(top_bar)

	var brand_lbl := Label.new()
	brand_lbl.text = "SWM — Sim Wrestling Manager"
	brand_lbl.add_theme_font_size_override("font_size", 18)
	brand_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	top_bar.add_child(brand_lbl)

	_stats_label = Label.new()
	_stats_label.text = "Empresas: 0 | Luchadores: 0 | Semana: 1"
	_stats_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
	top_bar.add_child(_stats_label)

	var reseed_btn := Button.new()
	reseed_btn.text = "Regenerar Universo"
	reseed_btn.custom_minimum_size.y = 40
	reseed_btn.pressed.connect(_on_reseed_pressed)
	top_bar.add_child(reseed_btn)

	var export_btn := Button.new()
	export_btn.text = "Exportar Mod JSON"
	export_btn.custom_minimum_size.y = 40
	export_btn.pressed.connect(_on_export_json_pressed)
	top_bar.add_child(export_btn)

	_status_banner = Label.new()
	_status_banner.text = ""
	_status_banner.visible = false
	_status_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vbox.add_child(_status_banner)

	# --- Pestañas ---
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_tabs)

	var universe_tab := Control.new()
	universe_tab.name = "Universo"
	_tabs.add_child(universe_tab)
	_build_universe_tab(universe_tab)

	_management_view = MANAGEMENT_VIEW_SCENE.instantiate()
	_management_view.name = "Gestión"
	_management_view.data_changed.connect(_refresh_all)
	_tabs.add_child(_management_view)

	_show_view = SHOW_ASSISTANT_SCENE.instantiate()
	_show_view.name = "Show y Asistente"
	_show_view.week_advanced.connect(_refresh_all)
	_tabs.add_child(_show_view)

	_company_creator = COMPANY_CREATOR_SCENE.instantiate()
	_company_creator.name = "Crear Empresa"
	_company_creator.company_created.connect(_on_company_created)
	_tabs.add_child(_company_creator)

	_wrestler_creator = WRESTLER_CREATOR_SCENE.instantiate()
	_wrestler_creator.name = "Crear Luchador"
	_wrestler_creator.wrestler_created.connect(_on_wrestler_created)
	_tabs.add_child(_wrestler_creator)


func _build_universe_tab(parent: Control) -> void:
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 8)
	parent.add_child(pad)

	_universe_split = BoxContainer.new()
	_universe_split.add_theme_constant_override("separation", 12)
	pad.add_child(_universe_split)

	# Columna 1: Empresas
	var comp_panel := PanelContainer.new()
	comp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_universe_split.add_child(comp_panel)

	var comp_vbox := VBoxContainer.new()
	comp_vbox.add_theme_constant_override("separation", 8)
	comp_panel.add_child(comp_vbox)

	var comp_title := Label.new()
	comp_title.text = "Empresas del Universo"
	comp_title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	comp_vbox.add_child(comp_title)

	_companies_list = ItemList.new()
	_companies_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_companies_list.custom_minimum_size = Vector2(220, 180)
	_companies_list.item_selected.connect(_on_company_selected)
	comp_vbox.add_child(_companies_list)

	var take_ctrl_btn := Button.new()
	take_ctrl_btn.text = "Tomar control de esta empresa"
	take_ctrl_btn.custom_minimum_size.y = 40
	take_ctrl_btn.pressed.connect(_on_take_control_pressed)
	comp_vbox.add_child(take_ctrl_btn)

	# Columna 2: Luchadores filtrables
	var wr_panel := PanelContainer.new()
	wr_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wr_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_universe_split.add_child(wr_panel)

	var wr_vbox := VBoxContainer.new()
	wr_vbox.add_theme_constant_override("separation", 8)
	wr_panel.add_child(wr_vbox)

	var wr_title := Label.new()
	wr_title.text = "Elenco de Luchadores"
	wr_title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	wr_vbox.add_child(wr_title)

	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	wr_vbox.add_child(filter_row)

	_country_filter = OptionButton.new()
	_country_filter.custom_minimum_size.y = 40
	_country_filter.add_item("Todos los países")
	for c in GameCatalog.COUNTRIES:
		_country_filter.add_item(c)
	_country_filter.item_selected.connect(func(_idx: int): _refresh_wrestlers_list())
	filter_row.add_child(_country_filter)

	_search_input = LineEdit.new()
	_search_input.placeholder_text = "Buscar por nombre o gimmick..."
	_search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_input.custom_minimum_size.y = 40
	_search_input.text_changed.connect(func(_t: String): _refresh_wrestlers_list())
	filter_row.add_child(_search_input)

	_wrestlers_list = ItemList.new()
	_wrestlers_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wrestlers_list.custom_minimum_size = Vector2(240, 180)
	_wrestlers_list.item_selected.connect(_on_wrestler_selected)
	wr_vbox.add_child(_wrestlers_list)

	# Columna 3: Ficha + PaperDollView
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_universe_split.add_child(detail_panel)

	var detail_scroll := ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_panel.add_child(detail_scroll)

	var detail_vbox := VBoxContainer.new()
	detail_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_vbox.add_theme_constant_override("separation", 8)
	detail_scroll.add_child(detail_vbox)

	var detail_title := Label.new()
	detail_title.text = "Ficha del Luchador"
	detail_title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	detail_vbox.add_child(detail_title)

	var doll_box := PanelContainer.new()
	doll_box.custom_minimum_size = Vector2(200, 200)
	doll_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	detail_vbox.add_child(doll_box)

	_detail_doll = PaperDollView.new()
	_detail_doll.custom_minimum_size = Vector2(192, 192)
	doll_box.add_child(_detail_doll)

	_detail_name = Label.new()
	_detail_name.text = "Selecciona un luchador"
	_detail_name.add_theme_font_size_override("font_size", 18)
	_detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_vbox.add_child(_detail_name)

	_detail_meta = Label.new()
	_detail_meta.text = ""
	_detail_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_meta.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
	detail_vbox.add_child(_detail_meta)

	_detail_stats = Label.new()
	_detail_stats.text = ""
	_detail_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_vbox.add_child(_detail_stats)


func _refresh_all() -> void:
	var db := _get_db()
	if db == null or not db.is_open():
		return
	var comp_count: int = db.count("companies")
	var wr_count: int = db.count("wrestlers")
	var week: String = db.get_db_meta("current_week", "1")
	_stats_label.text = "Empresas: %d | Luchadores: %d | Semana: %s" % [comp_count, wr_count, week]

	_refresh_companies_list()
	_refresh_wrestlers_list()
	if _wrestler_creator != null:
		_wrestler_creator.refresh_brands()
	var player_comp: Dictionary = BrandManager.get_player_company(db)
	var player_id: int = int(player_comp.get("id", -1))
	if _management_view != null:
		_management_view.refresh_view(player_id)
	if _show_view != null:
		_show_view.refresh_view(player_id)


func _refresh_companies_list() -> void:
	_companies_list.clear()
	var db := _get_db()
	if db == null:
		return
	_cached_companies = db.get_all("companies", "is_player DESC, prestige DESC, id ASC")
	for c in _cached_companies:
		var player_tag := " [JUGADOR]" if int(c.get("is_player", 0)) == 1 else ""
		var line := "%s%s\n  %s | %s | $%d | Prestigio %d" % [
			str(c["name"]),
			player_tag,
			str(c["country"]),
			GameCatalog.get_tier_label(str(c["tier"])),
			int(c["budget"]),
			int(c["prestige"]),
		]
		_companies_list.add_item(line)


func _refresh_wrestlers_list() -> void:
	_wrestlers_list.clear()
	var where_parts: PackedStringArray = []
	var bindings: Array = []

	if _country_filter.selected > 0:
		var selected_country := _country_filter.get_item_text(_country_filter.selected)
		where_parts.append("country = ?")
		bindings.append(selected_country)

	var search_text := _search_input.text.strip_edges()
	if not search_text.is_empty():
		where_parts.append("(gimmick_name LIKE ? OR real_name LIKE ?)")
		var pattern := "%" + search_text + "%"
		bindings.append(pattern)
		bindings.append(pattern)

	var sql := "SELECT * FROM wrestlers"
	if not where_parts.is_empty():
		sql += " WHERE " + " AND ".join(where_parts)
	sql += " ORDER BY popularity DESC, id ASC;"

	var db := _get_db()
	if db == null:
		return
	_cached_wrestlers = db.query(sql, bindings)
	for w in _cached_wrestlers:
		var label := "%s (%s) — %s | Pop %d" % [
			str(w["gimmick_name"]),
			str(w["country"]),
			GameCatalog.get_status_label(str(w["status"])),
			int(w["popularity"]),
		]
		_wrestlers_list.add_item(label)

	if not _cached_wrestlers.is_empty():
		_wrestlers_list.select(0)
		_on_wrestler_selected(0)


func _on_company_selected(index: int) -> void:
	if index < 0 or index >= _cached_companies.size():
		return
	var comp: Dictionary = _cached_companies[index]
	var db := _get_db()
	if db == null:
		return
	var brands: Array = db.query("SELECT name, show_day, is_developmental FROM brands WHERE company_id = ?;", [int(comp["id"])])
	var b_names: PackedStringArray = []
	for b in brands:
		var dev_txt := " (Filial)" if int(b["is_developmental"]) == 1 else ""
		b_names.append("%s (%s)%s" % [str(b["name"]), str(b["show_day"]), dev_txt])
	_set_banner("%s — Marcas: %s" % [str(comp["name"]), ", ".join(b_names)], false)


func _on_wrestler_selected(index: int) -> void:
	if index < 0 or index >= _cached_wrestlers.size():
		return
	var w: Dictionary = _cached_wrestlers[index]
	var parsed_app = JSON.parse_string(str(w.get("appearance_json", "{}")))
	if typeof(parsed_app) == TYPE_DICTIONARY:
		_detail_doll.set_appearance(parsed_app)
	else:
		_detail_doll.set_appearance(GameCatalog.default_appearance())

	_detail_name.text = str(w["gimmick_name"])
	_detail_meta.text = "%s | %s | %d años (retiro %d)\n%s — %s — %s" % [
		str(w["real_name"]),
		str(w["country"]),
		int(w["age"]),
		int(w["retirement_age"]),
		GameCatalog.get_role_label(str(w["role"])),
		GameCatalog.get_status_label(str(w["status"])),
		str(w["fighting_style"]),
	]

	var db := _get_db()
	var brand_rows: Array = []
	if db != null:
		brand_rows = db.query(
			"SELECT b.name FROM brands b INNER JOIN wrestler_brands wb ON wb.brand_id = b.id WHERE wb.wrestler_id = ?;",
			[int(w["id"])]
		)
	var b_list: PackedStringArray = []
	for b in brand_rows:
		b_list.append(str(b["name"]))
	var brands_str := ", ".join(b_list) if not b_list.is_empty() else "Agente Libre"

	_detail_stats.text = (
		"Marcas: %s\n"
		+ "Pago (%s): $%d | Peso: %d kg\n"
		+ "Popularidad: %d | Moral: %d | Momentum: %d\n"
		+ "Fuerza: %d | Velocidad: %d | Carisma: %d | In-Ring: %d\n"
		+ "Personal: %s\n"
		+ "Remate: %s"
	) % [
		brands_str,
		str(w["contract_type"]),
		int(w["salary"]),
		int(w["weight"]),
		int(w["popularity"]),
		int(w["happiness"]),
		int(w["momentum"]),
		int(w["strength"]),
		int(w["speed"]),
		int(w["charisma"]),
		int(w["in_ring"]),
		str(w["signature_move"]),
		str(w["finisher_move"]),
	]


func _on_take_control_pressed() -> void:
	var sel := _companies_list.get_selected_items()
	if sel.is_empty():
		_set_banner("Selecciona primero una empresa de la lista.", true)
		return
	var comp: Dictionary = _cached_companies[sel[0]]
	if BrandManager.set_player_company(_get_db(), int(comp["id"])):
		_set_banner("Ahora diriges '%s'. Usa las pestañas Gestión y Show y Asistente." % str(comp["name"]), false)
		_refresh_all()


func _on_company_created(_company_id: int) -> void:
	_refresh_all()
	_tabs.current_tab = 0


func _on_wrestler_created(_wrestler_id: int) -> void:
	_refresh_all()
	_tabs.current_tab = 0


func _on_reseed_pressed() -> void:
	var db := _get_db()
	if db == null:
		return
	var res: Dictionary = SeedGenerator.seed_universe(db, Time.get_ticks_msec(), true)
	if res.get("ok", false):
		_set_banner("Universo regenerado (%d empresas, %d luchadores)." % [
			int(res.get("companies", 0)),
			int(res.get("wrestlers", 0)),
		], false)
		_refresh_all()
	else:
		_set_banner("Error al regenerar universo: %s" % str(res.get("reason", "")), true)


func _on_export_json_pressed() -> void:
	var db := _get_db()
	if db == null:
		return
	var out_path := "user://swm_universe_export.json"
	if JsonSerializer.export_universe(db, out_path):
		var global_out := ProjectSettings.globalize_path(out_path)
		_set_banner("Universo exportado a JSON: %s" % global_out, false)
	else:
		_set_banner("No se pudo exportar el JSON del universo.", true)


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")


func _set_banner(msg: String, is_error: bool) -> void:
	_status_banner.text = msg
	_status_banner.visible = not msg.is_empty()
	_status_banner.add_theme_color_override("font_color", UITheme.COL_DANGER if is_error else UITheme.COL_SUCCESS)
