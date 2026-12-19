class_name PaperDollView
extends Control
## Renderizador 2D modular v3 (14 capas): 4 contexturas, barbas, pintura facial, 6 máscaras y atuendos por tier.

const BASE_PATH := "res://assets/paper_doll/"
const LAYER_ORDER: Array[String] = [
	"skin",
	"tattoos",
	"outfit",
	"outfit_accent",
	"body",
	"scars",
	"facepaint",
	"eyes",
	"nose",
	"mouth",
	"beard",
	"hair",
	"mask",
	"mask_accent",
]

const BODY_ALIASES := {
	"lean": "light",
	"standard": "athletic",
}
const MASK_ALIASES := {
	"lucha_classic": "wings",
	"lucha_flame": "flames",
	"lucha_tech": "tribal",
}
const OUTFIT_ALIASES := {
	"singlet": "pro_bicolor",
	"trunks": "indie_trunks",
	"jacket": "star_jacket",
}

var _layers: Dictionary = {}
var _appearance: Dictionary = {}
var _hurt_overlay: ColorRect = null
var _state: String = "normal"


func _init() -> void:
	custom_minimum_size = Vector2(180, 180)
	_build_layers()


func _ready() -> void:
	if _appearance.is_empty():
		set_appearance(GameCatalog.default_appearance())


func _build_layers() -> void:
	if not _layers.is_empty():
		return
	for layer_name in LAYER_ORDER:
		var tr := TextureRect.new()
		tr.name = "Layer_" + layer_name
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		_layers[layer_name] = tr

	_hurt_overlay = ColorRect.new()
	_hurt_overlay.name = "HurtOverlay"
	_hurt_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt_overlay.color = Color(0.85, 0.1, 0.1, 0.0)
	_hurt_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt_overlay.visible = false
	add_child(_hurt_overlay)


func set_appearance(data: Dictionary) -> void:
	_build_layers()
	var base := GameCatalog.default_appearance()
	for k in data.keys():
		base[k] = data[k]
	_appearance = base
	_refresh_visuals()


func get_appearance() -> Dictionary:
	return _appearance.duplicate(true)


func set_mask_enabled(enabled: bool) -> void:
	_appearance["has_mask"] = enabled
	_refresh_visuals()


func set_state(state_name: String) -> void:
	_state = state_name
	_build_layers()
	if _state == "hurt":
		_hurt_overlay.visible = true
		_hurt_overlay.color = Color(0.88, 0.12, 0.12, 0.24)
		modulate = Color(1.0, 0.82, 0.82, 1.0)
	else:
		_hurt_overlay.visible = false
		_hurt_overlay.color = Color(0.85, 0.1, 0.1, 0.0)
		modulate = Color.WHITE


func _refresh_visuals() -> void:
	var raw_body := str(_appearance.get("body", "athletic"))
	var body_type: String = BODY_ALIASES.get(raw_body, raw_body)
	var has_mask := bool(_appearance.get("has_mask", false))

	var raw_outfit := str(_appearance.get("outfit", "indie_trunks"))
	var outfit_name: String = OUTFIT_ALIASES.get(raw_outfit, raw_outfit)

	var raw_mask := str(_appearance.get("mask", "wings"))
	var mask_name: String = MASK_ALIASES.get(raw_mask, raw_mask)

	_apply_layer("skin", body_type, _parse_color(_appearance.get("skin_color", "#dfb08c")))
	_apply_layer("tattoos", str(_appearance.get("tattoos", "none")), Color.WHITE)
	_apply_layer("outfit", outfit_name, _parse_color(_appearance.get("outfit_color", "#1d4ed8")))
	_apply_layer("outfit_accent", outfit_name, _parse_color(_appearance.get("outfit_secondary_color", "#ffe600")))
	_apply_layer("body", body_type, Color.WHITE)
	_apply_layer("scars", str(_appearance.get("scars", "none")), Color.WHITE)

	if has_mask:
		_layers["facepaint"].visible = false
	else:
		_apply_layer("facepaint", str(_appearance.get("facepaint", "none")), _parse_color(_appearance.get("paint_color", "#f8fafc")))

	var eye_tint := Color.WHITE.lerp(_parse_color(_appearance.get("eye_color", "#4a2c18")), 0.38)
	_apply_layer("eyes", str(_appearance.get("eyes", "classic")), eye_tint)
	_apply_layer("nose", str(_appearance.get("nose", "straight")), Color.WHITE)
	_apply_layer("mouth", str(_appearance.get("mouth", "neutral")), Color.WHITE)

	var hair_col := _parse_color(_appearance.get("hair_color", "#171717"))
	var beard_style := str(_appearance.get("beard", "none"))
	var hair_style := str(_appearance.get("hair", "short"))

	if has_mask or beard_style == "none":
		_layers["beard"].visible = false
	else:
		_apply_layer("beard", beard_style, hair_col)

	if has_mask or hair_style == "none":
		_layers["hair"].visible = false
	else:
		_apply_layer("hair", hair_style, hair_col)

	if has_mask:
		_apply_layer("mask", mask_name, _parse_color(_appearance.get("mask_color", "#ef4444")))
		_apply_layer("mask_accent", mask_name, _parse_color(_appearance.get("mask_secondary_color", "#ffe600")))
	else:
		_layers["mask"].visible = false
		_layers["mask_accent"].visible = false


func _apply_layer(layer_name: String, variant: String, tint: Color) -> void:
	var tr: TextureRect = _layers.get(layer_name, null)
	if tr == null:
		return
	if variant.is_empty() or variant == "none":
		tr.visible = false
		tr.texture = null
		return
	var tex_path := "%s%s/%s.svg" % [BASE_PATH, layer_name, variant]
	if ResourceLoader.exists(tex_path):
		tr.texture = load(tex_path)
		tr.modulate = tint
		tr.visible = true
	else:
		tr.visible = false
		tr.texture = null


func _parse_color(hex_str: Variant) -> Color:
	var s := str(hex_str)
	if Color.html_is_valid(s):
		return Color.html(s)
	return Color.WHITE
