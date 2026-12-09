extends RefCounted
## Small factory for the parchment-and-brass UI used by every screen.

const GOLD := Color("#D9B25F")
const TEXT := Color("#E9E2CF")
const DIM := Color(0.914, 0.886, 0.812, 0.6)
const PANEL := Color(0.035, 0.05, 0.1, 0.9)
const GOOD := Color("#B8F2C8")
const BAD := Color("#D98A7A")

static var _serif: Font
static var _sans: Font
static var _sans_bold: Font


static func serif() -> Font:
	if _serif == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "DejaVu Serif", "Liberation Serif", "Times New Roman", "serif"])
		f.font_weight = 700
		f.allow_system_fallback = true
		_serif = f
	return _serif


static func sans() -> Font:
	if _sans == null:
		_sans = ThemeDB.fallback_font
	return _sans


static func sans_bold() -> Font:
	if _sans_bold == null:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 0.7
		_sans_bold = f
	return _sans_bold


static func box(bg: Color, border: Color, width: int = 2, radius: int = 7) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(10)
	s.anti_aliasing = true
	return s


static func panel(parent: Node, rect: Rect2, strong: bool = true) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", box(PANEL, GOLD if strong else Color(GOLD, 0.45), 3 if strong else 2))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(p)
	return p


static func label(parent: Node, text: String, pos: Vector2, size: int = 26, color: Color = TEXT, title: bool = false, width: float = 0.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override("font", serif() if title else sans())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if width > 0.0:
		# the width has to be fixed before the text arrives, or the label keeps
		# the width of the unwrapped line
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = align
		l.custom_minimum_size = Vector2(width, 0)
		l.size = Vector2(width, 0)
	l.text = text
	parent.add_child(l)
	if width > 0.0:
		l.size.x = width
	return l


static func button(parent: Node, text: String, rect: Rect2, callback: Callable, size: int = 28, title: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	style_button(b, size, title)
	if callback.is_valid():
		b.pressed.connect(callback)
	b.pressed.connect(func(): Sfx.play("click", -1.0, 0.5))
	parent.add_child(b)
	return b


static func style_button(b: Button, size: int = 28, title: bool = true) -> void:
	b.add_theme_font_override("font", serif() if title else sans())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color("#FFF3C4"))
	b.add_theme_color_override("font_focus_color", Color("#FFF3C4"))
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(TEXT, 0.3))
	b.add_theme_stylebox_override("normal", box(Color(0.05, 0.07, 0.13, 0.92), Color(GOLD, 0.5), 2))
	b.add_theme_stylebox_override("hover", box(Color(0.1, 0.12, 0.2, 0.96), GOLD, 2))
	b.add_theme_stylebox_override("focus", box(Color(0.1, 0.12, 0.2, 0.3), GOLD, 3))
	b.add_theme_stylebox_override("pressed", box(Color(0.16, 0.14, 0.1, 0.96), GOLD, 3))
	b.add_theme_stylebox_override("disabled", box(Color(0.04, 0.05, 0.09, 0.8), Color(GOLD, 0.15), 2))
	b.focus_mode = Control.FOCUS_ALL


## Marks a button as the chosen one of a set (lane, wick, colour...).
static func mark(b: Button, chosen: bool) -> void:
	if chosen:
		b.add_theme_stylebox_override("normal", box(Color(0.2, 0.17, 0.09, 0.96), GOLD, 3))
		b.add_theme_color_override("font_color", Color("#FFE9A8"))
	else:
		b.add_theme_stylebox_override("normal", box(Color(0.05, 0.07, 0.13, 0.92), Color(GOLD, 0.35), 2))
		b.add_theme_color_override("font_color", DIM)


static func rule(parent: Node, pos: Vector2, width: float) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(GOLD, 0.45)
	r.position = pos
	r.size = Vector2(width, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


static func root(parent: Node) -> Control:
	var c := Control.new()
	c.size = Vector2(1920, 1080)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


static func shade(parent: Node, alpha: float = 0.6) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.01, 0.02, 0.05, alpha)
	r.size = Vector2(1920, 1080)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(r)
	return r


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
