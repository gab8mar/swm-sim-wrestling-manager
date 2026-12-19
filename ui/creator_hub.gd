extends Control
## Hub del Creador estilo SvR 2011: 4 tarjetas principales -> editores limpios dedicados.

const COMPANY_CREATOR_SCENE := preload("res://ui/CompanyCreator.tscn")
const WRESTLER_CREATOR_SCENE := preload("res://ui/WrestlerCreator.tscn")

var _title_lbl: Label
var _back_hub_btn: Button
var _cards_grid: GridContainer
var _cards_scroll: ScrollContainer
var _editor_host: Control

var _wrestler_creator: WrestlerCreator
var _company_creator: CompanyCreator
var _brand_panel: Control
var _title_panel: Control

var _brand_comp_opt: OptionButton
var _brand_name_in: LineEdit
var _brand_day_opt: OptionButton
var _brand_cat_opt: OptionButton
var _title_brand_opt: OptionButton
var _title_name_in: LineEdit
var _title_tier_opt: OptionButton
var _status_lbl: Label


func _ready() -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	theme = UITheme.build_theme(int(sm.font_size) if sm != null else 16)
	var db := _get_db()
	if db != null:
		SaveManager.ensure_master_ready(db)
	_build_ui()
	resized.connect(_update_grid_cols)
	_update_grid_cols()
	_refresh_lists()
	_show_hub_cards()


func _update_grid_cols() -> void:
	if _cards_grid != null:
		_cards_grid.columns = 1 if size.x < 780.0 else 2


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	add_child(m)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	m.add_child(root)

	# Barra superior estilo SvR 2011
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)

	var menu_btn := Button.new()
	menu_btn.text = "← Menú Principal"
	UITheme.apply_surface_button(menu_btn)
	menu_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://ui/MainMenu.tscn"))
	top.add_child(menu_btn)

	_back_hub_btn = Button.new()
	_back_hub_btn.text = "← Volver al Creador"
	UITheme.apply_surface_button(_back_hub_btn)
	_back_hub_btn.visible = false
	_back_hub_btn.pressed.connect(_show_hub_cards)
	top.add_child(_back_hub_btn)

	_title_lbl = Label.new()
	_title_lbl.text = "MODO CREADOR — UNIVERSO SWM"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	top.add_child(_title_lbl)

	var bar := ColorRect.new()
	bar.color = UITheme.COL_ACCENT
	bar.custom_minimum_size = Vector2(0, 3)
	root.add_child(bar)

	_status_lbl = Label.new()
	_status_lbl.visible = false
	root.add_child(_status_lbl)

	# Vista 1: 4 Tarjetas grandes del Creador
	_cards_scroll = ScrollContainer.new()
	_cards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_cards_scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_scroll.add_child(center)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.add_theme_constant_override("h_separation", 18)
	_cards_grid.add_theme_constant_override("v_separation", 18)
	center.add_child(_cards_grid)

	_cards_grid.add_child(_make_hub_card(
		"CREAR SUPERESTRELLA",
		"Editor 2D de 2 columnas con 5 pestañas (Identidad, Físico, Atuendo/Máscara, Atributos, Moveset) y vista previa en vivo.",
		func(): _open_editor("wrestler", "CREAR SUPERESTRELLA")
	))
	_cards_grid.add_child(_make_hub_card(
		"CREAR EMPRESA",
		"Funda una nueva promotora en Chile, Argentina, México, EE. UU., Europa, Japón o Mundial en cualquier nivel (1★-5★).",
		func(): _open_editor("company", "CREAR EMPRESA")
	))
	_cards_grid.add_child(_make_hub_card(
		"CREAR CAMPEONATO",
		"Añade títulos Mundiales, Midcard o Lowcard a cualquier marca existente.",
		func(): _open_editor("title", "CREAR CAMPEONATO")
	))
	_cards_grid.add_child(_make_hub_card(
		"CREAR MARCA / SHOW",
		"Configura un nuevo show semanal o marca filial dentro de una empresa.",
		func(): _open_editor("brand", "CREAR MARCA")
	))

	# Vista 2: Contenedor de editores
	_editor_host = Control.new()
	_editor_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_editor_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_editor_host.visible = false
	root.add_child(_editor_host)

	_wrestler_creator = WRESTLER_CREATOR_SCENE.instantiate()
	_wrestler_creator.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wrestler_creator.wrestler_created.connect(func(_id: int): _refresh_lists())
	_editor_host.add_child(_wrestler_creator)

	_company_creator = COMPANY_CREATOR_SCENE.instantiate()
	_company_creator.set_anchors_preset(Control.PRESET_FULL_RECT)
	_company_creator.company_created.connect(func(_id: int): _refresh_lists())
	_editor_host.add_child(_company_creator)

	_brand_panel = _build_brand_panel()
	_editor_host.add_child(_brand_panel)

	_title_panel = _build_title_panel()
	_editor_host.add_child(_title_panel)


func _make_hub_card(card_title: String, desc: String, on_click: Callable) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(360, 185)
	p.add_theme_stylebox_override("panel", UITheme.make_panel_box(UITheme.COL_PANEL, UITheme.COL_ACCENT, 8, 18))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)

	var t := Label.new()
	t.text = card_title
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	v.add_child(t)

	var d := Label.new()
	d.text = desc
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.add_theme_color_override("font_color", UITheme.COL_TEXT)
	v.add_child(d)

	var btn := Button.new()
	btn.text = "ABRIR EDITOR"
	UITheme.apply_accent_button(btn)
	btn.pressed.connect(on_click)
	v.add_child(btn)
	return p


