shader_type canvas_item;
render_mode unshaded;

uniform vec2 player_px = vec2(360.0, 640.0);
uniform float radius_px = 54.0;
uniform float softness_px = 28.0;
uniform vec4 fog_color : source_color = vec4(0.02, 0.05, 0.06, 0.92);

void fragment() {
	float dist = distance(FRAGCOORD.xy, player_px);
	float visible = 1.0 - smoothstep(radius_px, radius_px + softness_px, dist);
	COLOR = vec4(fog_color.rgb, fog_color.a * (1.0 - visible));
}
