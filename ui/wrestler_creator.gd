class_name WrestlerCreator
extends Control
## Creador de Superestrellas estilo SvR 2011: 2 columnas (60% 5 pestañas / 40% vista previa 2D en vivo).

signal wrestler_created(wrestler_id: int)

var _layout_box: BoxContainer
var _doll_view: PaperDollView
var _preview_name_lbl: Label
var _preview_meta_lbl: Label
var _mask_check: CheckBox

# Controles de apariencia v3
var _body_opt: OptionButton
var _skin_col_opt: OptionButton
var _tattoo_opt: OptionButton
var _scar_opt: OptionButton
var _facepaint_opt: OptionButton
var _paint_col_opt: OptionButton
var _outfit_opt: OptionButton
var _outfit_col_opt: OptionButton
var _outfit_sec_col_opt: OptionButton
var _eye_opt: OptionButton
var _eye_col_opt: OptionButton
var _nose_opt: OptionButton
var _mouth_opt: OptionButton
var _beard_opt: OptionButton
var _hair_opt: OptionButton
var _hair_col_opt: OptionButton
var _mask_opt: OptionButton
var _mask_col_opt: OptionButton
var _mask_sec_col_opt: OptionButton

# Identidad y Moveset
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

# Atributos (sliders limpios)
var _strength_val: int = 60
var _speed_val: int = 65
var _in_ring_val: int = 62
var _agility_val: int = 60
var _jumping_val: int = 58
var _charisma_val: int = 64
var _pop_val: int = 35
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
	if _layout_box != null:
		_layout_box.vertical = size.x < 860.0


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	_layout_box = BoxContainer.new()
	_layout_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_layout_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_layout_box.add_theme_constant_override("separation", 14)
	margin.add_child(_layout_box)

	# --- COLUMNA IZQUIERDA (60%): 5 Pestañas Claras ---
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.5
	left_panel.custom_minimum_size = Vector2(340, 360)
	_layout_box.add_child(left_panel)

	var tabs := TabContainer.new()
	tabs.set_anchors_preset(Control.PRESET_FULL_RECT)
	left_panel.add_child(tabs)

	# 1. IDENTIDAD
	var id_vbox := _make_tab_vbox(tabs, "IDENTIDAD")
	_real_name_input = _add_line_edit(id_vbox, "Nombre real", "Ej. Mateo Valdés")
	_gimmick_input = _add_line_edit(id_vbox, "Nombre artístico (Gimmick)", "Ej. El Cóndor Dorado")
	_gimmick_input.text_changed.connect(func(_t: String): _update_preview_labels())

	var id_grid := _make_grid(id_vbox)
	_country_opt = _add_grid_option(id_grid, "País / Territorio")
	for c in GameCatalog.COUNTRIES:
		_country_opt.add_item(c)
	_brand_opt = _add_grid_option(id_grid, "Empresa / Marca inicial")
	_role_opt = _add_grid_option(id_grid, "Rol")
	for r in GameCatalog.WRESTLER_ROLES:
		_role_opt.add_item(r["label"])
	_status_opt = _add_grid_option(id_grid, "Estatus en cartelera")
	for s in GameCatalog.WRESTLER_STATUSES:
		if s["code"] in ["MAIN_EVENT", "MIDCARD", "LOWCARD", "TRYOUT"]:
			_status_opt.add_item(s["label"])
	_status_opt.select(1)
	_age_spin = _add_grid_spin(id_grid, "Edad", 18, 55, 1, 24)
	_retire_age_spin = _add_grid_spin(id_grid, "Edad de retiro", 32, 60, 1, 42)
	_salary_spin = _add_grid_spin(id_grid, "Salario ($)", 50, 150000, 50, 250)

	# 2. FÍSICO
	var phys_vbox := _make_tab_vbox(tabs, "FÍSICO")
	var phys_grid := _make_grid(phys_vbox)
	_body_opt = _add_layer_option(phys_grid, "Contextura (4 tipos)", GameCatalog.BODY_OPTIONS, GameCatalog.BODY_LABELS)
	_skin_col_opt = _add_color_option(phys_grid, "Tono de piel", GameCatalog.SKIN_COLORS)
	_hair_opt = _add_layer_option(phys_grid, "Peinado", GameCatalog.HAIR_OPTIONS)
	_hair_col_opt = _add_color_option(phys_grid, "Color cabello / barba", GameCatalog.HAIR_COLORS)
	_beard_opt = _add_layer_option(phys_grid, "Barba / Bigote", GameCatalog.BEARD_OPTIONS)
	_eye_opt = _add_layer_option(phys_grid, "Ojos y cejas", GameCatalog.EYE_OPTIONS)
	_eye_col_opt = _add_color_option(phys_grid, "Color de ojos", GameCatalog.EYE_COLORS)
	_nose_opt = _add_layer_option(phys_grid, "Nariz", GameCatalog.NOSE_OPTIONS)
	_mouth_opt = _add_layer_option(phys_grid, "Boca", GameCatalog.MOUTH_OPTIONS)
	_tattoo_opt = _add_layer_option(phys_grid, "Tatuajes", GameCatalog.TATTOO_OPTIONS)
	_scar_opt = _add_layer_option(phys_grid, "Cicatrices", GameCatalog.SCAR_OPTIONS)
	_facepaint_opt = _add_layer_option(phys_grid, "Pintura facial", GameCatalog.FACEPAINT_OPTIONS)
	_paint_col_opt = _add_color_option(phys_grid, "Color pintura facial", GameCatalog.PAINT_COLORS)
	_weight_spin = _add_grid_spin(phys_grid, "Peso (kg)", 60, 185, 1, 92)

	# 3. ATUENDO / MÁSCARA
	var gear_vbox := _make_tab_vbox(tabs, "ATUENDO / MÁSCARA")
	_mask_check = CheckBox.new()
	_mask_check.text = "Luchador enmascarado (oculta cabello, barba y pintura)"
	_mask_check.custom_minimum_size.y = 48
	_mask_check.toggled.connect(func(_v: bool): _apply_appearance_from_ui())
	gear_vbox.add_child(_mask_check)

	var gear_grid := _make_grid(gear_vbox)
	_mask_opt = _add_layer_option(gear_grid, "Patrón de máscara (6)", GameCatalog.MASK_OPTIONS)
	_mask_col_opt = _add_color_option(gear_grid, "Color primario máscara", GameCatalog.MASK_COLORS)
	_mask_sec_col_opt = _add_color_option(gear_grid, "Color secundario máscara", GameCatalog.MASK_SECONDARY_COLORS)
	_outfit_opt = _add_layer_option(gear_grid, "Atuendo por nivel", GameCatalog.OUTFIT_OPTIONS, GameCatalog.OUTFIT_LABELS)
	_outfit_col_opt = _add_color_option(gear_grid, "Color primario atuendo", GameCatalog.OUTFIT_COLORS)
	_outfit_sec_col_opt = _add_color_option(gear_grid, "Color secundario atuendo", GameCatalog.OUTFIT_SECONDARY_COLORS)

	# 4. ATRIBUTOS
	var attr_vbox := _make_tab_vbox(tabs, "ATRIBUTOS")
	_add_attr_slider(attr_vbox, "Fuerza", _strength_val, func(v: int): _strength_val = v)
	_add_attr_slider(attr_vbox, "Velocidad", _speed_val, func(v: int): _speed_val = v)
	_add_attr_slider(attr_vbox, "Técnica (In-Ring)", _in_ring_val, func(v: int): _in_ring_val = v)
	_add_attr_slider(attr_vbox, "Agilidad", _agility_val, func(v: int): _agility_val = v)
	_add_attr_slider(attr_vbox, "Salto", _jumping_val, func(v: int): _jumping_val = v)
	_add_attr_slider(attr_vbox, "Carisma", _charisma_val, func(v: int): _charisma_val = v)
	_add_attr_slider(attr_vbox, "Popularidad inicial", _pop_val, func(v: int): _pop_val = v)

	# 5. MOVESET
	var move_vbox := _make_tab_vbox(tabs, "MOVESET")
	var move_grid := _make_grid(move_vbox)
	_style_opt = _add_grid_option(move_grid, "Estilo de lucha")
	for st in GameCatalog.FIGHTING_STYLES:
		_style_opt.add_item(st)
	_style_opt.item_selected.connect(func(_i: int): _update_preview_labels())
	_sig_opt = _add_grid_option(move_grid, "Movimiento Personal (Signature)")
	for m in GameCatalog.SIGNATURE_MOVES:
		_sig_opt.add_item(m)
	_fin_opt = _add_grid_option(move_grid, "Remate Final (Finisher)")
	for m in GameCatalog.FINISHER_MOVES:
		_fin_opt.add_item(m)

	# --- COLUMNA DERECHA (40%): Vista Previa en Vivo + Guardar ---
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	right_panel.custom_minimum_size = Vector2(300, 360)
	_layout_box.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_panel.add_child(rv)

	var prev_hdr := Label.new()
	prev_hdr.text = "VISTA PREVIA EN VIVO"
	prev_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prev_hdr.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	rv.add_child(prev_hdr)

	var doll_frame := PanelContainer.new()
	doll_frame.custom_minimum_size = Vector2(280, 280)
	doll_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rv.add_child(doll_frame)

	_doll_view = PaperDollView.new()
	_doll_view.custom_minimum_size = Vector2(270, 270)
	doll_frame.add_child(_doll_view)

	_preview_name_lbl = Label.new()
	_preview_name_lbl.text = "Nueva Superestrella"
	_preview_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_name_lbl.add_theme_font_size_override("font_size", 20)
	_preview_name_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	rv.add_child(_preview_name_lbl)

	_preview_meta_lbl = Label.new()
	_preview_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_meta_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
	rv.add_child(_preview_meta_lbl)

	var rand_btn := Button.new()
	rand_btn.text = "Generar Apariencia Aleatoria"
	UITheme.apply_surface_button(rand_btn)
	rand_btn.pressed.connect(_on_randomize_appearance)
	rv.add_child(rand_btn)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(spacer)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_status_label)

	var create_btn := Button.new()
	create_btn.text = "GUARDAR SUPERESTRELLA"
	UITheme.apply_accent_button(create_btn)
	create_btn.pressed.connect(_on_create_pressed)
	rv.add_child(create_btn)


