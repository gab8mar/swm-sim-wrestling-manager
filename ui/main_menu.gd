extends Control
## Escena 1: Menú Principal (MainMenu.tscn) — Pantalla completa estilo SvR 2011.

const RING_PATHS: Array[String] = [
	"res://assets/rings/ring_1_local.svg",
	"res://assets/rings/ring_2_indie.svg",
	"res://assets/rings/ring_3_pro.svg",
	"res://assets/rings/ring_4_world.svg",
]
const RING_CAPTIONS: Array[String] = [
	"ETAPA 1 • GIMNASIO LOCAL",
	"ETAPA 2 • CIRCUITO INDIE",
	"ETAPA 3 • ARENA PROFESIONAL",
	"ETAPA 4 • ESTADIO MUNDIAL",
]
const SWM_LOGO := preload("res://assets/logo/swm_logo.png")

var _bg_a: TextureRect
var _bg_b: TextureRect
var _ring_caption: Label
var _ring_idx: int = 0
var _use_a_front: bool = true
var _ring_timer: Timer

var _load_btn: Button
var _status_lbl: Label

var _load_modal: Window
var _saves_list: ItemList
var _cached_saves: Array = []

var _community_modal: Window
var _comm_url_input: LineEdit
var _comm_status: Label

var _settings_modal: Window
var _music_slider: HSlider
var _sfx_slider: HSlider
var _gfx_opt: OptionButton
var _font_spin: SpinBox
var _zoom_spin: SpinBox
var _autosave_chk: CheckBox
var _speed_spin: SpinBox


func _ready() -> void:
	var sm := _get_settings()
	var fsize := int(sm.font_size) if sm != null else 16
	theme = UITheme.build_theme(fsize)

	var db := _get_db()
	if db != null:
		SaveManager.ensure_master_ready(db)

	_build_ui()
	_refresh_load_button()
	_start_ring_slideshow()


func _build_ui() -> void:
	# Fondo AMOLED negro puro a pantalla completa
	var base_bg := ColorRect.new()
	base_bg.color = UITheme.COL_BG
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base_bg)

	# Capas de rings ocupando el 100% de la pantalla
	_bg_a = TextureRect.new()
	_bg_a.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_a.modulate = Color(1, 1, 1, 0.85)
	add_child(_bg_a)

	_bg_b = TextureRect.new()
	_bg_b.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_b.modulate = Color(1, 1, 1, 0.0)
	add_child(_bg_b)

	# Degradado oscuro lateral izquierdo para máxima legibilidad del menú SvR 2011
	var grad := Gradient.new()
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(0.0, 0.0, 0.0, 0.96))
	grad.add_point(0.45, Color(0.0, 0.0, 0.0, 0.80))
	grad.set_offset(grad.get_point_count() - 1, 1.0)
	grad.set_color(grad.get_point_count() - 1, Color(0.0, 0.0, 0.0, 0.25))
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0.0, 0.5)
	grad_tex.fill_to = Vector2(1.0, 0.5)

	var grad_rect := TextureRect.new()
	grad_rect.texture = grad_tex
	grad_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	grad_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grad_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grad_rect)

	# Contenedor principal a pantalla completa (sin cuadro modal centrado)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 38)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root_hbox := HBoxContainer.new()
	root_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(root_hbox)

	# Columna izquierda: Marca + 6 botones SvR 2011
	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.custom_minimum_size = Vector2(390, 420)
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_hbox.add_child(left_scroll)

	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(360, 0)
	left_col.add_theme_constant_override("separation", 12)
	left_scroll.add_child(left_col)

	var brand_row := HBoxContainer.new()
	brand_row.add_theme_constant_override("separation", 14)
	left_col.add_child(brand_row)

	var logo_rect := TextureRect.new()
	logo_rect.texture = SWM_LOGO
	logo_rect.custom_minimum_size = Vector2(84, 84)
	logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	brand_row.add_child(logo_rect)

	var title_box := VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	brand_row.add_child(title_box)

	var title := Label.new()
	title.text = "SWM"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	title_box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "SIM WRESTLING MANAGER"
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", UITheme.COL_TEXT)
	title_box.add_child(subtitle)

	var accent_bar := ColorRect.new()
	accent_bar.color = UITheme.COL_ACCENT
	accent_bar.custom_minimum_size = Vector2(340, 3)
	left_col.add_child(accent_bar)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 6)
	left_col.add_child(spacer_top)

	# 6 botones en orden exacto estilo SvR 2011
	var btn_new := _make_svr_button("NUEVA PARTIDA", true)
	btn_new.pressed.connect(_on_new_game_pressed)
	left_col.add_child(btn_new)

	_load_btn = _make_svr_button("CARGAR PARTIDA", false)
	_load_btn.pressed.connect(_on_load_game_pressed)
	left_col.add_child(_load_btn)

	var btn_creator := _make_svr_button("CREADOR", false)
	btn_creator.pressed.connect(_on_creator_pressed)
	left_col.add_child(btn_creator)

	var btn_comm := _make_svr_button("COMUNIDAD", false)
	btn_comm.pressed.connect(_on_community_pressed)
	left_col.add_child(btn_comm)

	var btn_cfg := _make_svr_button("CONFIGURACIONES", false)
	btn_cfg.pressed.connect(_on_settings_pressed)
	left_col.add_child(btn_cfg)

	var btn_exit := _make_svr_button("SALIR", false)
	btn_exit.pressed.connect(func(): get_tree().quit())
	left_col.add_child(btn_exit)

	_status_lbl = Label.new()
	_status_lbl.visible = false
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_col.add_child(_status_lbl)

	# Columna derecha: espacio abierto para mostrar los rings + pie de versión
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.alignment = BoxContainer.ALIGNMENT_END
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_hbox.add_child(right_col)

	_ring_caption = Label.new()
	_ring_caption.text = RING_CAPTIONS[0]
	_ring_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ring_caption.add_theme_font_size_override("font_size", 16)
	_ring_caption.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	right_col.add_child(_ring_caption)

	var ver_lbl := Label.new()
	ver_lbl.text = "v0.3.0 • Edición SvR AMOLED • Android & Windows 10"
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver_lbl.add_theme_font_size_override("font_size", 13)
	ver_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
	right_col.add_child(ver_lbl)

	_build_load_modal()
	_build_community_modal()
	_build_settings_modal()


