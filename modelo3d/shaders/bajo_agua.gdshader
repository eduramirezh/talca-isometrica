// Bajo el agua (agua.gd): un velo sobre toda la pantalla cuando la cámara está bajo la superficie. Cada píxel se
// funde con el color del agua según lo lejos que está lo que muestra (la hondura de la escena: 1 − e^(−d / alcance)),
// como en un río turbio, donde a 2 m ya casi no se ve. Un QuadMesh de 2 × 2 que el vértice pone en el plano cercano:
// no importa dónde esté el nodo.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_mix, fog_disabled;

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D hondura : hint_depth_texture, filter_nearest;
uniform vec3 color : source_color = vec3(0.25, 0.26, 0.17);
uniform float alcance = 2.4;  // m

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float d = texture(hondura, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float lejos = length(v.xyz / v.w);
	float k = 1.0 - exp(-lejos / alcance);
	vec3 c = textureLod(pantalla, SCREEN_UV, 0.0).rgb;
	ALBEDO = mix(c * vec3(0.75, 0.8, 0.62), color, clamp(k, 0.15, 1.0));
}
