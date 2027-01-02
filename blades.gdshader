shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;

#include "res://sky.gdshaderinc"
uniform float shutter_angle = .57;
uniform float chord_ratio = .064;
uniform float sweep_direction = 1.;
uniform float blades = 4.;
uniform float inner = .09;  // Solid blade roots reach out to here.
varying vec2 disk;
varying vec3 rotor_axis;

void vertex(){
 disk = VERTEX.xz * 2.;
 rotor_axis = normalize(MODEL_MATRIX[1].xyz);
}

// Integral of the repeating blade intervals, including across the wrap.
float blade_integral(float angle, float blade_width){
 float spacing = TAU / blades;
 float cycle = floor(angle / spacing);
 return cycle * blade_width + clamp(angle - cycle * spacing, 0., blade_width);
}

void fragment(){
 float radius = length(disk);
 float pixel_width = max(length(dFdx(disk)), length(dFdy(disk)));
 if(radius > 1. + pixel_width || radius < .045) discard;
 // The same chord covers a smaller angle as it approaches the tip.
 float chord = chord_ratio * mix(1.12, .78, smoothstep(.38, .96, radius));
 float blade_width = 2. * atan(.5 * chord / max(radius, .045));
 float shutter = max(shutter_angle, pixel_width / max(radius, .045));
 float phase = atan(disk.y, disk.x) * sweep_direction + blade_width * .5;
 // Weight the leading part of the sweep more heavily. Each interval still
 // contributes the same average coverage, keeping motion legible at distance.
 float leading = shutter * .36;
 float end = blade_integral(phase, blade_width);
 float trail_coverage = (end - blade_integral(phase - shutter, blade_width)) / shutter;
 float leading_coverage = (end - blade_integral(phase - leading, blade_width)) / leading;
 float coverage = mix(trail_coverage, leading_coverage, .47);
 float edge = 1. - smoothstep(1. - pixel_width, 1., radius);
 float root = smoothstep(inner * .5, inner * 1.15, radius);

 // Painted tips occupy the same angular sweep as the blades. Sunlight on the
 // disk changes as the craft banks in the primary and reflected cameras.
 float tip = smoothstep(.9 - pixel_width, .9 + pixel_width, radius);
 float daylight = .48 + .52 * abs(dot(normalize(rotor_axis), sky_sun.xyz));
 ALBEDO = mix(vec3(.031, .039, .043), vec3(.93, .53, .105) * daylight, tip) * mix(sky_light.rgb, vec3(1.), .18);
 ALPHA = clamp(coverage, 0., 1.) * root * edge;
}
