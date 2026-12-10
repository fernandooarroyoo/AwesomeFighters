extends Node

@export_file("*.tscn") var escena_ganador := "res://escenas/ganador.tscn"
@export var espera_final := 5.0                    # segundos viendo el fondo rojo
@export var color_telon_final := Color("FFD23F")   # amarillo cómic

var _luchadores: Array[Node] = []
var _terminada := false


func _ready() -> void:
	for l in get_tree().get_nodes_in_group("luchadores"):
		if l.has_signal("expulsado"):
			l.expulsado.connect(_on_expulsado.bind(l))
			_luchadores.append(l)


func _on_expulsado(perdedor: Node) -> void:
	if _terminada:
		return  # si caen los dos, solo cuenta el primero
	_terminada = true

	var ganador: Node = null
	for l in _luchadores:
		if l != perdedor and is_instance_valid(l):
			ganador = l
			break

	Partida.registrar_ganador(ganador)
	print("Gana: ", ganador.name if ganador else "nadie")

	# Fondo en rojo durante toda la espera (un poco más, para que el telón lo tape en rojo)
	get_tree().call_group("fondo", "caida", espera_final + 1.0)

	await get_tree().create_timer(espera_final, true, false, true).timeout
	Transicion.cambiar_escena(escena_ganador, color_telon_final)
