// Tiñe del color del equipo solo las zonas casi blancas del arte (poco saturadas y claras).
// El resto (FAD amarillo, hélices verdes, sombras) conserva su color. D-015.
shader_type canvas_item;

uniform vec4 team_color : source_color = vec4(1.0);

void fragment() {
	vec4 c = COLOR;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = mx > 0.001 ? (mx - mn) / mx : 0.0;
	float w = (1.0 - smoothstep(0.08, 0.22, sat)) * smoothstep(0.45, 0.75, mx);
	c.rgb = mix(c.rgb, team_color.rgb * (0.35 + 0.75 * mx), w);
	COLOR = c;
}