func _update_preview_labels() -> void:
	if _preview_name_lbl == null:
		return
	var g := _gimmick_input.text.strip_edges()
	_preview_name_lbl.text = g if not g.is_empty() else "Nueva Superestrella"
	if _style_opt != null and _style_opt.item_count > 0:
		_preview_meta_lbl.text = "%s • %s" % [
			_style_opt.get_item_text(_style_opt.selected),
			"Enmascarado" if _mask_check.button_pressed else "Sin máscara",
		]


func _on_randomize_appearance() -> void:
	var country: String = GameCatalog.COUNTRIES[_country_opt.selected]
	var app := GameCatalog.random_appearance(country, _rng, 3)
	_select_by_meta_or_text(_body_opt, str(app["body"]))
	_select_by_meta(_skin_col_opt, str(app["skin_color"]))
	_select_by_meta_or_text(_tattoo_opt, str(app["tattoos"]))
	_select_by_meta_or_text(_scar_opt, str(app["scars"]))
	_select_by_meta_or_text(_facepaint_opt, str(app["facepaint"]))
	_select_by_meta(_paint_col_opt, str(app["paint_color"]))
	_select_by_meta_or_text(_outfit_opt, str(app["outfit"]))
	_select_by_meta(_outfit_col_opt, str(app["outfit_color"]))
	_select_by_meta(_outfit_sec_col_opt, str(app["outfit_secondary_color"]))
	_select_by_meta_or_text(_eye_opt, str(app["eyes"]))
	_select_by_meta(_eye_col_opt, str(app["eye_color"]))
	_select_by_meta_or_text(_nose_opt, str(app["nose"]))
	_select_by_meta_or_text(_mouth_opt, str(app["mouth"]))
	_select_by_meta_or_text(_beard_opt, str(app["beard"]))
	_select_by_meta_or_text(_hair_opt, str(app["hair"]))
	_select_by_meta(_hair_col_opt, str(app["hair_color"]))
	_select_by_meta_or_text(_mask_opt, str(app["mask"]))
	_select_by_meta(_mask_col_opt, str(app["mask_color"]))
	_select_by_meta(_mask_sec_col_opt, str(app["mask_secondary_color"]))
	_mask_check.button_pressed = bool(app["has_mask"])
	_apply_appearance_from_ui()


