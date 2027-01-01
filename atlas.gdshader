shader_type canvas_item;
render_mode unshaded;

// The world map's paper: relief, water and the zone each site controls.
// atlas.gd repeats zone_warp and the nearest-site rule to name a tapped spot.
uniform sampler2D coarse : filter_linear_mipmap, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap, repeat_disable;
uniform vec4 coarse_rect; // World origin and span in metres.
uniform vec4 detail_rect;
uniform vec2 focus;       // World point at the center of the screen.
uniform float zoom;       // Pixels per metre.
uniform vec2 extent;      // Screen size in pixels.
uniform vec4 sites[16];   // World x and z, state, territory.
uniform int chosen = -1;
uniform float beat;

// The MARKER COLORS setting can change these.
uniform vec3 held_tone = vec3(.93, .20, .13);
uniform vec3 freed_tone = vec3(.16, .86, .70);
uniform vec3 home_tone = vec3(.30, .74, 1.0);
const vec3 UNSEEN = vec3(.42, .49, .54);

float within(vec2 p) {
	vec2 a = p - detail_rect.xy;
	vec2 b = detail_rect.xy + detail_rect.zw - p;
	return smoothstep(0.0, 5.0, min(min(a.x, a.y), min(b.x, b.y)));
}

float height_at(vec2 p) {
	float far = textureLod(coarse, (p - coarse_rect.xy) / coarse_rect.zw, 0.0).r;
	float near = texture(detail, (p - detail_rect.xy) / detail_rect.zw).r;
	return mix(far, near, within(p));
}

