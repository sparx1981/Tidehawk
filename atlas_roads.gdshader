shader_type canvas_item;
render_mode unshaded;

// Every road on the world map in one draw. Vertices are world metres, UV is the
// mitred side vector, COLOR.r the side and COLOR.g marks the southern lanes.
uniform vec2 focus;
uniform float zoom;
uniform vec2 extent;
varying vec3 lane; // Offset from the center line in pixels, half width, fade.

void vertex() {
	float half_width = clamp(zoom * 1.6, .8, 6.5);
	VERTEX = extent * .5 + (VERTEX - focus) * zoom + UV * (half_width + 2.0);
	lane = vec3((COLOR.r * 2.0 - 1.0) * (half_width + 2.0), half_width,
		COLOR.g > .5 ? smoothstep(.34, .46, zoom) : 1.0);
}

void fragment() {
	float off = abs(lane.x);
	float road = clamp(lane.y + .5 - off, 0.0, 1.0);
	float casing = clamp(lane.y + 1.7 - off, 0.0, 1.0) * .62;
	COLOR = vec4(mix(vec3(.05, .08, .08), vec3(.851, .776, .584), road), max(road, casing) * lane.z);
}
