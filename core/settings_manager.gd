extends Node
## Gestor global de configuraciones (sonido, gráficos, tamaño de letra, zoom UI y simulación).

const SETTINGS_PATH := "user://settings.cfg"

var music_volume: float = 0.8
var sfx_volume: float = 0.85
var graphics_quality: int = 1 # 0: Baja, 1: Media, 2: Alta
var font_size: int = 16
var ui_zoom: float = 1.0
var auto_save: bool = true
var sim_speed: float = 1.0


func _ready() -> void:
	load_settings()
	apply_display_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	music_volume = float(cfg.get_value("audio", "music_volume", 0.8))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", 0.85))
	graphics_quality = int(cfg.get_value("display", "graphics_quality", 1))
	font_size = int(cfg.get_value("display", "font_size", 16))
	ui_zoom = clampf(float(cfg.get_value("display", "ui_zoom", 1.0)), 0.85, 1.35)
	auto_save = bool(cfg.get_value("gameplay", "auto_save", true))
	sim_speed = clampf(float(cfg.get_value("gameplay", "sim_speed", 1.0)), 0.5, 2.0)


func save_settings() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("display", "graphics_quality", graphics_quality)
	cfg.set_value("display", "font_size", font_size)
	cfg.set_value("display", "ui_zoom", ui_zoom)
	cfg.set_value("gameplay", "auto_save", auto_save)
	cfg.set_value("gameplay", "sim_speed", sim_speed)
	var ok := cfg.save(SETTINGS_PATH) == OK
	apply_display_settings()
	return ok


func apply_display_settings() -> void:
	if get_tree() != null and get_tree().root != null:
		get_tree().root.content_scale_factor = ui_zoom
