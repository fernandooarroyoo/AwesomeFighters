extends CharacterBody3D

signal expulsado

const HIT_FLASH_SHADER := preload("res://shaders/flash_hit.gdshader") # ajusta la ruta

# --- Movimiento ---
@export var velocidad := 5.0
@export var velocidad_giro := 10.0

# --- Nombres de las animaciones ---
@export_group("Animaciones")
@export var anim_quieto := "CharacterArmature|Idle"
@export var anim_andar := "CharacterArmature|Walk"
@export var anim_atacar := "CharacterArmature|Punch"
@export var anim_golpeado := "CharacterArmature|HitReact" 
@export var tiempo_mezcla := 0.2
@export var velocidad_anim_andar := 1.5   
@export var velocidad_anim_ataque := 1.0

# --- Golpes recibidos ---
@export_group("Golpes recibidos")
@export var fuerza_empuje := 5.0     # velocidad horizontal del empujón
@export var salto_empuje := 2.0      # pequeño salto hacia arriba al recibir el golpe
@export var friccion_suelo := 20.0   # cuánto frena en el suelo
@export var friccion_aire := 2.0     # cuánto frena en el aire (poco, para que salga volando)
@export var tiempo_aturdido := 0.4   # tiempo sin poder moverse tras el golpe
@export var altura_eliminado := -3.0 # por debajo de esta altura, está fuera
@export var fuerza_shake := 1
@export var duracion_hit_stop := 0.08
@export var sonido_golpe : AudioStreamPlayer

# --- Flash ---
@export_group("Flash")
@export var flash_color := Color.WHITE
@export var flash_mantener := 0.05
@export var flash_desvanecer := 0.12

# --- Nodos ---
@export_group("Nodos")
@export var modelo: Node3D
@export var anim: AnimationPlayer
@export var forma_hitbox: CollisionShape3D 

#---Ganar
@export var nombre_mostrado := "AZUL"

var atacando := false
var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _expulsado := false

var _aturdido := 0.0
var _posicion_inicial: Vector3
var _mallas: Array[MeshInstance3D] = []
var _flash_tween: Tween


func _ready() -> void:
	anim.animation_finished.connect(_on_animacion_terminada)
	anim.play(anim_quieto)
	_posicion_inicial = global_position
	_preparar_flash()


func _physics_process(delta: float) -> void:
	# Gravedad
	if not is_on_floor():
		velocity.y -= gravedad * delta

	# Si está aturdido no controla al personaje: solo se frena
	if _aturdido > 0.0:
		_aturdido -= delta
		_frenar(delta)
	else:
		_mover(delta)

	move_and_slide()

	# Fuera del tatami
	if global_position.y < altura_eliminado:
		_eliminar()


# ---------------------------------------------------------
#  MOVIMIENTO Y ATAQUE
# ---------------------------------------------------------

func _mover(delta: float) -> void:
	# Ataque
	if Input.is_action_just_pressed("atacar") and not atacando:
		atacar()

	# Leer dirección de movimiento
	var entrada := Input.get_vector("izquierda", "derecha", "arriba", "abajo")
	var direccion := Vector3(entrada.x, 0, entrada.y)

	# Mientras ataca no se mueve
	if atacando:
		direccion = Vector3.ZERO

	if direccion != Vector3.ZERO:
		velocity.x = direccion.x * velocidad
		velocity.z = direccion.z * velocidad
		# Girar el modelo hacia donde se mueve
		var angulo := atan2(direccion.x, direccion.z)
		modelo.rotation.y = lerp_angle(modelo.rotation.y, angulo, velocidad_giro * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, velocidad)
		velocity.z = move_toward(velocity.z, 0, velocidad)

	# Animaciones de movimiento (solo si no está atacando)
	if not atacando:
		if direccion != Vector3.ZERO:
			anim.play(anim_andar, tiempo_mezcla, velocidad_anim_andar)
		else:
			anim.play(anim_quieto, tiempo_mezcla)


func _frenar(delta: float) -> void:
	var friccion := friccion_suelo if is_on_floor() else friccion_aire
	var horizontal := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, friccion * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y


func atacar() -> void:
	atacando = true
	anim.play(anim_atacar, 0.1, velocidad_anim_ataque)


func _on_animacion_terminada(nombre: StringName) -> void:
	if nombre == anim_atacar:
		atacando = false


# ---------------------------------------------------------
#  RECIBIR GOLPES
# ---------------------------------------------------------

func _on_hurtbox_area_entered(area: Area3D) -> void:
	if area.is_in_group("enemy_attack"):
		recibir_golpe(area.owner.global_position)
		sonido_golpe.play()
		


func recibir_golpe(origen: Vector3, fuerza := fuerza_empuje) -> void:
	# Cancelar el ataque si le pegan en mitad del puñetazo
	atacando = false
	if forma_hitbox:
		forma_hitbox.set_deferred("disabled", true)

	# Dirección del empuje: del atacante hacia el jugador
	var dir := global_position - origen
	dir.y = 0.0
	if dir.is_zero_approx():
		dir = -modelo.global_basis.z
	dir = dir.normalized()

	velocity.x = dir.x * fuerza
	velocity.z = dir.z * fuerza
	velocity.y = salto_empuje
	_aturdido = tiempo_aturdido

	# Mirar hacia quien le ha pegado
	modelo.rotation.y = atan2(-dir.x, -dir.z)

	# Animación de recibir golpe
	if anim.has_animation(anim_golpeado):
		anim.play(anim_golpeado, 0.05)
	else:
		anim.play(anim_quieto, 0.05)

	# Juice
	hit_flash()
	get_tree().call_group("camara", "shake", fuerza_shake)
	HitStop.parar(duracion_hit_stop)
	get_tree().call_group("fondo", "impacto", 1.0)


func _eliminar() -> void:
	if _expulsado:
		return
	_expulsado = true
	print(name, " ha sido expulsado del tatami")
	get_tree().call_group("fondo", "caida")
	expulsado.emit()
	queue_free()

# ---------------------------------------------------------
#  FLASH
# ---------------------------------------------------------

func _preparar_flash() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = HIT_FLASH_SHADER
	mat.set_shader_parameter("flash_color", flash_color)
	for m in find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = mat
		_mallas.append(m)


func hit_flash() -> void:
	if _flash_tween:
		_flash_tween.kill()
	_set_flash(1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_interval(flash_mantener)
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, flash_desvanecer)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _set_flash(valor: float) -> void:
	for m in _mallas:
		m.set_instance_shader_parameter("flash_amount", valor)
