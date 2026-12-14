extends Button

@export var color_fondo := Color("FFD23F")
@export var color_hover := Color("FFE680")
@export var color_texto := Color.BLACK
@export var fuente: Font
@export var tamano_fuente := 56
@export var grosor_borde := 6
@export var sombra := Vector2(8, 8)
@export var inclinacion := 0.15        # skew: le da ese aire dinámico de cómic
@export var escala_hover := 1.08
@export var giro_hover := -2.0         # grados

var _tween: Tween


func _ready() -> void:
	add_theme_stylebox_override("normal", _caja(color_fondo, sombra))
	add_theme_stylebox_override("hover", _caja(color_hover, sombra))
	add_theme_stylebox_override("pressed", _caja(color_hover.darkened(0.1), sombra * 0.3))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	add_theme_stylebox_override("disabled", _caja(color_fondo, sombra))
	

	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color","font_disabled_color"]:
		add_theme_color_override(estado, color_texto)
	add_theme_font_size_override("font_size", tamano_fuente)
	if fuente:
		add_theme_font_override("font", fuente)

	# Que escale y gire desde el centro
	resized.connect(func(): pivot_offset = size / 2.0)
	pivot_offset = size / 2.0

	mouse_entered.connect(_resaltar.bind(true))
	mouse_exited.connect(_resaltar.bind(false))
	#focus_entered.connect(_resaltar.bind(true))   # para mando o teclado, lo hago a futuro
	#focus_exited.connect(_resaltar.bind(false))


func _caja(color: Color, desplazamiento_sombra: Vector2) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = color
	c.border_color = Color.BLACK
	c.set_border_width_all(grosor_borde)
	c.set_corner_radius_all(6)
	c.skew = Vector2(inclinacion, 0.0)
	c.shadow_color = Color.BLACK
	c.shadow_size = 1
	c.shadow_offset = desplazamiento_sombra
	c.content_margin_left = 48
	c.content_margin_right = 48
	c.content_margin_top = 14
	c.content_margin_bottom = 14
	return c


func _resaltar(activo: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var escala := Vector2.ONE * (escala_hover if activo else 1.0)
	_tween.tween_property(self, "scale", escala, 0.2)
	_tween.tween_property(self, "rotation_degrees", giro_hover if activo else 0.0, 0.2)