func _apply_appearance_from_ui() -> void:
	var app := {
		"body": _opt_val(_body_opt),
		"skin_color": str(_skin_col_opt.get_item_metadata(_skin_col_opt.selected)),
		"tattoos": _opt_val(_tattoo_opt),
		"scars": _opt_val(_scar_opt),
		"facepaint": _opt_val(_facepaint_opt),
		"paint_color": str(_paint_col_opt.get_item_metadata(_paint_col_opt.selected)),
		"outfit": _opt_val(_outfit_opt),
		"outfit_color": str(_outfit_col_opt.get_item_metadata(_outfit_col_opt.selected)),
		"outfit_secondary_color": str(_outfit_sec_col_opt.get_item_metadata(_outfit_sec_col_opt.selected)),
		"eyes": _opt_val(_eye_opt),
		"eye_color": str(_eye_col_opt.get_item_metadata(_eye_col_opt.selected)),
		"nose": _opt_val(_nose_opt),
		"mouth": _opt_val(_mouth_opt),
		"beard": _opt_val(_beard_opt),
		"hair": _opt_val(_hair_opt),
		"hair_color": str(_hair_col_opt.get_item_metadata(_hair_col_opt.selected)),
		"has_mask": _mask_check.button_pressed,
		"mask": _opt_val(_mask_opt),
		"mask_color": str(_mask_col_opt.get_item_metadata(_mask_col_opt.selected)),
		"mask_secondary_color": str(_mask_sec_col_opt.get_item_metadata(_mask_sec_col_opt.selected)),
	}
	_doll_view.set_appearance(app)
	_update_preview_labels()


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
		"happiness": 82,
		"popularity": _pop_val,
		"momentum": 50,
		"strength": _strength_val,
		"speed": _speed_val,
		"charisma": _charisma_val,
		"in_ring": _in_ring_val,
		"agility": _agility_val,
		"jumping": _jumping_val,
		"loyalty": 60,
		"enemity": 0,
		"wants_change": 0,
		"has_rumble_shot": 0,
		"wins": 0,
		"losses": 0,
		"weight": int(_weight_spin.value),
		"fighting_style": _style_opt.get_item_text(_style_opt.selected),
		"signature_move": _sig_opt.get_item_text(_sig_opt.selected),
		"finisher_move": _fin_opt.get_item_text(_fin_opt.selected),
		"appearance_json": JSON.stringify(_doll_view.get_appearance()),
		"injury_weeks": 0,
	}

	var w_id: int = db.create_wrestler(w_data, brand_ids)
	if w_id <= 0:
		_set_status("Error al guardar la superestrella: %s" % str(db.get_last_error()), true)
		return

	_set_status("Superestrella '%s' guardada (ID #%d)." % [gimmick_name, w_id], false)
	_real_name_input.text = ""
	_gimmick_input.text = ""
	wrestler_created.emit(w_id)