func _show_hub_cards() -> void:
	_title_lbl.text = "MODO CREADOR — UNIVERSO SWM"
	_back_hub_btn.visible = false
	_cards_scroll.visible = true
	_editor_host.visible = false


func _open_editor(which: String, header_title: String) -> void:
	_title_lbl.text = header_title
	_back_hub_btn.visible = true
	_cards_scroll.visible = false
	_editor_host.visible = true
	_wrestler_creator.visible = (which == "wrestler")
	_company_creator.visible = (which == "company")
	_brand_panel.visible = (which == "brand")
	_title_panel.visible = (which == "title")
	_refresh_lists()


func _build_brand_panel() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(500, 0)
	center.add_child(p)
	var b1 := VBoxContainer.new()
	b1.add_theme_constant_override("separation", 10)
	p.add_child(b1)

	var l1 := Label.new()
	l1.text = "Crear Nueva Marca / Show"
	l1.add_theme_font_size_override("font_size", 18)
	l1.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	b1.add_child(l1)

	_brand_comp_opt = OptionButton.new()
	_brand_comp_opt.custom_minimum_size.y = 48
	b1.add_child(_brand_comp_opt)
	_brand_name_in = LineEdit.new()
	_brand_name_in.placeholder_text = "Nombre de la marca"
	_brand_name_in.custom_minimum_size.y = 48
	b1.add_child(_brand_name_in)
	_brand_day_opt = OptionButton.new()
	_brand_day_opt.custom_minimum_size.y = 48
	for d in GameCatalog.SHOW_DAYS:
		_brand_day_opt.add_item(d)
	b1.add_child(_brand_day_opt)
	_brand_cat_opt = OptionButton.new()
	_brand_cat_opt.custom_minimum_size.y = 48
	for c in GameCatalog.SHOW_CATEGORIES:
		_brand_cat_opt.add_item(c["label"])
	b1.add_child(_brand_cat_opt)

	var btn_b := Button.new()
	btn_b.text = "GUARDAR MARCA"
	UITheme.apply_accent_button(btn_b)
	btn_b.pressed.connect(_on_save_brand)
	b1.add_child(btn_b)
	return center


func _build_title_panel() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(500, 0)
	center.add_child(p)
	var b2 := VBoxContainer.new()
	b2.add_theme_constant_override("separation", 10)
	p.add_child(b2)

	var l2 := Label.new()
	l2.text = "Crear Nuevo Campeonato"
	l2.add_theme_font_size_override("font_size", 18)
	l2.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	b2.add_child(l2)

	_title_brand_opt = OptionButton.new()
	_title_brand_opt.custom_minimum_size.y = 48
	b2.add_child(_title_brand_opt)
	_title_name_in = LineEdit.new()
	_title_name_in.placeholder_text = "Nombre del campeonato"
	_title_name_in.custom_minimum_size.y = 48
	b2.add_child(_title_name_in)
	_title_tier_opt = OptionButton.new()
	_title_tier_opt.custom_minimum_size.y = 48
	for tt in GameCatalog.TITLE_TIERS:
		_title_tier_opt.add_item(tt["label"])
	b2.add_child(_title_tier_opt)

	var btn_t := Button.new()
	btn_t.text = "GUARDAR CAMPEONATO"
	UITheme.apply_accent_button(btn_t)
	btn_t.pressed.connect(_on_save_title)
	b2.add_child(btn_t)
	return center


func _refresh_lists() -> void:
	var db := _get_db()
	if db == null or not db.is_open():
		return
	if _wrestler_creator != null:
		_wrestler_creator.refresh_brands()

	_brand_comp_opt.clear()
	var comps: Array = db.get_all("companies", "id ASC")
	for i in range(comps.size()):
		_brand_comp_opt.add_item(str(comps[i]["name"]))
		_brand_comp_opt.set_item_metadata(i, int(comps[i]["id"]))

	_title_brand_opt.clear()
	var brands: Array = db.get_brands_with_company()
	for i in range(brands.size()):
		_title_brand_opt.add_item("%s — %s" % [str(brands[i]["company_name"]), str(brands[i]["name"])])
		_title_brand_opt.set_item_metadata(i, int(brands[i]["id"]))


func _on_save_brand() -> void:
	if _brand_comp_opt.item_count == 0:
		return
	var comp_id := int(_brand_comp_opt.get_item_metadata(_brand_comp_opt.selected))
	var b_name := _brand_name_in.text.strip_edges()
	if b_name.is_empty():
		return
	var day := _brand_day_opt.get_item_text(_brand_day_opt.selected)
	var cat: String = GameCatalog.SHOW_CATEGORIES[_brand_cat_opt.selected]["code"]
	if BrandManager.create_brand(_get_db(), comp_id, b_name, day, cat == "DEVELOPMENTAL", cat) > 0:
		_brand_name_in.text = ""
		_status_lbl.text = "Marca '%s' guardada en el universo maestro." % b_name
		_status_lbl.add_theme_color_override("font_color", UITheme.COL_SUCCESS)
		_status_lbl.visible = true
		_refresh_lists()


func _on_save_title() -> void:
	if _title_brand_opt.item_count == 0:
		return
	var b_id := int(_title_brand_opt.get_item_metadata(_title_brand_opt.selected))
	var t_name := _title_name_in.text.strip_edges()
	if t_name.is_empty():
		return
	var tier: String = GameCatalog.TITLE_TIERS[_title_tier_opt.selected]["code"]
	if BrandManager.create_title(_get_db(), b_id, t_name, tier) > 0:
		_title_name_in.text = ""
		_status_lbl.text = "Campeonato '%s' guardado." % t_name
		_status_lbl.add_theme_color_override("font_color", UITheme.COL_SUCCESS)
		_status_lbl.visible = true


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")
