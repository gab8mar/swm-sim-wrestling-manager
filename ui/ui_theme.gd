class_name UITheme
extends RefCounted
## Paleta AMOLED (#000000) + Amarillo Nirvana (#FFE600) para Android y Windows 10.

const COL_BG := Color("#000000")
const COL_PANEL := Color("#101010")
const COL_PANEL_ALT := Color("#141414")
const COL_BORDER := Color("#262626")
const COL_ACCENT := Color("#FFE600")
const COL_ACCENT_HOVER := Color("#FFF04D")
const COL_ACCENT_DARK := Color("#B8A500")
const COL_TEXT := Color("#F2F2F2")
const COL_TEXT_MUTED := Color("#9E9E9E")
const COL_DISABLED_BG := Color("#4A4A4A")
const COL_DISABLED_TEXT := Color("#777777")
const COL_SUCCESS := Color("#22C55E")
const COL_WARNING := Color("#FFE600")
const COL_DANGER := Color("#EF4444")


static func build_theme(base_font_size: int = 16) -> Theme:
	var t := Theme.new()
	t.default_font_size = base_font_size

	var panel_sb := _make_box(COL_PANEL, COL_BORDER, 8, 12)
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_normal := _make_box(Color("#121212"), Color("#303030"), 6, 10)
	var btn_hover := _make_box(Color("#1A1A1A"), COL_ACCENT, 6, 10)
	var btn_pressed := _make_box(COL_ACCENT, COL_ACCENT, 6, 10)
	var btn_disabled := _make_box(COL_DISABLED_BG, Color("#333333"), 6, 10)

	for cls in ["Button", "OptionButton"]:
		t.set_stylebox("normal", cls, btn_normal)
		t.set_stylebox("hover", cls, btn_hover)
		t.set_stylebox("pressed", cls, btn_pressed)
		t.set_stylebox("focus", cls, btn_hover)
		t.set_stylebox("disabled", cls, btn_disabled)
		t.set_color("font_color", cls, COL_TEXT)
		t.set_color("font_hover_color", cls, COL_ACCENT)
		t.set_color("font_pressed_color", cls, COL_BG)
		t.set_color("font_focus_color", cls, COL_ACCENT)
		t.set_color("font_disabled_color", cls, COL_DISABLED_TEXT)

	var input_sb := _make_box(Color("#080808"), COL_BORDER, 6, 8)
	var input_focus := _make_box(Color("#080808"), COL_ACCENT, 6, 8)
	t.set_stylebox("normal", "LineEdit", input_sb)
	t.set_stylebox("focus", "LineEdit", input_focus)
	t.set_color("font_color", "LineEdit", COL_TEXT)
	t.set_color("font_placeholder_color", "LineEdit", COL_TEXT_MUTED)

	t.set_stylebox("panel", "TabContainer", _make_box(COL_PANEL, COL_BORDER, 8, 8))
	t.set_stylebox("tab_selected", "TabBar", _make_box(COL_ACCENT, COL_ACCENT, 6, 10))
	t.set_stylebox("tab_unselected", "TabBar", _make_box(COL_PANEL, COL_BORDER, 6, 10))
	t.set_stylebox("tab_hovered", "TabBar", _make_box(Color("#1A1A1A"), COL_ACCENT, 6, 10))
	t.set_color("font_selected_color", "TabBar", COL_BG)
	t.set_color("font_unselected_color", "TabBar", COL_TEXT)
	t.set_color("font_hovered_color", "TabBar", COL_ACCENT)

	t.set_color("font_color", "Label", COL_TEXT)
	t.set_color("font_color", "CheckBox", COL_TEXT)
	t.set_color("font_hover_color", "CheckBox", COL_ACCENT)
	t.set_color("default_color", "RichTextLabel", COL_TEXT)

	var list_sb := _make_box(Color("#080808"), COL_BORDER, 6, 8)
	t.set_stylebox("panel", "ItemList", list_sb)
	t.set_stylebox("selected", "ItemList", _make_box(Color("#242000"), COL_ACCENT, 4, 6))
	t.set_stylebox("selected_focus", "ItemList", _make_box(Color("#2E2900"), COL_ACCENT, 4, 6))
	t.set_color("font_color", "ItemList", COL_TEXT)
	t.set_color("font_selected_color", "ItemList", COL_ACCENT)

	return t


static func apply_accent_button(btn: Button) -> void:
	if btn == null:
		return
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 48.0)
	btn.add_theme_stylebox_override("normal", _make_box(COL_ACCENT, COL_ACCENT, 6, 12))
	btn.add_theme_stylebox_override("hover", _make_box(COL_ACCENT_HOVER, COL_ACCENT_HOVER, 6, 12))
	btn.add_theme_stylebox_override("pressed", _make_box(COL_ACCENT_DARK, COL_ACCENT, 6, 12))
	btn.add_theme_stylebox_override("focus", _make_box(COL_ACCENT_HOVER, COL_TEXT, 6, 12))
	btn.add_theme_stylebox_override("disabled", _make_box(COL_DISABLED_BG, Color("#333333"), 6, 12))
	btn.add_theme_color_override("font_color", COL_BG)
	btn.add_theme_color_override("font_hover_color", COL_BG)
	btn.add_theme_color_override("font_pressed_color", COL_BG)
	btn.add_theme_color_override("font_focus_color", COL_BG)
	btn.add_theme_color_override("font_disabled_color", COL_DISABLED_TEXT)


static func apply_surface_button(btn: Button) -> void:
	if btn == null:
		return
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 48.0)


static func make_panel_box(bg: Color = COL_PANEL, border: Color = COL_BORDER, radius: int = 8, pad: int = 12) -> StyleBoxFlat:
	return _make_box(bg, border, radius, pad)


static func _make_box(bg: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb
