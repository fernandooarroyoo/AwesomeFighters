extends Node3D

@export_file("*.tscn") var escena_menu := "res://escenas/menu_principal.tscn"

@export_group("Personaje")
@export var modelos: Array[Node3D] = []   # los modelos de cada luchador, colocados en la escena
@export var anim_saludo := "CharacterArmature|Wave"
@export var anim_quieto := "CharacterArmature|Idle"
@export var pausa_entre_saludos := 1.5
@export var balanceo := 0.25

@export_group("Interfaz")
@export var titulo: Label
@export var boton_menu: Button
@export var boton_salir: Button

var _anim: AnimationPlayer
var _modelo: Node3D


func _ready() -> void:
	boton_menu.pressed.connect(_on_menu)
	boton_salir.pressed.connect(_on_salir)
	boton_menu.grab_focus()

	_poner_titulo()
	_elegir_ganador()

	await get_tree().process_frame  # esperar a que la interfaz tenga su tamaño real
	_animar_entrada()


func _process(_delta: float) -> void:
	# El ganador se balancea suavemente mirando a cámara
	if _modelo:
		_modelo.rotation.y = sin(Time.get_ticks_msec() / 1000.0 * 0.8) * balanceo


# ---------------------------------------------------------
#  GANADOR
# ---------------------------------------------------------

func _poner_titulo() -> void:
	if Partida.ganador_nombre.is_empty():
		titulo.text = "¡VICTORIA!"
	else:
		titulo.text = "¡%s GANA!" % Partida.ganador_nombre.to_upper()


func _elegir_ganador() -> void:
	# Ocultar y pausar todos los modelos
	for m in modelos:
		m.visible = false
		m.process_mode = Node.PROCESS_MODE_DISABLED

	# Buscar el que se llama como el ganador
	_modelo = null
	var buscado: String = Partida.ganador_nombre.to_upper()
	for m in modelos:
		if String(m.name).to_upper() == buscado:
			_modelo = m
			break

	# Si se abre la escena directamente (F6), usa el primero para poder probarla
	if _modelo == null and not modelos.is_empty():
		_modelo = modelos[0]
	if _modelo == null:
		push_warning("No hay ningún modelo en la lista 'modelos'")
		return

	_modelo.visible = true
	_modelo.process_mode = Node.PROCESS_MODE_INHERIT

	var encontrados := _modelo.find_children("*", "AnimationPlayer", true, false)
	if not encontrados.is_empty():
		_anim = encontrados[0]
		_anim.animation_finished.connect(_on_animacion_terminada)
		_saludar()


func _saludar() -> void:
	if _anim.has_animation(anim_saludo):
		_anim.play(anim_saludo, 0.2,0.3)
	else:
		_anim.play(anim_quieto, 0.2)


func _on_animacion_terminada(nombre: StringName) -> void:
	if nombre != anim_saludo:
		return
	_anim.play(anim_quieto, 0.2)
	await get_tree().create_timer(pausa_entre_saludos).timeout
	if is_instance_valid(_anim):
		_saludar()


# ---------------------------------------------------------
#  ANIMACIÓN DE ENTRADA
# ---------------------------------------------------------

func _animar_entrada() -> void:
	get_tree().call_group("fondo", "impacto", 1.0)

	# Título: aparece de golpe con rebote elástico
	titulo.pivot_offset = titulo.size / 2.0
	titulo.scale = Vector2.ZERO
	var t := create_tween()
	t.tween_property(titulo, "scale", Vector2.ONE, 0.6)\
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(_balancear_titulo)

	# Ganador: crece desde cero con un pequeño rebote
	if _modelo:
		var escala_final: Vector3 = _modelo.scale
		_modelo.scale = Vector3.ZERO
		create_tween().tween_property(_modelo, "scale", escala_final, 0.5)\
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)

	# Botones: aparecen suavemente después
	for b in [boton_menu, boton_salir]:
		b.modulate.a = 0.0
		create_tween().tween_property(b, "modulate:a", 1.0, 0.3).set_delay(0.5)


func _balancear_titulo() -> void:
	var t := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(titulo, "rotation_degrees", 3.0, 1.2)
	t.tween_property(titulo, "rotation_degrees", -3.0, 1.2)


# ---------------------------------------------------------
#  BOTONES
# ---------------------------------------------------------

func _on_menu() -> void:
	boton_menu.disabled = true
	boton_salir.disabled = true
	Transicion.cambiar_escena(escena_menu)


func _on_salir() -> void:
	get_tree().quit()
