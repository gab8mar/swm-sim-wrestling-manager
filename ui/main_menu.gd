extends Control
## Escena 1: Menú Principal (MainMenu.tscn) — Portada dinámica de 4 rings y 6 botones exactos.

const RING_PATHS: Array[String] = [
	"res://assets/rings/ring_1_local.svg",
	"res://assets/rings/ring_2_indie.svg",
	"res://assets/rings/ring_3_pro.svg",
	"res://assets/rings/ring_4_world.svg",
]
const RING_CAPTIONS: Array[String] = [
	"Etapa 1: Gimnasio Local",
	"Etapa 2: Circuito Indie",
	"Etapa 3: Arena Profesional",
	"Etapa 4: Estadio Mundial",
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
	# Fondo AMOLED negro puro + portada dinámica animada
	var base_bg := ColorRect.new()
	base_bg.color = UITheme.COL_BG
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base_bg)

	_bg_a = TextureRect.new()
	_bg_a.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_a.modulate = Color(1, 1, 1, 0.45)
	add_child(_bg_a)

	_bg_b = TextureRect.new()
	_bg_b.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_b.modulate = Color(1, 1, 1, 0.0)
	add_child(_bg_b)

	# Velo oscuro AMOLED para asegurar legibilidad sobre la portada
	var scrim := ColorRect.new()
	scrim.color = Color(0.0, 0.0, 0.0, 0.58)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", UITheme.make_panel_box(Color(0.04, 0.04, 0.04, 0.92), UITheme.COL_BORDER, 12, 22))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	# Logo circular nuevo
	var logo_rect := TextureRect.new()
	logo_rect.texture = SWM_LOGO
	logo_rect.custom_minimum_size = Vector2(148, 148)
	logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(logo_rect)

	var title := Label.new()
	title.text = "SWM — SIM WRESTLING MANAGER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UITheme.COL_ACCENT)
	vbox.add_child(title)

	_ring_caption = Label.new()
	_ring_caption.text = RING_CAPTIONS[0]
	_ring_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ring_caption.add_theme_font_size_override("font_size", 13)
	_ring_caption.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
	vbox.add_child(_ring_caption)

	# 6 botones verticales en orden exacto (altura mínima 48px)
	var btn_new := Button.new()
	btn_new.text = "Nueva Partida"
	UITheme.apply_accent_button(btn_new)
	btn_new.pressed.connect(_on_new_game_pressed)
	vbox.add_child(btn_new)

	_load_btn = Button.new()
	_load_btn.text = "Cargar Partida"
	UITheme.apply_surface_button(_load_btn)
	_load_btn.pressed.connect(_on_load_game_pressed)
	vbox.add_child(_load_btn)

	var btn_creator := Button.new()
	btn_creator.text = "Creador"
	UITheme.apply_surface_button(btn_creator)
	btn_creator.pressed.connect(_on_creator_pressed)
	vbox.add_child(btn_creator)

	var btn_comm := Button.new()
	btn_comm.text = "Comunidad"
	UITheme.apply_surface_button(btn_comm)
	btn_comm.pressed.connect(_on_community_pressed)
	vbox.add_child(btn_comm)

	var btn_cfg := Button.new()
	btn_cfg.text = "Configuraciones"
	UITheme.apply_surface_button(btn_cfg)
	btn_cfg.pressed.connect(_on_settings_pressed)
	vbox.add_child(btn_cfg)

	var btn_exit := Button.new()
	btn_exit.text = "Salir"
	UITheme.apply_surface_button(btn_exit)
	btn_exit.pressed.connect(func(): get_tree().quit())
	vbox.add_child(btn_exit)

	_status_lbl = Label.new()
	_status_lbl.visible = false
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_status_lbl)

	var ver_lbl := Label.new()
	ver_lbl.text = "v0.2.0 • Modo AMOLED • Android & Windows 10"
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver_lbl.add_theme_font_size_override("font_size", 12)
	ver_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
	vbox.add_child(ver_lbl)

	_build_load_modal()
	_build_community_modal()
	_build_settings_modal()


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
	tw.tween_property(incoming, "modulate:a", 0.45, 1.2)
	tw.tween_property(outgoing, "modulate:a", 0.0, 1.2)
	_use_a_front = not _use_a_front


func _refresh_load_button() -> void:
	var has := SaveManager.has_saves()
	_load_btn.disabled = not has
	if has:
		_load_btn.text = "Cargar Partida"
		_load_btn.tooltip_text = "Continuar una partida guardada"
	else:
		_load_btn.text = "Cargar Partida (Sin guardados)"
		_load_btn.tooltip_text = "No hay partidas guardadas en disco"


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
	_settings_modal.size = Vector2i(500, 460)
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
