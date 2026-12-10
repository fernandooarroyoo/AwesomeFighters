shader_type canvas_item;

uniform vec4 color_telon : source_color = vec4(0.11, 0.12, 0.23, 1.0);
uniform float tamano_puntos = 48.0;     // tamaño de cada celda, en píxeles
uniform float suavidad = 0.35;          // altura de la franja donde los puntos crecen (0-1)
uniform float entrada : hint_range(0.0, 1.0) = 0.0;
uniform float salida : hint_range(0.0, 1.0) = 0.0;

// 0 = el frente aún no ha llegado a esta altura, 1 = ya ha pasado
float frente(float progreso, float altura) {
	float f = progreso * (1.0 + suavidad);
	return clamp((f - altura) / suavidad, 0.0, 1.0);
}

void fragment() {
	float altura = 1.0 - UV.y; // 0 abajo, 1 arriba

	// Rejilla de puntos girada 45º, como en el fondo
	vec2 p = FRAGCOORD.xy;
	const float s = 0.70710678;
	p = mat2(vec2(s, s), vec2(-s, s)) * p;
	vec2 celda = fract(p / tamano_puntos) - 0.5;

	float cubre = frente(entrada, altura) * (1.0 - frente(salida, altura));
	float radio = cubre * 0.75; // con 0.75 el punto llena toda la celda
	float d = length(celda);
	float aa = fwidth(d);
	float punto = (1.0 - smoothstep(radio - aa, radio + aa, d)) * step(0.001, cubre);

	COLOR = vec4(color_telon.rgb, color_telon.a * punto);
}
