shader_type spatial;

uniform sampler2D textura_arriba : source_color;
uniform vec4 color_fondo : source_color = vec4(0.75, 0.7, 0.5, 1.0);
uniform vec3 tamano_caja = vec3(1.0, 1.0, 1.0); // pon el mismo "Size" que el BoxMesh

varying vec3 pos_local;
varying vec3 normal_local;

void vertex() {
	pos_local = VERTEX;
	normal_local = NORMAL;
}

void fragment() {
	if (normal_local.y > 0.5) {
		vec2 uv = pos_local.xz / tamano_caja.xz + 0.5;
		ALBEDO = texture(textura_arriba, uv).rgb;
	} else {
		ALBEDO = color_fondo.rgb;
	}
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