float hash(vec2 p) {
	p = fract(p * vec2(.1031, .1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec2 zone_warp(vec2 p, bool south) {
	if (south) {
		return p + vec2(4.2 * sin(p.y * .083 + 1.3) + 1.8 * sin(p.y * .21 + p.x * .07),
			4.2 * sin(p.x * .079 + .7) + 1.8 * sin(p.x * .19 - p.y * .08));
	}
	return p + vec2(170.0 * sin(p.y * .0021 + 1.3) + 75.0 * sin(p.y * .0053 + p.x * .0017),
		170.0 * sin(p.x * .0019 + .7) + 75.0 * sin(p.x * .0047 - p.y * .0023));
}

vec3 paint(int state) {
	return state == 1 ? held_tone : (state == 2 ? freed_tone : (state == 3 ? home_tone : UNSEEN));
}

void fragment() {
	vec2 pixel = UV * extent;
	vec2 p = focus + (pixel - extent * .5) / zoom;
	bool south = p.x > detail_rect.x && p.y > detail_rect.y
		&& p.x < detail_rect.x + detail_rect.z && p.y < detail_rect.y + detail_rect.w;
	float close = within(p);

	// Relief. The step never drops below one height cell.
	float reach = max(mix(20.0, .9, close), 1.2 / zoom);
	float h = height_at(p);
	vec2 slope = vec2(height_at(p + vec2(reach, 0.0)) - height_at(p - vec2(reach, 0.0)),
		height_at(p + vec2(0.0, reach)) - height_at(p - vec2(0.0, reach))) / (2.0 * reach);
	float steep = max(length(slope), .0004);
	vec3 normal = normalize(vec3(-slope.x, mix(.30, .42, close), -slope.y));
	float light = clamp(dot(normal, normalize(vec3(-.62, .66, -.42))), 0.0, 1.0);
	float coast = h / steep * zoom; // Pixels to the shoreline, negative at sea.
	float land = smoothstep(-.8, .8, coast);

	// The zone that owns this point, and the distance to its closest border.
	vec2 q = zone_warp(p, south);
	// The islands east of the strait never share a border with the mainland.
	int first = south ? (p.x > -34.5 ? 0 : 4) : 11;
	int last = south ? (p.x > -34.5 ? 3 : 10) : 15;
	int owner = first;
	float nearest = 1e12;
	for (int i = first; i <= last; i++) {
		float d = distance(q, sites[i].xy);
		if (d < nearest) {
			nearest = d;
			owner = i;
		}
	}
	float edge = 1e6;
	float along = 0.0;
	int next = owner;
	for (int i = first; i <= last; i++) {
		if (i == owner) continue;
		vec2 a = sites[owner].xy;
		vec2 way = normalize(sites[i].xy - a);
		vec2 middle = (a + sites[i].xy) * .5;
		float d = dot(middle - q, way);
		if (d < edge) {
			edge = d;
			next = i;
			along = dot(q - middle, vec2(-way.y, way.x));
		}
	}
	float border = edge * zoom;
	int state = int(sites[owner].z + .5);
	vec3 tint = paint(state);

	// Water, with soft bands that follow the shore.
	float depth = mix(h, h * 4.3, close);
	vec3 sea = mix(vec3(.030, .094, .133), vec3(.075, .235, .286), smoothstep(-26.0, -3.0, depth));
	sea = mix(sea, vec3(.17, .43, .46), smoothstep(-5.0, 0.0, depth) * .75);
	// The height maps meet in deep water. Bands stay on the shelf, clear of the seam.
	float shelf = smoothstep(-23.0, -15.0, depth);
	float band = abs(fract(-coast / 13.0) - .5) * 2.0;
	sea += vec3(.10, .17, .18) * smoothstep(.80, .98, band) * smoothstep(-46.0, -4.0, coast) * shelf;
	float cell = zoom < .30 ? 1000.0 : (zoom < 1.2 ? 100.0 : 50.0);
	vec2 grid = abs(fract(p / cell + .5) - .5) * cell * zoom;
	sea += vec3(.030, .050, .058) * (1.0 - smoothstep(.4, 1.3, min(grid.x, grid.y)));

	// Land, from beach to summit.
	float rise = mix(h / 300.0, h / 17.0, close);
	vec3 ground = mix(vec3(.62, .57, .40), vec3(.37, .43, .28), smoothstep(.0, .055, rise));
	ground = mix(ground, vec3(.45, .45, .33), smoothstep(.10, .34, rise));
	ground = mix(ground, vec3(.58, .54, .47), smoothstep(.34, .72, rise));
	ground = mix(ground, vec3(.84, .82, .77), smoothstep(.78, 1.12, rise));
	ground *= .90 + .20 * grain(p * mix(.021, .55, close));
	ground *= mix(.34, 1.42, light);
	float spacing = mix(zoom < .30 ? 40.0 : 20.0, 2.0, close);
	float contour = abs(fract(h / spacing - .5) - .5) * spacing / steep * zoom;
	ground *= 1.0 - .20 * (1.0 - smoothstep(.3, 1.3, contour)) * smoothstep(4.0, 9.0, spacing / steep * zoom);

	// A zone is a tint that deepens toward its border and its shore.
	// Only low ground can be near the shore, so valleys keep clear of the rim.
	float inland = mix(smoothstep(9.0, 20.0, h), smoothstep(1.3, 2.8, h), close);
	float rim = min(border, max(coast, 0.0) + inland * 400.0);
	float glow = exp(-rim / 24.0);
	if (state == 0) {
		float cloud = grain(p * zoom * .012 + 4.0) * .6 + grain(p * zoom * .031) * .4;
		vec3 veil = mix(vec3(.105, .145, .170), vec3(.215, .265, .295), cloud);
		ground = mix(vec3(dot(ground, vec3(.33))) * vec3(.62, .70, .76), veil, .66);
		ground = mix(ground, tint, glow * .22);
	} else {
		// Freed land keeps its own colours. Held land turns red.
		float shade = dot(ground, vec3(.30, .50, .20));
		if (state != 1) ground = mix(ground, tint * (.16 + 1.15 * shade), .12 + .50 * glow);
		else {
			ground = mix(ground, tint * (.10 + 1.42 * shade), .54 + .32 * glow);
			float hatch = abs(fract((pixel.x + pixel.y) / 13.0) - .5) * 2.0;
			ground = mix(ground, tint * .72, smoothstep(.70, .92, hatch) * .17);
		}
	}
	if (owner == chosen) ground = ground * 1.16 + tint * .05;

	// Solid lines part territories. Dashes part the sites inside one.
	bool frontier = int(sites[next].w + .5) != int(sites[owner].w + .5);
	float gate = south || p.x < detail_rect.x || p.x > detail_rect.x + detail_rect.z ? 1e6 : (detail_rect.y - p.y) * zoom;
	if (gate > 0.0 && gate < border) {
		border = gate;
		frontier = true;
	}
	float casing = 1.0 - smoothstep(frontier ? 3.0 : 1.6, frontier ? 4.4 : 2.8, border);
	ground = mix(ground, vec3(.035, .055, .068), casing * .72);
	float dash = frontier ? 1.0 : smoothstep(.34, .42, abs(fract(along * zoom / 17.0) - .5) * 2.0);
	float line = (1.0 - smoothstep(frontier ? 1.5 : .6, frontier ? 2.4 : 1.4, border)) * dash;
	ground = mix(ground, frontier ? vec3(.98, .93, .80) : mix(tint, vec3(1.0), .55), line * .94);
	if (owner == chosen) {
		float trace = 1.0 - smoothstep(1.4, 2.6, abs(rim - 5.5));
		ground = mix(ground, vec3(1.0, .80, .40), trace * (.80 + .20 * sin(beat * 3.2)));
	}

	vec3 color = mix(sea, ground, land);
	float shore = 1.0 - smoothstep(.7, 1.9, abs(coast));
	color = mix(color, state == 0 ? vec3(.46, .54, .58) : mix(tint, vec3(1.0, .96, .86), .62), shore * .90);
	color += tint * (state == 0 ? .05 : .22) * exp(min(coast, 0.0) / 11.0) * (1.0 - land) * shelf;
	vec2 rimward = UV - .5;
	color *= 1.0 - .46 * smoothstep(.16, .62, dot(rimward, rimward) * 1.25);
	COLOR = vec4(color, 1.0);
}
