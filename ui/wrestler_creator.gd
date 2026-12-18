class_name WrestlerCreator
extends Control
## Formulario pre-partida para crear luchadores con vista previa 2D modular (Paper-Doll).

signal wrestler_created(wrestler_id: int)

var _layout_box: BoxContainer
var _doll_view: PaperDollView
var _mask_check: CheckBox

# Controles de apariencia
var _body_opt: OptionButton
var _skin_col_opt: OptionButton
var _tattoo_opt: OptionButton
var _scar_opt: OptionButton
var _outfit_opt: OptionButton
var _outfit_col_opt: OptionButton
var _eye_opt: OptionButton
var _eye_col_opt: OptionButton
var _nose_opt: OptionButton
var _mouth_opt: OptionButton
var _hair_opt: OptionButton
var _hair_col_opt: OptionButton
var _mask_opt: OptionButton
var _mask_col_opt: OptionButton

# Controles de datos del luchador
var _real_name_input: LineEdit
var _gimmick_input: LineEdit
var _country_opt: OptionButton
var _age_spin: SpinBox
var _retire_age_spin: SpinBox
var _role_opt: OptionButton
var _status_opt: OptionButton
var _brand_opt: OptionButton
var _style_opt: OptionButton
var _sig_opt: OptionButton
var _fin_opt: OptionButton

var _strength_spin: SpinBox
var _speed_spin: SpinBox
var _charisma_spin: SpinBox
var _in_ring_spin: SpinBox
var _pop_spin: SpinBox
var _happiness_spin: SpinBox
var _weight_spin: SpinBox
var _salary_spin: SpinBox

var _status_label: Label
var _brand_ids: Array[int] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_build_ui()
	resized.connect(_update_responsive_layout)
	_update_responsive_layout()
	refresh_brands()
	_apply_appearance_from_ui()


func refresh_brands() -> void:
	if _brand_opt == null:
		return
	_brand_opt.clear()
	_brand_ids.clear()
	_brand_opt.add_item("Agente Libre (Sin marca)")
	_brand_ids.append(-1)
	var db := _get_db()
	if db != null and db.is_open():
		var rows: Array = db.get_brands_with_company()
		for b in rows:
			_brand_opt.add_item("%s — %s" % [str(b["company_name"]), str(b["name"])])
			_brand_ids.append(int(b["id"]))


func _update_responsive_layout() -> void:
	if _layout_box == null:
		return
	_layout_box.vertical = size.x < 860.0