func _make_svr_button(text_label: String, is_primary: bool) -> Button:
	var btn := Button.new()
	btn.text = "  " + text_label
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(310, 52)
	btn.add_theme_font_size_override("font_size", 18)

	var sb_norm := StyleBoxFlat.new()
	sb_norm.bg_color = Color("#141414") if not is_primary else Color("#242000")
	sb_norm.border_color = UITheme.COL_ACCENT
	sb_norm.border_width_left = 6
	sb_norm.border_width_top = 1
	sb_norm.border_width_right = 1
	sb_norm.border_width_bottom = 1
	sb_norm.set_corner_radius_all(4)
	sb_norm.set_content_margin_all(12)

	var sb_hover := StyleBoxFlat.new()
	sb_hover.bg_color = UITheme.COL_ACCENT
	sb_hover.border_color = UITheme.COL_ACCENT
	sb_hover.border_width_left = 10
	sb_hover.set_corner_radius_all(4)
	sb_hover.set_content_margin_all(12)

	var sb_dis := StyleBoxFlat.new()
	sb_dis.bg_color = UITheme.COL_DISABLED_BG
	sb_dis.border_color = Color("#333333")
	sb_dis.border_width_left = 6
	sb_dis.set_corner_radius_all(4)
	sb_dis.set_content_margin_all(12)

	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("focus", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_hover)
	btn.add_theme_stylebox_override("disabled", sb_dis)

	btn.add_theme_color_override("font_color", UITheme.COL_ACCENT if is_primary else UITheme.COL_TEXT)
	btn.add_theme_color_override("font_hover_color", UITheme.COL_BG)
	btn.add_theme_color_override("font_focus_color", UITheme.COL_BG)
	btn.add_theme_color_override("font_pressed_color", UITheme.COL_BG)
	btn.add_theme_color_override("font_disabled_color", UITheme.COL_DISABLED_TEXT)

	btn.mouse_entered.connect(func():
		if not btn.disabled:
			var tw := create_tween()
			tw.tween_property(btn, "custom_minimum_size:x", 348.0, 0.12)
	)
	btn.mouse_exited.connect(func():
		var tw := create_tween()
		tw.tween_property(btn, "custom_minimum_size:x", 310.0, 0.12)
	)
	return btn


func _start_ring_slideshow() -> void:
	if ResourceLoader.exists(RING_PATHS[0]):
		_bg_a.texture = load(RING_PATHS[0])
	_ring_timer = Timer.new()
	_ring_timer.wait_time = 4.0
	_ring_timer.timeout.connect(_advance_ring_slide)
	add_child(_ring_timer)
	_ring_timer.start()


