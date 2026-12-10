extends CanvasLayer

const SHADER := preload("res://shaders/transicion_halftone.gdshader")

# Ajustes (edítalos aquí: los Autoload no se ven en el Inspector)
var color_telon := Color("1B1F3B")
var duracion_entrada := 0.6
var duracion_salida := 0.6
var pausa_cubierto := 0.1

var _rect: ColorRect
var _mat: ShaderMaterial
var _ocupado := false


func _ready() -> void:
	layer = 100                               # por encima de toda la interfaz
	process_mode = Node.PROCESS_MODE_ALWAYS   # funciona aunque el juego esté en pausa

	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("color_telon", color_telon)

	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.visible = false
	add_child(_rect)


func cambiar_escena(ruta: String, color := Color(0, 0, 0, 0)) -> void:
	if _ocupado:
		return
	_ocupado = true
	if color.a == 0.0:
		color = color_telon 
	_mat.set_shader_parameter("color_telon", color)
	_rect.visible = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_mat.set_shader_parameter("entrada", 0.0)
	_mat.set_shader_parameter("salida", 0.0)

	# 1. Los puntos tapan la pantalla de abajo a arriba
	await _animar("entrada", duracion_entrada)

	# 2. Cambiar de escena con la pantalla tapada
	get_tree().change_scene_to_file(ruta)
	await get_tree().process_frame
	await get_tree().process_frame  # dar tiempo a que la nueva escena se cargue
	await get_tree().create_timer(pausa_cubierto, true, false, true).timeout

	# 3. Los puntos se retiran, también de abajo a arriba
	await _animar("salida", duracion_salida)

	_rect.visible = false
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ocupado = false


func _animar(parametro: String, duracion: float) -> void:
	var t := create_tween()
	t.set_ignore_time_scale(true)
	t.tween_method(
		func(v: float): _mat.set_shader_parameter(parametro, v),
		0.0, 1.0, duracion
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
