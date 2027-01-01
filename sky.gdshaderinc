// The state of the sky, written each frame by heavens.gd.
global uniform vec4 sky_sun;    // Direction to the sun or moon, and daylight from 0 to 1.
global uniform vec4 sky_low;    // Horizon radiance, and cloud cover.
global uniform vec4 sky_high;   // Zenith radiance, and fog.
global uniform vec4 sky_light;  // Light on unshaded effects against a clear afternoon, and lamps lit.
global uniform vec4 sky_glow;   // Radiance around the sun or moon, and starlight.
global uniform vec4 sky_mood;   // Island-wide rain, lightning, sky yaw and cloud drift.

// The sea, the lower sky and distant terrain converge on the same radiance.
vec3 marine_air(vec3 dir) {
 vec3 air=mix(sky_low.rgb*vec3(.192,.337,.408),sky_low.rgb,smoothstep(-.22,.015,dir.y));
 float toward=max(0.,dot(normalize(vec3(dir.x,dir.y*.55,dir.z)+vec3(.00001)),sky_sun.xyz));
 air+=sky_glow.rgb*(.42*pow(toward,5.)+.5*pow(toward,40.))*(1.-.75*sky_high.w);
 return air*(1.+sky_mood.y);
}