func _advance_ring_slide() -> void:
	_ring_idx = (_ring_idx + 1) % RING_PATHS.size()
	var tex_path := RING_PATHS[_ring_idx]
	if not ResourceLoader.exists(tex_path):
		return
	var next_tex: Texture2D = load(tex_path)
	_ring_caption.text = RING_CAPTIONS[_ring_idx]

	var incoming := _bg_b if _use_a_front else _bg_a
	var outgoing := _bg_a if _use_a_front else _bg_b
	incoming.texture = next_tex
	incoming.modulate = Color(1, 1, 1, 0.0)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(incoming, "modulate:a", 0.85, 1.2)
	tw.tween_property(outgoing, "modulate:a", 0.0, 1.2)
	_use_a_front = not _use_a_front


func _refresh_load_button() -> void:
	var has := SaveManager.has_saves()
	_load_btn.disabled = not has
	if has:
		_load_btn.text = "  CARGAR PARTIDA"
	else:
		_load_btn.text = "  CARGAR PARTIDA (Sin guardados)"


func _on_new_game_pressed() -> void:
	get_tree().change_scene_to_file("res://ui/NewGameSetup.tscn")


func _on_creator_pressed() -> void:
	get_tree().change_scene_to_file("res://ui/CreatorHub.tscn")


func _on_load_game_pressed() -> void:
	_refresh_saves_modal()
	_load_modal.popup_centered()


func _on_community_pressed() -> void:
	_community_modal.popup_centered()


func _on_settings_pressed() -> void:
	_sync_settings_ui()
	_settings_modal.popup_centered()


func _build_load_modal() -> void:
	_load_modal = Window.new()
	_load_modal.title = "Cargar Partida Guardada"
	_load_modal.size = Vector2i(520, 380)
	_load_modal.visible = false
	_load_modal.close_requested.connect(func(): _load_modal.hide())
	add_child(_load_modal)

	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_modal.add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	_load_modal.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	_saves_list = ItemList.new()
	_saves_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_saves_list.custom_minimum_size = Vector2(460, 240)
	v.add_child(_saves_list)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)

	var btn_play := Button.new()
	btn_play.text = "Cargar Seleccionada"
	btn_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.apply_accent_button(btn_play)
	btn_play.pressed.connect(_on_confirm_load_save)
	row.add_child(btn_play)

	var btn_del := Button.new()
	btn_del.text = "Eliminar"
	UITheme.apply_surface_button(btn_del)
	btn_del.pressed.connect(_on_delete_save)
	row.add_child(btn_del)


func _refresh_saves_modal() -> void:
	_saves_list.clear()
	_cached_saves = SaveManager.list_saves()
	for s in _cached_saves:
		_saves_list.add_item("%s (%s) — Semana %d | Presupuesto $%d" % [
			str(s.get("company_name", "Partida")),
			str(s.get("country", "")),
			int(s.get("week", 1)),
			int(s.get("budget", 0)),
		])


func _on_confirm_load_save() -> void:
	var sel := _saves_list.get_selected_items()
	if sel.is_empty():
		return
	var save_info: Dictionary = _cached_saves[sel[0]]
	if SaveManager.load_save(_get_db(), str(save_info["save_path"])):
		_load_modal.hide()
		get_tree().change_scene_to_file("res://ui/GameDashboard.tscn")


func _on_delete_save() -> void:
	var sel := _saves_list.get_selected_items()
	if sel.is_empty():
		return
	var save_info: Dictionary = _cached_saves[sel[0]]
	SaveManager.delete_save(str(save_info["save_path"]))
	_refresh_saves_modal()
	_refresh_load_button()


func _build_community_modal() -> void:
	_community_modal = Window.new()
	_community_modal.title = "Comunidad SWM (Packs JSON)"
	_community_modal.size = Vector2i(540, 380)
	_community_modal.visible = false
	_community_modal.close_requested.connect(func(): _community_modal.hide())
	add_child(_community_modal)

	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_community_modal.add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	_community_modal.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var info := Label.new()
	info.text = "Comparte o descarga packs JSON de Superestrellas, Empresas, Marcas y Campeonatos."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)

	_comm_url_input = LineEdit.new()
	_comm_url_input.text = "https://raw.githubusercontent.com/gab8mar/swm-sim-wrestling-manager/main/community/index.json"
	_comm_url_input.custom_minimum_size.y = 48
	v.add_child(_comm_url_input)

	var exp_btn := Button.new()
	exp_btn.text = "Exportar Universo / Pack JSON para Subir"
	UITheme.apply_accent_button(exp_btn)
	exp_btn.pressed.connect(func():
		var out := "user://swm_community_pack.json"
		if JsonSerializer.export_universe(_get_db(), out):
			_comm_status.text = "Pack exportado en: %s" % ProjectSettings.globalize_path(out)
		else:
			_comm_status.text = "Error al exportar pack."
	)
	v.add_child(exp_btn)

	var imp_btn := Button.new()
	imp_btn.text = "Importar Pack JSON Local (swm_community_pack.json)"
	UITheme.apply_surface_button(imp_btn)
	imp_btn.pressed.connect(func():
		var p := "user://swm_community_pack.json"
		if FileAccess.file_exists(p) and JsonSerializer.import_universe(_get_db(), p):
			_comm_status.text = "Pack importado al universo maestro correctamente."
		else:
			_comm_status.text = "Coloca swm_community_pack.json en: %s" % ProjectSettings.globalize_path(p)
	)
	v.add_child(imp_btn)

	_comm_status = Label.new()
	_comm_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_comm_status.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	v.add_child(_comm_status)


