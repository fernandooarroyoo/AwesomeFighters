extends CharacterBody3D

signal expulsado

const HIT_FLASH_SHADER := preload("res://shaders/flash_hit.gdshader")

# --- MOVIMIENTO ---
@export_group("Movimiento")
@export var velocidad := 3.5
@export var distancia_parada := 1.2   # se para a esta distancia del jugador
@export var evitar_bordes := true     # no camina hacia donde no hay suelo
@export var distancia_borde := 0.6    # cuánto mira por delante para detectar el borde

# --- IA Y ATAQUE ---
@export_group("Ataque")
@export var rango_vision := 6.0         # a esta distancia empieza a mirar al jugador
@export var rango_ataque := 1.6         # a esta distancia lanza el puño
@export var angulo_frente := 45.0       # grados a cada lado de su frente que cuentan como "delante"
@export var velocidad_giro := 6.0
@export var enfriamiento_ataque := 1.2  # segundos entre puñetazos
@export var retraso_golpe := 0.25       # cuándo se activa el puño dentro de la animación
@export var duracion_golpe := 0.15      # cuánto tiempo está activo el puño

# --- ANIMACIONES ---
@export_group("Animaciones")
@export var anim_quieto := "CharacterArmature|Idle"
@export var anim_atacar := "CharacterArmature|Punch"
@export var anim_golpeado := "CharacterArmature|HitReact"
@export var anim_andar := "CharacterArmature|Walk"
@export var velocidad_anim_andar := 1.0
@export var tiempo_mezcla := 0.2
@export var velocidad_anim_ataque := 1.0

# --- AJUSTES GOLPE ---
@export_group("Golpes recibidos")
@export var fuerza_empuje := 5.0     # velocidad horizontal del empujón
@export var salto_empuje := 2.0      # pequeño salto hacia arriba al recibir el golpe
@export var friccion_suelo := 20.0   # cuánto frena en el suelo
@export var friccion_aire := 2.0     # cuánto frena en el aire (poco, para que salga volando)
@export var tiempo_aturdido := 0.4   # tiempo sin poder moverse tras el golpe
@export var altura_eliminado := -3.0 # por debajo de esta altura, está fuera
@export var fuerza_shake := 1.0
@export var duracion_hit_stop := 0.08
@export var sonido_golpe : AudioStreamPlayer

# --- AJUSTES SHADER ---
@export_group("Flash")
@export var flash_color := Color.WHITE
@export var flash_mantener := 0.05
@export var flash_desvanecer := 0.12

# --- NODOS ---
@export_group("Nodos")
@export var modelo: Node3D
@export var anim: AnimationPlayer
@export var forma_hitbox: CollisionShape3D # el CollisionShape3D del puño del enemigo

#--Ganar
@export var nombre_mostrado := "ROJO"

# --- DEPURACIÓN ---
@export_group("Depuración")
@export var depurar := false # escribe en la consola lo que está haciendo la IA

var atacando := false
var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var _aturdido := 0.0
var _enfriamiento := 0.0
var _id_ataque := 0
var _expulsado := false
var _jugador: Node3D
var _mallas: Array[MeshInstance3D] = []
var _flash_tween: Tween


func _ready() -> void:
	# Por si algún campo se queda sin asignar en el Inspector
	if anim == null:
		var encontrados := find_children("*", "AnimationPlayer", true, false)
		if not encontrados.is_empty():
			anim = encontrados[0]
	if modelo == null:
		push_error("Asigna 'Modelo' en el Inspector de " + str(get_path()))

	anim.play(anim_quieto)
	if forma_hitbox:
		forma_hitbox.disabled = true
	_preparar_flash()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravedad * delta

	_enfriamiento = maxf(_enfriamiento - delta, 0.0)

	if _aturdido > 0.0:
		_aturdido -= delta
		_frenar(delta)
	else:
		_pensar(delta)

	move_and_slide()

	if global_position.y < altura_eliminado:
		eliminado()


# ---------------------------------------------------------
#  IA
# ---------------------------------------------------------

