class_name CompanyCreator
extends Control
## Formulario pre-partida para crear nuevas empresas de lucha libre y su marca inicial.

signal company_created(company_id: int)

var _name_input: LineEdit
var _country_opt: OptionButton
var _tier_opt: OptionButton
var _budget_spin: SpinBox
var _prestige_spin: SpinBox
var _gym_cost_spin: SpinBox
var _brand_input: LineEdit
var _show_day_opt: OptionButton
var _is_player_check: CheckBox
var _status_label: Label
var _create_btn: Button


func _ready() -> void:
	_build_ui()
	_on_tier_selected(0)


func _build_ui() -> void:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 14)
	margin.add_child(root_vbox)

	var title := Label.new()
	title.text = "Creador de Empresas (Modo Pre-Partida)"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	root_vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Define una promotora en cualquier territorio y nivel antes de iniciar la simulación."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
	root_vbox.add_child(subtitle)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(panel)

	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 12)
	panel.add_child(form)

	_name_input = _add_line_edit(form, "Nombre de la empresa", "Ej. Lucha Suprema del Norte")

	_country_opt = _add_option_row(form, "País / Territorio")
	for c in GameCatalog.COUNTRIES:
		_country_opt.add_item(c)

	_tier_opt = _add_option_row(form, "Nivel (Tier)")
	for t in GameCatalog.COMPANY_TIERS:
		_tier_opt.add_item(t["label"])
	_tier_opt.item_selected.connect(_on_tier_selected)

	_budget_spin = _add_spin_row(form, "Presupuesto inicial ($)", 1000, 10000000, 1000, 15000)
	_prestige_spin = _add_spin_row(form, "Prestigio inicial (1-100)", 1, 100, 1, 15)
	_gym_cost_spin = _add_spin_row(form, "Renta mensual de gimnasio ($)", 0, 100000, 100, 1000)

	_brand_input = _add_line_edit(form, "Nombre de la marca / show inicial", "Ej. Noche de Campeones")

	_show_day_opt = _add_option_row(form, "Día del show semanal")
	for d in GameCatalog.SHOW_DAYS:
		_show_day_opt.add_item(d)
	_show_day_opt.select(4) # Viernes

	_is_player_check = CheckBox.new()
	_is_player_check.text = "Empresa controlada por el jugador"
	_is_player_check.button_pressed = true
	_is_player_check.custom_minimum_size.y = 42
	form.add_child(_is_player_check)

	_create_btn = Button.new()
	_create_btn.text = "Crear Empresa y Marca Inicial"
	_create_btn.custom_minimum_size = Vector2(240, 48)
	UITheme.apply_accent_button(_create_btn)
	_create_btn.pressed.connect(_on_create_pressed)
	form.add_child(_create_btn)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vbox.add_child(_status_label)


func _on_tier_selected(idx: int) -> void:
	if idx < 0 or idx >= GameCatalog.COMPANY_TIERS.size():
		return
	var defaults: Dictionary = GameCatalog.COMPANY_TIERS[idx]
	_budget_spin.value = defaults["budget"]
	_prestige_spin.value = defaults["prestige"]
	_gym_cost_spin.value = defaults["gym_monthly_cost"]


func _on_create_pressed() -> void:
	var comp_name := _name_input.text.strip_edges()
	var brand_name := _brand_input.text.strip_edges()
	if comp_name.is_empty():
		_set_status("Ingresa el nombre de la empresa.", true)
		return
	if brand_name.is_empty():
		brand_name = "%s Principal" % comp_name

	var db := _get_db()
	if db == null or not db.is_open():
		_set_status("La base de datos no está abierta.", true)
		return

	var tier_dict: Dictionary = GameCatalog.COMPANY_TIERS[_tier_opt.selected]
	var country: String = GameCatalog.COUNTRIES[_country_opt.selected]
	var show_day: String = GameCatalog.SHOW_DAYS[_show_day_opt.selected]

	var res: Dictionary = db.create_company_with_brand({
		"name": comp_name,
		"country": country,
		"tier": tier_dict["code"],
		"budget": int(_budget_spin.value),
		"prestige": int(_prestige_spin.value),
		"gym_status": "RENTED",
		"gym_monthly_cost": int(_gym_cost_spin.value),
		"is_player": 1 if _is_player_check.button_pressed else 0,
	}, brand_name, show_day)

	if res.is_empty():
		_set_status("Error al guardar la empresa en SQLite: %s" % str(db.get_last_error()), true)
		return

	var company_id := int(res["company_id"])
	_set_status("Empresa '%s' creada con marca '%s' (ID #%d)." % [comp_name, brand_name, company_id], false)
	_name_input.text = ""
	_brand_input.text = ""
	company_created.emit(company_id)


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")


func _set_status(msg: String, is_error: bool) -> void:
	_status_label.text = msg
	_status_label.add_theme_color_override("font_color", UITheme.COL_DANGER if is_error else UITheme.COL_SUCCESS)


func _add_line_edit(parent: Control, label_text: String, placeholder: String) -> LineEdit:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var lbl := Label.new()
	lbl.text = label_text
	row.add_child(lbl)
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.custom_minimum_size.y = 42
	row.add_child(le)
	parent.add_child(row)
	return le


func _add_option_row(parent: Control, label_text: String) -> OptionButton:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var lbl := Label.new()
	lbl.text = label_text
	row.add_child(lbl)
	var opt := OptionButton.new()
	opt.custom_minimum_size.y = 42
	row.add_child(opt)
	parent.add_child(row)
	return opt


func _add_spin_row(parent: Control, label_text: String, min_v: int, max_v: int, step_v: int, def_v: int) -> SpinBox:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var lbl := Label.new()
	lbl.text = label_text
	row.add_child(lbl)
	var sb := SpinBox.new()
	sb.min_value = min_v
	sb.max_value = max_v
	sb.step = step_v
	sb.value = def_v
	sb.custom_minimum_size.y = 42
	row.add_child(sb)
	parent.add_child(row)
	return sb