func _build_settings_modal() -> void:
	_settings_modal = Window.new()
	_settings_modal.title = "Configuraciones"
	_settings_modal.size = Vector2i(500, 480)
	_settings_modal.visible = false
	_settings_modal.close_requested.connect(func(): _settings_modal.hide())
	add_child(_settings_modal)

	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_modal.add_child(bg)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_modal.add_child(scroll)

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

	v.add_child(_make_lbl("Volumen de Música"))
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	v.add_child(_music_slider)

	v.add_child(_make_lbl("Volumen de Efectos (SFX)"))
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	v.add_child(_sfx_slider)

	v.add_child(_make_lbl("Calidad Gráfica"))
	_gfx_opt = OptionButton.new()
	_gfx_opt.custom_minimum_size.y = 48
	_gfx_opt.add_item("Baja (Ahorro batería)")
	_gfx_opt.add_item("Media (Recomendada)")
	_gfx_opt.add_item("Alta")
	v.add_child(_gfx_opt)

	v.add_child(_make_lbl("Tamaño de Letra (13-22)"))
	_font_spin = SpinBox.new()
	_font_spin.min_value = 13
	_font_spin.max_value = 22
	_font_spin.custom_minimum_size.y = 48
	v.add_child(_font_spin)

	v.add_child(_make_lbl("Zoom de Interfaz (0.85 - 1.35)"))
	_zoom_spin = SpinBox.new()
	_zoom_spin.min_value = 0.85
	_zoom_spin.max_value = 1.35
	_zoom_spin.step = 0.05
	_zoom_spin.custom_minimum_size.y = 48
	v.add_child(_zoom_spin)

	v.add_child(_make_lbl("Velocidad de Simulación (0.5x - 2.0x)"))
	_speed_spin = SpinBox.new()
	_speed_spin.min_value = 0.5
	_speed_spin.max_value = 2.0
	_speed_spin.step = 0.25
	_speed_spin.custom_minimum_size.y = 48
	v.add_child(_speed_spin)

	_autosave_chk = CheckBox.new()
	_autosave_chk.text = "Autoguardado semanal automático"
	_autosave_chk.custom_minimum_size.y = 48
	v.add_child(_autosave_chk)

	var save_btn := Button.new()
	save_btn.text = "Guardar Configuraciones"
	UITheme.apply_accent_button(save_btn)
	save_btn.pressed.connect(_on_save_settings)
	v.add_child(save_btn)


func _sync_settings_ui() -> void:
	var sm := _get_settings()
	if sm == null:
		return
	_music_slider.value = sm.music_volume
	_sfx_slider.value = sm.sfx_volume
	_gfx_opt.select(clampi(sm.graphics_quality, 0, 2))
	_font_spin.value = sm.font_size
	_zoom_spin.value = sm.ui_zoom
	_speed_spin.value = sm.sim_speed
	_autosave_chk.button_pressed = sm.auto_save


func _on_save_settings() -> void:
	var sm := _get_settings()
	if sm != null:
		sm.music_volume = float(_music_slider.value)
		sm.sfx_volume = float(_sfx_slider.value)
		sm.graphics_quality = _gfx_opt.selected
		sm.font_size = int(_font_spin.value)
		sm.ui_zoom = float(_zoom_spin.value)
		sm.sim_speed = float(_speed_spin.value)
		sm.auto_save = _autosave_chk.button_pressed
		sm.save_settings()
		theme = UITheme.build_theme(sm.font_size)
	_settings_modal.hide()


func _make_lbl(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	return l


func _get_db() -> Node:
	return get_node_or_null("/root/DBManager")


func _get_settings() -> Node:
	return get_node_or_null("/root/SettingsManager")