func _pensar(delta: float) -> void:
	if atacando:
		_log("atacando...")
		_parar()
		return

	if not is_instance_valid(_jugador):
		_jugador = get_tree().get_first_node_in_group("player")
	if _jugador == null:
		_log("no encuentro a nadie en el grupo 'jugador'")
		_parar()
		anim.play(anim_quieto, tiempo_mezcla)
		return

	var hacia_jugador := _jugador.global_position - global_position
	hacia_jugador.y = 0.0
	var distancia := hacia_jugador.length()

	if distancia > rango_vision:
		_log("jugador fuera de rango_vision (%.2f)" % distancia)
		_parar()
		anim.play(anim_quieto, tiempo_mezcla)
		return

	# Girarse hacia el jugador
	var angulo := atan2(hacia_jugador.x, hacia_jugador.z)
	modelo.rotation.y = lerp_angle(modelo.rotation.y, angulo, velocidad_giro * delta)

	# ¿Puede atacar ya?
	if distancia <= rango_ataque and _esta_delante(hacia_jugador) and _enfriamiento <= 0.0:
		_log("¡ataco! (%.2f)" % distancia)
		_parar()
		atacar()
		return

	# Perseguir
	if distancia > distancia_parada:
		var dir := hacia_jugador / distancia
		if evitar_bordes and not _hay_suelo_delante(dir):
			_log("borde delante, no avanzo")
			_parar()
			anim.play(anim_quieto, tiempo_mezcla)
			return
		_log("persiguiendo (%.2f)" % distancia)
		velocity.x = dir.x * velocidad
		velocity.z = dir.z * velocidad
		anim.play(anim_andar, tiempo_mezcla, velocidad_anim_andar)
	else:
		_log("cerca, esperando (%.2f)" % distancia)
		_parar()
		anim.play(anim_quieto, tiempo_mezcla)


func _parar() -> void:
	velocity.x = move_toward(velocity.x, 0.0, velocidad)
	velocity.z = move_toward(velocity.z, 0.0, velocidad)


func _hay_suelo_delante(dir: Vector3) -> bool:
	var espacio := get_world_3d().direct_space_state
	var desde := global_position + dir * distancia_borde + Vector3.UP * 0.5
	var hasta := desde + Vector3.DOWN * 2.0
	var excluir: Array[RID] = [get_rid()]
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, collision_mask, excluir)
	return not espacio.intersect_ray(consulta).is_empty()


func _esta_delante(hacia_jugador: Vector3) -> bool:
	var frente := modelo.global_basis.z
	frente.y = 0.0
	var minimo := cos(deg_to_rad(angulo_frente))
	return frente.normalized().dot(hacia_jugador.normalized()) >= minimo


func atacar() -> void:
	atacando = true
	_enfriamiento = enfriamiento_ataque
	_id_ataque += 1
	var id := _id_ataque
	anim.play(anim_atacar, 0.1, velocidad_anim_ataque)

	# Activar el puño en el momento del impacto
	await get_tree().create_timer(retraso_golpe / velocidad_anim_ataque, false, true).timeout
	if id != _id_ataque:
		return # le han golpeado mientras atacaba: ataque cancelado
	if forma_hitbox:
		forma_hitbox.set_deferred("disabled", false)

	# Desactivarlo poco después
	await get_tree().create_timer(duracion_golpe / velocidad_anim_ataque, false, true).timeout
	if id != _id_ataque:
		return
	if forma_hitbox:
		forma_hitbox.set_deferred("disabled", true)

	# Terminar el ataque por tiempo (no depende de animation_finished)
	var duracion_anim := 0.5
	if anim.has_animation(anim_atacar):
		duracion_anim = anim.get_animation(anim_atacar).length
	var restante := (duracion_anim - retraso_golpe - duracion_golpe) / velocidad_anim_ataque
	await get_tree().create_timer(maxf(restante, 0.0), false, true).timeout
	if id != _id_ataque:
		return
	atacando = false


func _frenar(delta: float) -> void:
	var friccion := friccion_suelo if is_on_floor() else friccion_aire
	var horizontal := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, friccion * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y


func _log(texto: String) -> void:
	if depurar:
		print("[", name, "] ", texto)


# ---------------------------------------------------------
#  RECIBIR GOLPES
# ---------------------------------------------------------

func _on_hurtbox_area_entered(area: Area3D) -> void:
	if area.is_in_group("player_attack"):
		recibir_golpe(area.owner.global_position)
		sonido_golpe.play()


func recibir_golpe(origen: Vector3, fuerza := fuerza_empuje) -> void:
	# Cancelar el ataque si le pegan en mitad del puñetazo
	atacando = false
	_id_ataque += 1
	if forma_hitbox:
		forma_hitbox.set_deferred("disabled", true)

	# Empuje: del atacante hacia el enemigo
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

	if anim.has_animation(anim_golpeado):
		anim.play(anim_golpeado, 0.05)
	else:
		anim.play(anim_quieto, 0.05)

	# Juice
	hit_flash()
	get_tree().call_group("camara", "shake", fuerza_shake)
	HitStop.parar(duracion_hit_stop)
	get_tree().call_group("fondo", "impacto", 1.0)


func eliminado() -> void:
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
		_flash_tween.kill() # para reiniciar el flash cuando pega muy de seguido
	_set_flash(1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_interval(flash_mantener)
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, flash_desvanecer)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _set_flash(valor: float) -> void:
	for m in _mallas:
		m.set_instance_shader_parameter("flash_amount", valor)