func _build_ui() -> void:
	var outer_scroll := ScrollContainer.new()
	outer_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(outer_scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 24)
	outer_scroll.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(root_vbox)

	var title := Label.new()
	title.text = "Creador de Luchadores (Paper-Doll 2D)"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	root_vbox.add_child(title)

	_layout_box = BoxContainer.new()
	_layout_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_layout_box.add_theme_constant_override("separation", 16)
	root_vbox.add_child(_layout_box)

	# --- Panel Izquierdo: Retrato + Capas 2D ---
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.custom_minimum_size = Vector2(320, 0)
	_layout_box.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 10)
	left_panel.add_child(left_vbox)

	var doll_frame := PanelContainer.new()
	doll_frame.custom_minimum_size = Vector2(248, 248)
	doll_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left_vbox.add_child(doll_frame)

	_doll_view = PaperDollView.new()
	_doll_view.custom_minimum_size = Vector2(240, 240)
	doll_frame.add_child(_doll_view)

	var doll_actions := HBoxContainer.new()
	doll_actions.add_theme_constant_override("separation", 10)
	left_vbox.add_child(doll_actions)

	var rand_btn := Button.new()
	rand_btn.text = "Apariencia Aleatoria"
	rand_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rand_btn.custom_minimum_size.y = 42
	rand_btn.pressed.connect(_on_randomize_appearance)
	doll_actions.add_child(rand_btn)

	_mask_check = CheckBox.new()
	_mask_check.text = "Usar máscara"
	_mask_check.custom_minimum_size.y = 42
	_mask_check.toggled.connect(func(_v: bool): _apply_appearance_from_ui())
	doll_actions.add_child(_mask_check)

	var layers_grid := GridContainer.new()
	layers_grid.columns = 2
	layers_grid.add_theme_constant_override("h_separation", 8)
	layers_grid.add_theme_constant_override("v_separation", 8)
	left_vbox.add_child(layers_grid)

	_body_opt = _add_layer_option(layers_grid, "Contextura / Cuerpo", GameCatalog.BODY_OPTIONS)
	_skin_col_opt = _add_color_option(layers_grid, "Tono de piel", GameCatalog.SKIN_COLORS)
	_outfit_opt = _add_layer_option(layers_grid, "Atuendo", GameCatalog.OUTFIT_OPTIONS)
	_outfit_col_opt = _add_color_option(layers_grid, "Color atuendo", GameCatalog.OUTFIT_COLORS)
	_eye_opt = _add_layer_option(layers_grid, "Ojos", GameCatalog.EYE_OPTIONS)
	_eye_col_opt = _add_color_option(layers_grid, "Color ojos", GameCatalog.EYE_COLORS)
	_nose_opt = _add_layer_option(layers_grid, "Nariz", GameCatalog.NOSE_OPTIONS)
	_mouth_opt = _add_layer_option(layers_grid, "Boca", GameCatalog.MOUTH_OPTIONS)
	_hair_opt = _add_layer_option(layers_grid, "Cabello", GameCatalog.HAIR_OPTIONS)
	_hair_col_opt = _add_color_option(layers_grid, "Color cabello", GameCatalog.HAIR_COLORS)
	_tattoo_opt = _add_layer_option(layers_grid, "Tatuajes", GameCatalog.TATTOO_OPTIONS)
	_scar_opt = _add_layer_option(layers_grid, "Cicatrices", GameCatalog.SCAR_OPTIONS)
	_mask_opt = _add_layer_option(layers_grid, "Estilo máscara", GameCatalog.MASK_OPTIONS)
	_mask_col_opt = _add_color_option(layers_grid, "Color máscara", GameCatalog.MASK_COLORS)

	# --- Panel Derecho: Datos y Atributos ---
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.4
	_layout_box.add_child(right_panel)

	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 10)
	right_panel.add_child(form)

	_real_name_input = _add_line_edit(form, "Nombre real", "Ej. Carlos Mendoza")
	_gimmick_input = _add_line_edit(form, "Nombre artístico (Gimmick)", "Ej. El Cometa Dorado")

	var id_grid := GridContainer.new()
	id_grid.columns = 2
	id_grid.add_theme_constant_override("h_separation", 10)
	id_grid.add_theme_constant_override("v_separation", 8)
	form.add_child(id_grid)

	_country_opt = _add_grid_option(id_grid, "País / Territorio")
	for c in GameCatalog.COUNTRIES:
		_country_opt.add_item(c)

	_brand_opt = _add_grid_option(id_grid, "Marca inicial (Opcional)")

	_role_opt = _add_grid_option(id_grid, "Rol (Alineación)")
	for r in GameCatalog.WRESTLER_ROLES:
		_role_opt.add_item(r["label"])

	_status_opt = _add_grid_option(id_grid, "Estatus en cartelera")
	for s in GameCatalog.WRESTLER_STATUSES:
		if s["code"] in ["MAIN_EVENT", "MIDCARD", "LOWCARD", "TRYOUT"]:
			_status_opt.add_item(s["label"])
	_status_opt.select(1)

	_style_opt = _add_grid_option(id_grid, "Estilo de lucha")
	for st in GameCatalog.FIGHTING_STYLES:
		_style_opt.add_item(st)

	_age_spin = _add_grid_spin(id_grid, "Edad", 18, 55, 1, 24)
	_retire_age_spin = _add_grid_spin(id_grid, "Edad de retiro", 32, 60, 1, 42)
	_weight_spin = _add_grid_spin(id_grid, "Peso (kg)", 60, 175, 1, 90)

	_sig_opt = _add_grid_option(id_grid, "Movimiento personal (Signature)")
	for m in GameCatalog.SIGNATURE_MOVES:
		_sig_opt.add_item(m)

	_fin_opt = _add_grid_option(id_grid, "Remate (Finisher)")
	for m in GameCatalog.FINISHER_MOVES:
		_fin_opt.add_item(m)

	var stats_title := Label.new()
	stats_title.text = "Atributos de Combate y Contrato (1-99)"
	stats_title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	form.add_child(stats_title)

	var stats_grid := GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 10)
	stats_grid.add_theme_constant_override("v_separation", 8)
	form.add_child(stats_grid)

	_strength_spin = _add_grid_spin(stats_grid, "Fuerza", 10, 99, 1, 55)
	_speed_spin = _add_grid_spin(stats_grid, "Velocidad", 10, 99, 1, 60)
	_charisma_spin = _add_grid_spin(stats_grid, "Carisma", 10, 99, 1, 58)
	_in_ring_spin = _add_grid_spin(stats_grid, "Técnica In-Ring", 10, 99, 1, 60)
	_pop_spin = _add_grid_spin(stats_grid, "Popularidad", 1, 99, 1, 35)
	_happiness_spin = _add_grid_spin(stats_grid, "Moral / Felicidad", 1, 100, 1, 80)
	_salary_spin = _add_grid_spin(stats_grid, "Pago por aparición ($)", 50, 50000, 50, 350)

	var create_btn := Button.new()
	create_btn.text = "Guardar Luchador"
	create_btn.custom_minimum_size = Vector2(220, 48)
	UITheme.apply_accent_button(create_btn)
	create_btn.pressed.connect(_on_create_pressed)
	form.add_child(create_btn)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(_status_label)


