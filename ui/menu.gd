extends Control
## The menu illustration is released when the player enters the theatre.
const UI = preload("res://ui/kit.gd")
const Storage = preload("res://ui/storage.gd")

signal action(command: String)


func _ready() -> void:
	var art := TextureRect.new()
	art.texture = load("res://assets/convoy.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	UI.full(art)

	var veil := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0, 0.19, 0.53, 1])
	gradient.gradient.colors = PackedColorArray([Color("081216db"), Color("081216ac"), Color("0812160a"), Color.TRANSPARENT])
	veil.texture = gradient
	add_child(veil)
	UI.full(veil)

	var content := UI.column(0)
	add_child(content)
	content.anchor_left = 0.068
	content.anchor_top = 0.5
	content.offset_top = -260
	content.offset_left = 0
	content.offset_bottom = 260
	content.offset_right = 446
	content.anchor_right = content.anchor_left
	content.anchor_bottom = content.anchor_top
	var logo := UI.row(14)
	var badge := TextureRect.new()
	badge.texture = preload("res://assets/insignia.svg")
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.custom_minimum_size = Vector2(54, 54)
	logo.add_child(badge)
	logo.add_child(UI.label("B R I T I S H    A R M Y    /    L O G I S T I C S", 15, UI.GOLD, true))
	content.add_child(logo)
	var wordmark := UI.title("QUARTERMASTER", 78)
	var heavy := FontVariation.new()
	heavy.base_font = UI.DISPLAY
	heavy.variation_opentype = {&"wght": 660.0}
	wordmark.add_theme_font_override("font", heavy)
	wordmark.add_theme_color_override("font_shadow_color", Color("#071018aa"))
	wordmark.add_theme_constant_override("shadow_offset_y", 4)
	content.add_child(wordmark)
	var rule := UI.line()
	rule.color = UI.GOLD
	content.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size.y = 42
	content.add_child(gap)

	var options := UI.column(9)
	options.size_flags_horizontal = SIZE_SHRINK_BEGIN
	options.custom_minimum_size.x = 302
	content.add_child(options)
	var saved := not Storage.last_save().is_empty()
	if saved:
		_option(options, "Continue", "play", "continue", true)
	_option(options, "New campaign", "flag", "new", not saved)
	if saved:
		_option(options, "Load campaign", "folder-open", "load")
	_option(options, "Field manual", "book-open", "guide")
	_option(options, "Settings", "settings", "settings")
	_option(options, "Quit to desktop", "power", "quit")

	var version := UI.label("V 0.1.0     /     OPERATION LONG REACH", 14, UI.MUTED, true)
	add_child(version)
	version.anchor_left = content.anchor_left
	version.anchor_top = 1.0
	version.offset_top = -54


func _option(parent: Control, caption: String, icon: String, command: String, highlight := false) -> void:
	var b := UI.button(caption, icon, highlight)
	b.custom_minimum_size.y = 48
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_constant_override("h_separation", 16)
	for state in ["normal", "hover", "pressed"]:
		var style: StyleBoxFlat = b.get_theme_stylebox(state).duplicate() if highlight else UI.box(Color("112024d9"), Color("72888777"))
		if not highlight and state != "normal":
			style.bg_color = UI.RAISED
			style.border_color = UI.GOLD
		style.content_margin_left = 17
		b.add_theme_stylebox_override(state, style)
	b.pressed.connect(func(): action.emit(command))
	parent.add_child(b)
