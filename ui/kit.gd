## Shared visual language and small factories for the menu and command desk.
extends RefCounted

const REGULAR = preload("res://assets/fonts/regular.ttf")
const BOLD = preload("res://assets/fonts/bold.ttf")
const DISPLAY = preload("res://assets/fonts/display.ttf")
const TEXT = Color("#f1efdf")
const MUTED = Color("#acbbb8")
const GOLD = Color("#edc47b")
const BG = Color("#10191b")
const PANEL = Color("#182326")
const RAISED = Color("#253437")
const EDGE = Color("#425151")
const RED = Color("#ff9280")
const GREEN = Color("#9bd49e")
const MODES = {"sea": Color("#83d9ff"), "air": Color("#e1c2ff"), "road": Color("#edb665"), "rail": Color("#f2e8cb")}


static func box(bg: Color, border: Color = Color.TRANSPARENT, pad: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0 else 0)
	style.set_content_margin_all(pad)
	style.set_corner_radius_all(2)
	return style


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = REGULAR
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXT)
	for type in ["Button", "OptionButton", "CheckBox"]:
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			var active: bool = state in ["pressed", "hover_pressed"]
			var bg := RAISED
			var border := EDGE
			var fg := TEXT
			match state:
				"hover":
					border = GOLD
					bg = Color("#364749")
				"disabled":
					bg = BG
					fg = Color("#83918e")
				"pressed", "hover_pressed":
					bg = Color("#464333")
					border = GOLD
					fg = GOLD
			if type == "CheckBox" and not active:
				bg = Color.TRANSPARENT
				border = Color.TRANSPARENT
			var style := box(bg, border, 4)
			style.content_margin_left = 8
			style.content_margin_right = 8
			t.set_stylebox(state, type, style)
			var key: String = "" if state == "normal" else state + "_"
			t.set_color("font_" + key + "color", type, fg)
			t.set_color("icon_" + key + "color", type, fg)
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_constant("h_separation", type, 6)
	t.set_stylebox("panel", "PopupMenu", box(BG, EDGE, 6))
	t.set_stylebox("hover", "PopupMenu", box(RAISED, EDGE))
	t.set_stylebox("panel", "TooltipPanel", box(BG, EDGE, 9))
	t.set_stylebox("scroll", "VScrollBar", box(BG, Color.TRANSPARENT, 4))
	t.set_stylebox("grabber", "VScrollBar", box(EDGE, Color.TRANSPARENT, 4))
	t.set_stylebox("panel", "PanelContainer", box(PANEL))
	return t


static func label(text: String, size: int = 16, color: Color = TEXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", BOLD)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func title(text: String, size: int, color: Color = TEXT) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", DISPLAY)
	return l


static func icon(id: String) -> Texture2D:
	return load("res://assets/icons/%s.svg" % id)


static func glyph(id: String, color: Color = GOLD, size: int = 20) -> TextureRect:
	var g := TextureRect.new()
	g.texture = icon(id)
	g.modulate = color
	g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.custom_minimum_size = Vector2(size, size)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


static func button(text: String, icon_id: String = "", primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if icon_id:
		b.icon = icon(icon_id)
		if text.is_empty():
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if primary:
		b.add_theme_font_override("font", BOLD)
		for state in ["normal", "hover", "pressed"]:
			var style := box({"normal": GOLD, "hover": Color("#ffdb94"), "pressed": Color("#ce9d59")}[state], Color("#f6d39d"), 4)
			style.content_margin_left = 8
			style.content_margin_right = 8
			b.add_theme_stylebox_override(state, style)
			var key: String = "" if state == "normal" else state + "_"
			b.add_theme_color_override("font_" + key + "color", BG)
			b.add_theme_color_override("icon_" + ("normal_" if key == "" else key) + "color", BG)
	return b


static func row(gap: int = 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func column(gap: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func line() -> ColorRect:
	var l := ColorRect.new()
	l.color = EDGE
	l.custom_minimum_size.y = 1
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func spacer() -> Control:
	var s := Control.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


static func panel(child: Control, color: Color = PANEL, pad: int = 12, edge: Color = Color.TRANSPARENT) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, edge, pad))
	p.add_child(child)
	return p


static func wrap(text: String, size: int = 16, color: Color = TEXT) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func full(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func bar(value: float, tint: Color, height: int = 5) -> ProgressBar:
	var b := ProgressBar.new()
	b.value = value
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.custom_minimum_size.y = height
	b.add_theme_stylebox_override("background", box(BG))
	b.add_theme_stylebox_override("fill", box(tint))
	return b
