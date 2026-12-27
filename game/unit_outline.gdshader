// Pinta la silueta del dibujo de un color liso: es el contorno del bando.
// unit.gd marca las copias del contorno sumando 8 al rojo del color; el resto se dibuja igual que siempre.
shader_type canvas_item;

varying flat float outline;
varying flat vec3 side;

void vertex() {
	outline = step(6.0, COLOR.r);
	side = COLOR.rgb - vec3(8.0 * outline, 0.0, 0.0);
}

void fragment() {
	if (outline > 0.5) {
		COLOR = vec4(side, smoothstep(0.3, 0.7, texture(TEXTURE, UV).a));
	}
}
