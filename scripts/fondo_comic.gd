extends MeshInstance3D

@export var recuperacion := 3.0  # lo rápido que se calman las líneas tras un golpe

# --- Colores normales ---
@export_group("Colores normales")
@export var color_fondo := Color("3861E0")
@export var color_puntos := Color("2442B8")
@export var color_lineas := Color("E0F0FF")

# --- Colores al caer alguien ---
@export_group("Colores caída")
@export var rojo_fondo := Color("D93636")
@export var rojo_puntos := Color("A82424")
@export var rojo_lineas := Color("FFE9A8")
@export var tiempo_entrada := 0.08   # rapidez del cambio a rojo (rápido = más impacto)
@export var tiempo_mantener := 0.8   # cuánto se queda en rojo
@export var tiempo_salida := 0.6     # vuelta suave al azul



var _impacto := 0.0
var _mezcla := 0.0
var _mat: ShaderMaterial
var _tween_color: Tween
var _ultimo_tick := 0


func _ready() -> void:
	_mat = get_active_material(0) as ShaderMaterial
	_ultimo_tick = Time.get_ticks_usec()
	_set_mezcla(0.0)


func impacto(fuerza := 1.0) -> void:
	_impacto = clampf(maxf(_impacto, fuerza), 0.0, 1.0)


func caida(mantener := -1.0) -> void:
	var tiempo := tiempo_mantener if mantener < 0.0 else mantener
	impacto(1.0)
	if _tween_color:
		_tween_color.kill()
	_tween_color = create_tween()
	_tween_color.set_ignore_time_scale(true)
	_tween_color.tween_method(_set_mezcla, _mezcla, 1.0, tiempo_entrada)
	_tween_color.tween_interval(tiempo)
	_tween_color.tween_method(_set_mezcla, 1.0, 0.0, tiempo_salida)\
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


func _set_mezcla(valor: float) -> void:
	_mezcla = valor
	if _mat == null:
		return
	var fondo := color_fondo.lerp(rojo_fondo, valor)
	_mat.set_shader_parameter("color_fondo", fondo)
	_mat.set_shader_parameter("color_puntos", color_puntos.lerp(rojo_puntos, valor))
	_mat.set_shader_parameter("color_lineas", color_lineas.lerp(rojo_lineas, valor))


func _process(_delta: float) -> void:
	# reloj real: sigue funcionando durante el hit stop
	var ahora := Time.get_ticks_usec()
	var delta := (ahora - _ultimo_tick) / 1_000_000.0
	_ultimo_tick = ahora

	_impacto = move_toward(_impacto, 0.0, recuperacion * delta)
	if _mat:
		_mat.set_shader_parameter("impacto", _impacto)
