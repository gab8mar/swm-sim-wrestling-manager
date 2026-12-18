class_name UITheme
extends RefCounted
## Tema oscuro minimalista responsivo para escritorio Windows 10 y táctil Android.

const COL_BG := Color("#0b1120")
const COL_PANEL := Color("#1e293b")
const COL_PANEL_ALT := Color("#162032")
const COL_BORDER := Color("#334155")
const COL_ACCENT := Color("#38bdf8")
const COL_ACCENT_HOVER := Color("#0ea5e9")
const COL_TEXT := Color("#f8fafc")
const COL_TEXT_MUTED := Color("#94a3b8")
const COL_SUCCESS := Color("#22c55e")
const COL_WARNING := Color("#f59e0b")
const COL_DANGER := Color("#ef4444")


static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15

	var panel_sb := _make_box(COL_PANEL, COL_BORDER, 8, 12)
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_normal := _make_box(Color("#1e293b"), COL_BORDER, 6, 10)
	var btn_hover := _make_box(Color("#273549"), COL_ACCENT, 6, 10)
	var btn_pressed := _make_box(Color("#0369a1"), COL_ACCENT, 6, 10)
	var btn_disabled := _make_box(Color("#0f172a"), Color("#1e293b"), 6, 10)

	for cls in ["Button", "OptionButton"]:
		t.set_stylebox("normal", cls, btn_normal)
		t.set_stylebox("hover", cls, btn_hover)
		t.set_stylebox("pressed", cls, btn_pressed)
		t.set_stylebox("focus", cls, btn_hover)
		t.set_stylebox("disabled", cls, btn_disabled)
		t.set_color("font_color", cls, COL_TEXT)
		t.set_color("font_hover_color", cls, COL_TEXT)
		t.set_color("font_pressed_color", cls, COL_TEXT)
		t.set_color("font_disabled_color", cls, COL_TEXT_MUTED)

	var input_sb := _make_box(Color("#0f172a"), COL_BORDER, 6, 8)
	var input_focus := _make_box(Color("#0f172a"), COL_ACCENT, 6, 8)
	t.set_stylebox("normal", "LineEdit", input_sb)
	t.set_stylebox("focus", "LineEdit", input_focus)
	t.set_color("font_color", "LineEdit", COL_TEXT)
	t.set_color("font_placeholder_color", "LineEdit", COL_TEXT_MUTED)

	t.set_stylebox("panel", "TabContainer", _make_box(COL_PANEL_ALT, COL_BORDER, 8, 10))
	t.set_stylebox("tab_selected", "TabBar", _make_box(Color("#0369a1"), COL_ACCENT, 6, 10))
	t.set_stylebox("tab_unselected", "TabBar", _make_box(COL_PANEL, COL_BORDER, 6, 10))
	t.set_stylebox("tab_hovered", "TabBar", _make_box(Color("#273549"), COL_ACCENT, 6, 10))
	t.set_color("font_selected_color", "TabBar", COL_TEXT)
	t.set_color("font_unselected_color", "TabBar", COL_TEXT_MUTED)

	t.set_color("font_color", "Label", COL_TEXT)
	t.set_color("font_color", "CheckBox", COL_TEXT)

	var list_sb := _make_box(Color("#0f172a"), COL_BORDER, 6, 6)
	t.set_stylebox("panel", "ItemList", list_sb)
	t.set_color("font_color", "ItemList", COL_TEXT)
	t.set_color("font_selected_color", "ItemList", COL_ACCENT)

	return t


static func _make_box(bg: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb
