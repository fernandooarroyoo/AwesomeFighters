extends Node

var _fin_usec := 0
var _activo := false


func parar(duracion := 0.3, escala := 0.0) -> void:
	# si llega otro golpe durante la pausa, la alarga en vez de cortarla
	_fin_usec = maxi(_fin_usec, Time.get_ticks_usec() + int(duracion * 1_000_000))
	Engine.time_scale = escala
	if _activo:
		return
	_activo = true
	while Time.get_ticks_usec() < _fin_usec:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	_activo = false
