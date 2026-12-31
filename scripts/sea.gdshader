shader_type spatial;
// The sea round the ship. Two layers of short crests over a long swell, foam where it meets the hull and the quay, her
// reflection, and a wake as strong as she is fast. scripts/harbour.gd says how fast that is, and where the quay is.
uniform vec3 a : source_color = vec3(0.05, 0.29, 0.51);      // deep
uniform vec3 b : source_color = vec3(0.07, 0.35, 0.58);      // and where the swell lifts it to the light
uniform float rough = 0.0;       // 0 calm, 1 choppy, 2 a storm
uniform float run = 0.0;         // how far she has sailed: the water slides aft
uniform float way = 0.0;         // how fast: 0 lying still, 1 full speed
uniform vec4 land = vec4(-1000.0, 0.0, -1000.0, 0.0);        // the edge of the quay, the end of the pier, the edge of the pier, the end of the beach
uniform vec3 cay = vec3(-1000.0, 0.0, 1.0);                  // an island: its middle, and how far across
uniform vec3 paint : source_color = vec3(0.14, 0.24, 0.33);  // her side, as the water shows it
varying vec3 w;

const float C = 7.0;             // down the middle of her
const float FROM = 1.3;          // her stern, at the water
const float TIP = 63.7;          // and her stem
const float SHOULDER = 46.2;