func _on_randomize_appearance() -> void:
	var country: String = GameCatalog.COUNTRIES[_country_opt.selected]
	var app := GameCatalog.random_appearance(country, _rng)
	_select_by_text(_body_opt, str(app["body"]))
	_select_by_meta(_skin_col_opt, str(app["skin_color"]))
	_select_by_text(_tattoo_opt, str(app["tattoos"]))
	_select_by_text(_scar_opt, str(app["scars"]))
	_select_by_text(_outfit_opt, str(app["outfit"]))
	_select_by_meta(_outfit_col_opt, str(app["outfit_color"]))
	_select_by_text(_eye_opt, str(app["eyes"]))
	_select_by_meta(_eye_col_opt, str(app["eye_color"]))
	_select_by_text(_nose_opt, str(app["nose"]))
	_select_by_text(_mouth_opt, str(app["mouth"]))
	_select_by_text(_hair_opt, str(app["hair"]))
	_select_by_meta(_hair_col_opt, str(app["hair_color"]))
	_select_by_text(_mask_opt, str(app["mask"]))
	_select_by_meta(_mask_col_opt, str(app["mask_color"]))
	_mask_check.button_pressed = bool(app["has_mask"])
	_apply_appearance_from_ui()


func _apply_appearance_from_ui() -> void:
	var app := {
		"body": _body_opt.get_item_text(_body_opt.selected),
		"skin_color": str(_skin_col_opt.get_item_metadata(_skin_col_opt.selected)),
		"tattoos": _tattoo_opt.get_item_text(_tattoo_opt.selected),
		"scars": _scar_opt.get_item_text(_scar_opt.selected),
		"outfit": _outfit_opt.get_item_text(_outfit_opt.selected),
		"outfit_color": str(_outfit_col_opt.get_item_metadata(_outfit_col_opt.selected)),
		"eyes": _eye_opt.get_item_text(_eye_opt.selected),
		"eye_color": str(_eye_col_opt.get_item_metadata(_eye_col_opt.selected)),
		"nose": _nose_opt.get_item_text(_nose_opt.selected),
		"mouth": _mouth_opt.get_item_text(_mouth_opt.selected),
		"hair": _hair_opt.get_item_text(_hair_opt.selected),
		"hair_color": str(_hair_col_opt.get_item_metadata(_hair_col_opt.selected)),
		"has_mask": _mask_check.button_pressed,
		"mask": _mask_opt.get_item_text(_mask_opt.selected),
		"mask_color": str(_mask_col_opt.get_item_metadata(_mask_col_opt.selected)),
	}
	_doll_view.set_appearance(app)


