shader_type spatial;
render_mode unshaded, cull_disabled;

// --- Colores ---
uniform vec4 color_fondo : source_color = vec4(0.22, 0.38, 0.88, 1.0);
uniform vec4 color_puntos : source_color = vec4(0.14, 0.26, 0.72, 1.0);
uniform vec4 color_lineas : source_color = vec4(0.88, 0.94, 1.0, 1.0);

// --- Halftone ---
uniform float tamano_puntos = 26.0;          // separación entre puntos, en píxeles
uniform float velocidad_puntos = 12.0;       // desplazamiento de la trama
uniform float punto_min : hint_range(0.0, 0.5) = 0.12; // tamaño en el centro
uniform float punto_max : hint_range(0.0, 0.7) = 0.45; // tamaño en los bordes

// --- Líneas de velocidad ---
uniform float numero_lineas = 56.0;
uniform float grosor_lineas : hint_range(0.0, 1.0) = 0.35;
uniform float parpadeo = 8.0;                 // cambios por segundo
uniform float radio_libre : hint_range(0.0, 1.0) = 0.6; // zona central sin líneas
uniform float intensidad : hint_range(0.0, 1.0) = 0.1;  // líneas en reposo

// Lo controla el script al golpear (0 = nada, 1 = máximo)
uniform float impacto : hint_range(0.0, 1.0) = 0.0;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 px = SCREEN_UV * VIEWPORT_SIZE;
	vec2 centro = VIEWPORT_SIZE * 0.5;
	vec2 d = px - centro;
	float dist = length(d) / length(centro); // 0 en el centro, 1 en las esquinas

	// ---- Halftone: rejilla girada 45º, puntos más grandes hacia los bordes ----
	vec2 p = px + vec2(TIME * velocidad_puntos);
	const float s = 0.70710678;
	p = mat2(vec2(s, s), vec2(-s, s)) * p;
	vec2 celda = fract(p / tamano_puntos) - 0.5;
	float radio = mix(punto_min, punto_max, smoothstep(0.0, 1.0, dist));
	float punto = 1.0 - smoothstep(radio - 0.03, radio + 0.03, length(celda));
	vec3 col = mix(color_fondo.rgb, color_puntos.rgb, punto);

	// ---- Líneas de velocidad radiales ----
	float ang = atan(d.y, d.x) / 6.2831853 + 0.5; // 0..1 alrededor del centro
	float idx = floor(ang * numero_lineas);
	float local = fract(ang * numero_lineas);
	float paso = floor(TIME * parpadeo);

	float r_ancho = hash(idx + paso * 7.31);
	float r_visible = hash(idx * 3.17 + paso * 1.93);

	float umbral = mix(intensidad, 1.0, impacto);        // al golpear aparecen casi todas
	float visible = step(r_visible, umbral) * step(0.001,umbral);
	float ancho = grosor_lineas * mix(0.3, 1.0, r_ancho);
	float linea = step(abs(local - 0.5), ancho * 0.5);

	float r_libre = radio_libre * (1.0 - 0.5 * impacto); // al golpear se acercan al centro
	float zona = smoothstep(r_libre, r_libre + 0.25, dist);

	col = mix(col, color_lineas.rgb, linea * visible * zona);
	ALBEDO = col;
}