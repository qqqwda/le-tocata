extends RefCounted
## Estilo común de los menús (inicio, pausa, configuración): fuente pixelada sin suavizado,
## verde de terminal como el HUD, botones planos que se marcan con ">" al estar enfocados.

const VERDE := Color(0.35, 1.0, 0.35)
const VERDE_OSCURO := Color(0.18, 0.5, 0.2)
const BLANCO := Color(0.92, 0.92, 0.86)
const GRIS := Color(0.55, 0.58, 0.55)

static var _fuente: Font
static var _tema: Theme


## La interfaz se diseña en 640 x 480, pero la pantalla puede ser más ancha (se estira en
## "expand"). Esto ancla el control al borde o al centro que le queda más cerca, según
## dónde estaba en el diseño, para que el HUD quede pegado a los bordes reales.
static func anclar(c: Control, base := Vector2(640, 480)) -> void:
	var pos := c.position
	var tam := c.size
	var centro := pos + tam * 0.5
	var ax := 0.0
	if centro.x > base.x * 2.0 / 3.0:
		ax = 1.0
	elif centro.x > base.x / 3.0:
		ax = 0.5
	var ay := 0.0
	if centro.y > base.y * 2.0 / 3.0:
		ay = 1.0
	elif centro.y > base.y / 3.0:
		ay = 0.5
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = pos.x - base.x * ax
	c.offset_right = pos.x + tam.x - base.x * ax
	c.offset_top = pos.y - base.y * ay
	c.offset_bottom = pos.y + tam.y - base.y * ay


static func fuente() -> Font:
	if _fuente == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Lucida Console", "Consolas", "Courier New", "monospace"])
		sf.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		sf.hinting = TextServer.HINTING_NONE
		sf.font_weight = 700
		_fuente = sf
	return _fuente


static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font = fuente()
	t.default_font_size = 11
	var vacio := StyleBoxEmpty.new()
	var foco := StyleBoxFlat.new()
	foco.bg_color = Color(0.1, 0.3, 0.1, 0.55)
	for tipo in ["Button", "OptionButton", "CheckBox"]:
		t.set_stylebox("normal", tipo, vacio)
		t.set_stylebox("hover", tipo, foco)
		t.set_stylebox("pressed", tipo, foco)
		t.set_stylebox("focus", tipo, foco)
		t.set_stylebox("hover_pressed", tipo, foco)
		t.set_color("font_color", tipo, BLANCO)
		t.set_color("font_hover_color", tipo, VERDE)
		t.set_color("font_focus_color", tipo, VERDE)
		t.set_color("font_pressed_color", tipo, VERDE)
		t.set_color("font_hover_pressed_color", tipo, VERDE)
		t.set_color("font_outline_color", tipo, Color(0, 0, 0))
		t.set_constant("outline_size", tipo, 3)
	t.set_color("font_color", "Label", BLANCO)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0))
	t.set_constant("outline_size", "Label", 3)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.02, 0.03, 0.02, 0.85)
	panel.border_color = Color(0.25, 0.4, 0.25, 0.9)
	panel.set_border_width_all(1)
	panel.set_content_margin_all(8)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "PopupMenu", panel)
	var barra := StyleBoxFlat.new()
	barra.bg_color = Color(0.12, 0.16, 0.12)
	barra.content_margin_top = 2
	barra.content_margin_bottom = 2
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = VERDE_OSCURO
	t.set_stylebox("slider", "HSlider", barra)
	t.set_stylebox("grabber_area", "HSlider", lleno)
	t.set_stylebox("grabber_area_highlight", "HSlider", lleno)
	_tema = t
	return t


static func boton(texto: String, al_apretar: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(al_apretar)
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func(): b.text = "> " + texto)
	b.focus_exited.connect(func(): b.text = texto)
	return b


static func etiqueta(texto: String, tam := 11, col := BLANCO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", col)
	return l