func _on_create_pressed() -> void:
	var real_name := _real_name_input.text.strip_edges()
	var gimmick_name := _gimmick_input.text.strip_edges()
	if real_name.is_empty():
		_set_status("Ingresa el nombre real del luchador.", true)
		return
	if gimmick_name.is_empty():
		gimmick_name = real_name

	var db := _get_db()
	if db == null or not db.is_open():
		_set_status("La base de datos no está abierta.", true)
		return

	var status_codes := ["MAIN_EVENT", "MIDCARD", "LOWCARD", "TRYOUT"]
	var status_code: String = status_codes[clampi(_status_opt.selected, 0, status_codes.size() - 1)]
	var role_code: String = GameCatalog.WRESTLER_ROLES[_role_opt.selected]["code"]
	var country: String = GameCatalog.COUNTRIES[_country_opt.selected]

	var brand_ids: Array = []
	var chosen_brand_id := _brand_ids[_brand_opt.selected] if _brand_opt.selected < _brand_ids.size() else -1
	if chosen_brand_id > 0:
		brand_ids.append(chosen_brand_id)

	var w_data := {
		"real_name": real_name,
		"gimmick_name": gimmick_name,
		"country": country,
		"age": int(_age_spin.value),
		"retirement_age": maxi(int(_retire_age_spin.value), int(_age_spin.value) + 1),
		"role": role_code,
		"status": status_code,
		"is_regen": 0,
		"regen_of_id": null,
		"contract_type": "PER_APPEARANCE",
		"salary": int(_salary_spin.value),
		"happiness": int(_happiness_spin.value),
		"popularity": int(_pop_spin.value),
		"momentum": 50,
		"strength": int(_strength_spin.value),
		"speed": int(_speed_spin.value),
		"charisma": int(_charisma_spin.value),
		"in_ring": int(_in_ring_spin.value),
		"weight": int(_weight_spin.value),
		"fighting_style": _style_opt.get_item_text(_style_opt.selected),
		"signature_move": _sig_opt.get_item_text(_sig_opt.selected),
		"finisher_move": _fin_opt.get_item_text(_fin_opt.selected),
		"appearance_json": JSON.stringify(_doll_view.get_appearance()),
		"injury_weeks": 0,
	}

	var w_id: int = db.create_wrestler(w_data, brand_ids)
	if w_id <= 0:
		_set_status("Error al guardar el luchador: %s" % str(db.get_last_error()), true)
		return

	_set_status("Luchador '%s' guardado (ID #%d)." % [gimmick_name, w_id], false)
	_real_name_input.text = ""
	_gimmick_input.text = ""
	wrestler_created.emit(w_id)


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")


func _set_status(msg: String, is_error: bool) -> void:
	_status_label.text = msg
	_status_label.add_theme_color_override("font_color", UITheme.COL_DANGER if is_error else UITheme.COL_SUCCESS)


func _add_layer_option(grid: GridContainer, label_text: String, items: Array[String]) -> OptionButton:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 13)
	box.add_child(lbl)
	var opt := OptionButton.new()
	opt.custom_minimum_size.y = 40
	for it in items:
		opt.add_item(it)
	opt.item_selected.connect(func(_idx: int): _apply_appearance_from_ui())
	box.add_child(opt)
	grid.add_child(box)
	return opt


func _add_color_option(grid: GridContainer, label_text: String, colors: Array[Dictionary]) -> OptionButton:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 13)
	box.add_child(lbl)
	var opt := OptionButton.new()
	opt.custom_minimum_size.y = 40
	for i in range(colors.size()):
		opt.add_item(colors[i]["name"])
		opt.set_item_metadata(i, colors[i]["hex"])
	opt.item_selected.connect(func(_idx: int): _apply_appearance_from_ui())
	box.add_child(opt)
	grid.add_child(box)
	return opt


func _add_line_edit(parent: Control, label_text: String, placeholder: String) -> LineEdit:
	var box := VBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	box.add_child(lbl)
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.custom_minimum_size.y = 42
	box.add_child(le)
	parent.add_child(box)
	return le


func _add_grid_option(grid: GridContainer, label_text: String) -> OptionButton:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 13)
	box.add_child(lbl)
	var opt := OptionButton.new()
	opt.custom_minimum_size.y = 40
	box.add_child(opt)
	grid.add_child(box)
	return opt


func _add_grid_spin(grid: GridContainer, label_text: String, min_v: int, max_v: int, step_v: int, def_v: int) -> SpinBox:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 13)
	box.add_child(lbl)
	var sb := SpinBox.new()
	sb.min_value = min_v
	sb.max_value = max_v
	sb.step = step_v
	sb.value = def_v
	sb.custom_minimum_size.y = 40
	box.add_child(sb)
	grid.add_child(box)
	return sb


func _select_by_text(opt: OptionButton, target: String) -> void:
	for i in range(opt.item_count):
		if opt.get_item_text(i) == target:
			opt.select(i)
			return


func _select_by_meta(opt: OptionButton, target_hex: String) -> void:
	for i in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == target_hex:
			opt.select(i)
			return
