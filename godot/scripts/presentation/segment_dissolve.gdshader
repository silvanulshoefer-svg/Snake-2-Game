shader_type canvas_item;
render_mode unshaded;

uniform sampler2D segment_order : filter_nearest, repeat_disable;
uniform vec3 grid_x;
uniform vec3 grid_y;
uniform float progress = 0.0;
uniform vec4 rim : source_color = vec4(1.0, 0.75, 0.5, 1.0);
varying vec2 cell_position;

void vertex() {
	vec3 world = vec3((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy, 1.0);
	cell_position = vec2(dot(grid_x, world), dot(grid_y, world));
}
void fragment() {
	vec2 dimensions = vec2(textureSize(segment_order, 0));
	vec2 cell = floor(cell_position);
	if (all(greaterThanEqual(cell, vec2(0.))) && all(lessThan(cell, dimensions))) {
		vec4 segment = texture(segment_order, (cell + .5) / dimensions);
		// Broad ink chips, followed by a fine bright edge. The pattern stays fixed in space.
		vec2 chip = floor(cell_position * 10.);
		float grain = fract(sin(dot(chip, vec2(17.1, 43.3))) * 1727.13);
		float cut = progress - (.13 + .55 * segment.r + grain * .18);
		float edge = smoothstep(-.065, -.015, cut) * (1. - smoothstep(0., .035, cut));
		COLOR.rgb = mix(COLOR.rgb, rim.rgb, edge * segment.a * .90);
		COLOR.a *= 1. - segment.a * smoothstep(-.015, .045, cut);
	}
}