func _make_tab_vbox(tabs: TabContainer, tab_title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(m)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	return v


func _make_grid(parent: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	parent.add_child(g)
	return g


func _add_attr_slider(parent: Control, label_text: String, initial_val: int, on_change: Callable) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	var val_lbl := Label.new()
	val_lbl.text = str(initial_val)
	val_lbl.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	row.add_child(val_lbl)
	box.add_child(row)

	var sl := HSlider.new()
	sl.min_value = 10
	sl.max_value = 99
	sl.step = 1
	sl.value = initial_val
	sl.custom_minimum_size.y = 32
	sl.value_changed.connect(func(nv: float):
		var iv := int(nv)
		val_lbl.text = str(iv)
		on_change.call(iv)
	)
	box.add_child(sl)
	parent.add_child(box)


func _add_layer_option(grid: GridContainer, label_text: String, items: Array[String], label_map: Dictionary = {}) -> OptionButton:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 13)
	box.add_child(lbl)
	var opt := OptionButton.new()
	opt.custom_minimum_size.y = 48
	for i in range(items.size()):
		var key := items[i]
		opt.add_item(str(label_map.get(key, key)))
		opt.set_item_metadata(i, key)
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
	opt.custom_minimum_size.y = 48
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
	le.custom_minimum_size.y = 48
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
	opt.custom_minimum_size.y = 48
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
	sb.custom_minimum_size.y = 48
	box.add_child(sb)
	grid.add_child(box)
	return sb


func _opt_val(opt: OptionButton) -> String:
	var m = opt.get_item_metadata(opt.selected)
	return str(m) if m != null else opt.get_item_text(opt.selected)


func _select_by_meta_or_text(opt: OptionButton, target: String) -> void:
	for i in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == target or opt.get_item_text(i) == target:
			opt.select(i)
			return


func _select_by_meta(opt: OptionButton, target_hex: String) -> void:
	for i in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == target_hex:
			opt.select(i)
			return


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")


func _set_status(msg: String, is_error: bool) -> void:
	_status_label.text = msg
	_status_label.add_theme_color_override("font_color", UITheme.COL_DANGER if is_error else UITheme.COL_SUCCESS)
