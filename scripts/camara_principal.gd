extends Camera3D

const ESCENA_CAJA := preload("res://Escenas/caja_madera.tscn")
@onready var ray = $RayCast3D

# --- SEGUIMIENTO ---
@export_group("Seguimiento")
@export var tatami: Node3D                   # el nodo del tatami (su origen = centro)
@export var limite_tatami := Vector2(3, 3)   # medio ancho (x) y medio fondo (z) del área a seguir
@export_range(0.0, 1.0) var influencia := 0.5 # 0 = cámara fija, 1 = sigue del todo el punto medio
@export var suavizado := 4.0                 # más alto = reacciona más rápido
@export var altura_minima := -0.5            # por debajo de esto (respecto al tatami) no se sigue

@export_subgroup("Zoom")
@export var separacion_cerca := 1   # a esta distancia o menos, zoom máximo
@export var separacion_lejos := 5   # a esta distancia o más, zoom mínimo
@export var zoom_cerca := 0.85        # 0.85 = un 15 % más cerca que la posición original
@export var zoom_lejos := 1.15        # 1.15 = un 15 % más lejos
@export_subgroup("Encuadre automático")
@export var margen_pantalla := 0.12    # parte de la pantalla que debe quedar libre en cada borde
@export var altura_personaje := 1.8    # para que tampoco se corten las cabezas
@export var velocidad_ajuste := 1.5    # rapidez con la que se aleja o acerca
@export var zoom_maximo := 1.6         # lo máximo que se puede alejar en total

# --- SHAKE ---
@export_group("Shake")
@export var max_desplazamiento := Vector2(0.25, 0.15)
@export var recuperacion := 2.5
@export var velocidad_shake := 25.0
@export var ignorar_time_scale := true



var trauma := 0.0

var _centro: Vector3
var _direccion: Vector3
var _distancia_base: float
var _foco: Vector3
var _zoom := 1.0
var _zoom_extra := 0.0

var _ruido := FastNoiseLite.new()
var _t := 0.0
var _ultimo_tick := 0


func _ready() -> void:
	add_to_group("camara")

	_centro = tatami.global_position if tatami else Vector3.ZERO
	var offset := global_position - _centro
	_direccion = offset.normalized()
	_distancia_base = offset.length()
	_foco = _centro

	_ruido.seed = randi()
	_ruido.frequency = 1.0
	_ultimo_tick = Time.get_ticks_usec()


func _process(delta: float) -> void:
	_seguir(delta)
	_temblar()


func _input(event):
	var mouse_pos = get_viewport().get_mouse_position()
	var from = project_ray_origin(mouse_pos)
	var to = from + project_ray_normal(mouse_pos) * 1000.0
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		ray.global_position = from
		ray.look_at(to)
		ray.target_position = Vector3(0, 0, -1000) # Siempre apunta en su -Z local
		ray.force_raycast_update()
		if ray.is_colliding():
			var objeto = ray.get_collider()
			if objeto.name == "Tatami":
				crear_cubo(ray.get_collision_point())

# ---------------------------------------------------------
#  SEGUIMIENTO
# ---------------------------------------------------------

func _seguir(delta: float) -> void:
	var en_tatami: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group("luchadores"):
		if n is Node3D and n.global_position.y > _centro.y + altura_minima:
			en_tatami.append(n)

	var objetivo := _centro
	var objetivo_zoom := 1.0

	if not en_tatami.is_empty():
		# Punto medio de los luchadores
		var media := Vector3.ZERO
		for n in en_tatami:
			media += n.global_position
		media /= en_tatami.size()

		# Clamp: que nunca se salga del tatami
		media.x = clampf(media.x, _centro.x - limite_tatami.x, _centro.x + limite_tatami.x)
		media.z = clampf(media.z, _centro.z - limite_tatami.y, _centro.z + limite_tatami.y)
		media.y = _centro.y

		# Solo se acerca un poco al punto medio
		objetivo = _centro.lerp(media, influencia)

		# Zoom según lo separados que estén
		if en_tatami.size() >= 2:
			var separacion := _separacion_maxima(en_tatami)
			var t := clampf(inverse_lerp(separacion_cerca, separacion_lejos, separacion), 0.0, 1.0)
			objetivo_zoom = lerpf(zoom_cerca, zoom_lejos, t)

	# Movimiento suave
	var peso := 1.0 - exp(-suavizado * delta)
	_foco = _foco.lerp(objetivo, peso)
	_zoom = lerpf(_zoom, objetivo_zoom, peso)
	if not en_tatami.is_empty():
		_ajustar_encuadre(en_tatami, delta)
	else:
		_zoom_extra = move_toward(_zoom_extra, 0.0, velocidad_ajuste * delta)

	var zoom_total := minf(_zoom + _zoom_extra, zoom_maximo)
	global_position = _foco + _direccion * _distancia_base * zoom_total


func _separacion_maxima(nodos: Array[Node3D]) -> float:
	var maxima := 0.0
	for i in nodos.size():
		for j in range(i + 1, nodos.size()):
			var a := nodos[i].global_position
			var b := nodos[j].global_position
			maxima = maxf(maxima, Vector2(a.x - b.x, a.z - b.z).length())
	return maxima
	
func _ajustar_encuadre(nodos: Array[Node3D], delta: float) -> void:
	var tam := get_viewport().get_visible_rect().size
	var fuera := false     # alguien está demasiado cerca del borde
	var holgado := true    # todos están cómodamente dentro

	for n in nodos:
		for punto in [n.global_position, n.global_position + Vector3.UP * altura_personaje]:
			if is_position_behind(punto):
				fuera = true
				continue
			var p := unproject_position(punto) / tam  # posición en pantalla de 0 a 1
			if p.x < margen_pantalla or p.x > 1.0 - margen_pantalla \
			or p.y < margen_pantalla or p.y > 1.0 - margen_pantalla:
				fuera = true
			if p.x < margen_pantalla * 2.0 or p.x > 1.0 - margen_pantalla * 2.0 \
			or p.y < margen_pantalla * 2.0 or p.y > 1.0 - margen_pantalla * 2.0:
				holgado = false

	if fuera:
		_zoom_extra += velocidad_ajuste * delta
	elif holgado:
		_zoom_extra -= velocidad_ajuste * delta
	_zoom_extra = clampf(_zoom_extra, 0.0, maxf(zoom_maximo - 1.0, 0.0))


# ---------------------------------------------------------
#  SHAKE
# ---------------------------------------------------------

func shake(cantidad := 0.4) -> void:
	trauma = clampf(trauma + cantidad, 0.0, 1.0)


func _temblar() -> void:
	var ahora := Time.get_ticks_usec()
	var delta := (ahora - _ultimo_tick) / 1_000_000.0
	_ultimo_tick = ahora
	if not ignorar_time_scale:
		delta *= Engine.time_scale

	trauma = maxf(trauma - recuperacion * delta, 0.0)
	_t += delta * velocidad_shake

	var fuerza := trauma * trauma
	h_offset = max_desplazamiento.x * fuerza * _ruido.get_noise_2d(_t, 0.0)
	v_offset = max_desplazamiento.y * fuerza * _ruido.get_noise_2d(0.0, _t)


# ---------------------------------------------------------
#  CREAR CUBO
# ---------------------------------------------------------
func crear_cubo(pos):
	
	print("[Posicion instancia]", pos)
	var caja_ins: Node3D = ESCENA_CAJA.instantiate()

	get_tree().current_scene.add_child(caja_ins)
	
	caja_ins.global_position = pos
