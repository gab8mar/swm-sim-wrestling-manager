extends Control
## Hub separado de Creador (Superestrellas, Empresas, Marcas y Campeonatos) sobre la base maestra.

const COMPANY_CREATOR_SCENE := preload("res://ui/CompanyCreator.tscn")
const WRESTLER_CREATOR_SCENE := preload("res://ui/WrestlerCreator.tscn")

var _tabs: TabContainer
var _wrestler_creator: WrestlerCreator
var _company_creator: CompanyCreator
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
	_refresh_lists()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	add_child(m)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	m.add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)

	var back_btn := Button.new()
	back_btn.text = "← Menú Principal"
	UITheme.apply_surface_button(back_btn)
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://ui/MainMenu.tscn"))
	top.add_child(back_btn)

	var title := Label.new()
	title.text = "CREADOR DEL UNIVERSO"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	top.add_child(title)

	_status_lbl = Label.new()
	_status_lbl.visible = false
	root.add_child(_status_lbl)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_tabs)

	_wrestler_creator = WRESTLER_CREATOR_SCENE.instantiate()
	_wrestler_creator.name = "Superestrellas"
	_wrestler_creator.wrestler_created.connect(func(_id: int): _refresh_lists())
	_tabs.add_child(_wrestler_creator)

	_company_creator = COMPANY_CREATOR_SCENE.instantiate()
	_company_creator.name = "Empresas"
	_company_creator.company_created.connect(func(_id: int): _refresh_lists())
	_tabs.add_child(_company_creator)

	_build_brands_titles_tab()


func _build_brands_titles_tab() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Marcas y Campeonatos"
	_tabs.add_child(scroll)

	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 14)
	scroll.add_child(m)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	var p1 := PanelContainer.new()
	v.add_child(p1)
	var b1 := VBoxContainer.new()
	b1.add_theme_constant_override("separation", 8)
	p1.add_child(b1)
	var l1 := Label.new()
	l1.text = "Crear Marca"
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
	btn_b.text = "Guardar Marca"
	UITheme.apply_accent_button(btn_b)
	btn_b.pressed.connect(_on_save_brand)
	b1.add_child(btn_b)

	var p2 := PanelContainer.new()
	v.add_child(p2)
	var b2 := VBoxContainer.new()
	b2.add_theme_constant_override("separation", 8)
	p2.add_child(b2)
	var l2 := Label.new()
	l2.text = "Crear Campeonato"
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
	btn_t.text = "Guardar Campeonato"
	UITheme.apply_accent_button(btn_t)
	btn_t.pressed.connect(_on_save_title)
	b2.add_child(btn_t)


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
	var day := _brand_day_opt.get_item_text(_brand_day_opt.selected)
	var cat: String = GameCatalog.SHOW_CATEGORIES[_brand_cat_opt.selected]["code"]
	if BrandManager.create_brand(_get_db(), comp_id, b_name, day, cat == "DEVELOPMENTAL", cat) > 0:
		_brand_name_in.text = ""
		_status_lbl.text = "Marca '%s' guardada en el universo maestro." % b_name
		_status_lbl.visible = true
		_refresh_lists()


func _on_save_title() -> void:
	if _title_brand_opt.item_count == 0:
		return
	var b_id := int(_title_brand_opt.get_item_metadata(_title_brand_opt.selected))
	var t_name := _title_name_in.text.strip_edges()
	var tier: String = GameCatalog.TITLE_TIERS[_title_tier_opt.selected]["code"]
	if BrandManager.create_title(_get_db(), b_id, t_name, tier) > 0:
		_title_name_in.text = ""
		_status_lbl.text = "Campeonato '%s' guardado." % t_name
		_status_lbl.visible = true


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")