float h(vec2 p) { return fract(sin(dot(mod(p, 289.0), vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float beam(float x) {            // half her width at the waterline
	return (C + 0.08) * (1.0 - pow(clamp((x - SHOULDER) / (TIP - SHOULDER), 0.0, 1.0), 1.55));
}
float crests(vec2 r, vec2 size, float rate, float odds, float fat) {
	// Short curved strokes, level on the screen. They go before they are too small to draw cleanly.
	float row = floor(r.y / size.y);
	vec2 cell = vec2(floor(r.x / size.x + 0.5 * mod(row, 2.0)), row);
	vec2 f = vec2(fract(r.x / size.x + 0.5 * mod(row, 2.0)) - 0.5, fract(r.y / size.y) - 0.5);
	float k = h(cell);
	float px = fwidth(r.y) / size.y;
	float line = abs(f.y - 0.1 * cos(f.x * 9.0) - 0.12 * sin(TIME * rate + k * 6.28));
	float life = smoothstep(0.0, 0.5, sin(TIME * rate * 0.7 + k * 40.0));
	return step(1.0 - odds, h(cell + 5.0)) * life * (1.0 - smoothstep(fat, fat + 0.02 + px, line)) * smoothstep(0.3, 0.16, abs(f.x)) * (1.0 - smoothstep(0.05, 0.12, px));
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 at = w.xz;
	vec2 p = at + vec2(run, 0.0);
	float storm = min(rough, 2.0) * 0.5;
	// the swell: three long waves that never line up, so there is no pattern to see
	float s = sin(dot(p, vec2(0.21, 0.13)) + TIME * 0.5) + sin(dot(p, vec2(-0.12, 0.27)) + TIME * 0.38 + 1.7) + 0.7 * sin(dot(p, vec2(0.34, -0.19)) - TIME * 0.6);
	s = s * 0.5 + (soft(p * 0.16 + TIME * 0.05) - 0.5) * 1.2;
	vec3 c = mix(a, b, smoothstep(-1.3, 1.5, s * (1.0 + 0.5 * storm)));
	vec2 r = vec2(p.x + p.y, (p.y - p.x) * 1.7);
	vec3 light = mix(b * 1.45 + 0.05, vec3(0.85, 0.93, 0.97), 0.18 + 0.5 * storm);
	float fine = crests(r + vec2(TIME * 0.25, 0.0), vec2(3.6, 1.9), 1.0 + rough * 0.5, 0.42 + 0.1 * storm, 0.03 + 0.03 * storm);
	float long_ = crests(r * 0.96 - vec2(TIME * 0.4, 3.0), vec2(11.0, 6.4), 0.7 + rough * 0.4, 0.45 + 0.25 * storm, 0.02 + 0.035 * storm);
	c = mix(c, light, max(fine * 0.42, long_ * 0.5) * (1.0 + 0.6 * storm));

	// shallower by the quay
	float quay = at.x - land.x;
	float pier = length(max(vec2(at.x - land.y, abs(at.y - land.z + 8.0) - 8.0), vec2(0.0)));
	float beach = length(max(vec2(at.x - land.w, at.y - land.z + 16.0), vec2(0.0)));
	float shore = max(min(min(min(quay, pier), beach), length(at - cay.xy) - cay.z), 0.0);
	c = mix(c, b * 1.22 + vec3(0.0, 0.02, 0.01), 0.5 * smoothstep(9.0, 0.0, shore));
	float lap = 0.16 + 0.1 * sin(TIME * 1.1 + (at.x + at.y) * 0.9) + 0.12 * soft(at * 1.3 + TIME * 0.2);
	c = mix(c, vec3(0.86, 0.95, 0.96), 0.75 * (1.0 - smoothstep(lap, lap + 0.1, shore)));

	// how far from her side
	float across = abs(at.y - C);
	float side = across - beam(at.x);
	float d = at.x < FROM ? length(vec2(FROM - at.x, max(across - C, 0.0))) : (at.x > TIP ? length(vec2(at.x - TIP, across)) : side * 0.95);
	float ripple = sin(at.x * 1.9 + at.y * 2.3 + TIME * 1.6) * 0.35 + sin(at.y * 4.1 - at.x * 1.2 - TIME * 1.1) * 0.2;
	c = mix(c, paint, 0.42 * (1.0 - 0.6 * storm) * (1.0 - 0.45 * way) * (1.0 - smoothstep(1.3, 2.5, d + ripple)));

	// foam
	float churn = soft(vec2(p.x * 0.9, at.y * 2.6) + vec2(0.0, TIME * 0.3)) * 0.6 + soft(vec2(p.x * 2.1, at.y * 4.7)) * 0.4;
	float foam = 0.7 * (1.0 - smoothstep(0.1 + 0.12 * churn, 0.24 + 0.12 * churn, d));
	float back = TIP - at.x;       // aft of her stem
	float bite = way * (0.75 + 0.25 * storm);
	if (back > -0.5 && way > 0.01) {
		float thick = 0.25 + 0.018 * back;
		float bow = back * 0.13 + 0.15;      // the bow wave, falling away from her side, and a fainter one behind it
		foam = max(foam, bite * exp(-back * 0.035) * smoothstep(thick, thick * 0.35, abs(side - bow) + (churn - 0.5) * 0.7) * smoothstep(-34.0, 0.0, at.x));
		foam = max(foam, 0.55 * bite * exp(-max(back - 14.0, 0.0) * 0.03) * smoothstep(0.0, 6.0, back - 14.0) * smoothstep(thick, thick * 0.3, abs(side - (back - 14.0) * 0.11) + (churn - 0.5) * 0.8) * smoothstep(-24.0, 0.0, at.x));
		foam = max(foam, bite * (1.0 - smoothstep(0.25, 0.75 + 0.5 * churn, d)) * 0.8);
	}
	float astern = FROM - at.x;
	if (astern > -0.4 && way > 0.01) {
		float wide = 4.6 + 0.1 * astern;
		float trail = 1.0 - smoothstep(wide - 1.6, wide + 0.4, across + (churn - 0.5) * 2.0);
		float fade = exp(-astern / (8.0 + 34.0 * way));
		c = mix(c, b * 1.35 + 0.03, 0.6 * trail * fade * way);                     // the smooth water she leaves
		foam = max(foam, trail * fade * way * smoothstep(0.62 - 0.36 * fade, 0.8 - 0.3 * fade, churn));
		float edge = abs(across - wide - 0.3 * sin(p.x * 0.5));
		foam = max(foam, 0.6 * fade * way * smoothstep(0.5, 0.15, edge + (churn - 0.4) * 0.8));
	}
	c = mix(c, vec3(0.9, 0.96, 0.98), clamp(foam, 0.0, 0.95));
	ALBEDO = c;
	ROUGHNESS = 0.35;
	SPECULAR = 0.25;
}
