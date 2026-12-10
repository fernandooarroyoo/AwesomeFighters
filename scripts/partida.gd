extends Node

var ganador_nombre := ""

func registrar_ganador(ganador: Node) -> void:
	ganador_nombre = ""
	if ganador == null:
		return
	ganador_nombre = ganador.nombre_mostrado if "nombre_mostrado" in ganador else ganador.name
