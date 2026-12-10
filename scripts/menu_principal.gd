extends Node3D

@export_file("*.tscn") var escena_juego := "res://Escenas/ArenaBatalla.tscn"

@export_group("Personaje")
@export var personaje: Node3D
@export var anim: AnimationPlayer
@export var anim_quieto := "CharacterArmature|Idle"
@export var anim_jugar := "CharacterArmature|Punch"   # lo que hace al darle a Jugar
@export var balanceo := 0.35                          # cuánto gira a los lados (radianes)

@export_group("Interfaz")
@export var titulo: Control
@export var boton_jugar: Button
@export var boton_salir: Button


func _ready() -> void:
	if anim == null and personaje:
		var encontrados := personaje.find_children("*", "AnimationPlayer", true, false)
		if not encontrados.is_empty():
			anim = encontrados[0]
	if anim:
		anim.play(anim_quieto)

	boton_jugar.pressed.connect(_on_jugar)
	boton_salir.pressed.connect(_on_salir)
	boton_jugar.grab_focus()

	await get_tree().process_frame  # esperar a que el título tenga su tamaño real
	_animar_titulo()


func _process(_delta: float) -> void:
	# El personaje se balancea suavemente mirando a cámara
	if personaje:
		personaje.rotation.y = sin(Time.get_ticks_msec() / 1000.0 * 0.8) * balanceo


func _animar_titulo() -> void:
	titulo.pivot_offset = titulo.size / 2.0
	var t := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(titulo, "rotation_degrees", -2.0, 1.4)
	t.tween_property(titulo, "rotation_degrees", -6.0, 1.4)


func _on_jugar() -> void:
	boton_jugar.disabled = true
	boton_salir.disabled = true
	get_tree().call_group("fondo", "impacto", 1.0)
	if anim and anim.has_animation(anim_jugar):
		anim.play(anim_jugar, 0.1)
	await get_tree().create_timer(0.35).timeout  # que se vea el puñetazo antes del telón
	Transicion.cambiar_escena(escena_juego)


func _on_salir() -> void:
	get_tree().quit()
