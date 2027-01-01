shader_type spatial;
// One whole attacker, or what is left of one. Arms, legs and the rest are bent
// here, so that a horde of them costs no more than a few. See HordeLooks.
//
// COLOR.a says what mark there is, as in the skin of the other dummies. UV2.x is
// how rough it is. UV2.y is the number of the part, with 32 added for what gets
// the color of this one, and 64 for what glows.

uniform vec3 pivots[11];
uniform vec3 middles[11];
// Of a part on the ground.
uniform float thick = 0.09;
uniform float fall = 18.0;
uniform vec3 glow = vec3(1.0, 0.3, 0.06);
// As it is, like all the colors of a dummy.
uniform vec3 skin = vec3(0.8);

const int HIPS = 0;
const int TORSO = 1;
const int HEAD = 2;
const int ARM_L = 3;
const int FOREARM_L = 4;
const int ARM_R = 5;
const int FOREARM_R = 6;
const int THIGH_L = 7;
const int SHIN_L = 8;
const int THIGH_R = 9;
const int SHIN_R = 10;
const int PARENT[11] = {-1, 0, 1, 1, 3, 1, 5, -1, 7, -1, 9};

// As in HordeLooks.
const int WALK = 0;
const int SWING = 1;
const int FLY = 2;
const int THROWN = 3;
const int BURST = 4;
const int CARRY = 5;
const int AIM = 6;
const int SHIELD = 7;

const vec3 BLACK = vec3(0.12, 0.12, 0.13);
const vec3 WHITE = vec3(0.95);
const vec2 STROKE = vec2(0.62, 0.18);

varying vec3 paint;
varying float is_lit;
varying float flash;
// Rockets that are about to come out.
varying float heat;

float random(float seed) {
	return fract(sin(seed * 12.9898) * 43758.5453);
}

mat3 turned(vec3 a) {
	vec3 c = cos(a);
	vec3 s = sin(a);
	mat3 x = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x));
	mat3 y = mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y));
	mat3 z = mat3(vec3(c.z, s.z, 0.0), vec3(-s.z, c.z, 0.0), vec3(0.0, 0.0, 1.0));
	return y * x * z;
}

// How a joint is bent: forwards, to the side and around.
vec3 bend(int part, int mode, float phase, float share, float seed) {
	float side = part == ARM_L || part == FOREARM_L || part == THIGH_L || part == SHIN_L ? 1.0 : -1.0;
	float stride = sin(phase) * side;
	bool is_running = mode == WALK || mode == CARRY || mode == SHIELD;
	float effort = is_running ? share : mode == SWING || mode == AIM ? 0.0 : 0.3;
	if (part == THIGH_L || part == THIGH_R) {
		if (mode == FLY) return vec3(-0.45 + 0.25 * sin(phase * 0.7 + side), 0.0, 0.12 * side);
		if (mode == THROWN) return vec3(1.1 * sin(phase * 2.1 + side * 1.3), 0.0, -0.5 * side);
		if (mode == SWING) return vec3(0.3 * side, 0.0, -0.08 * side);
		return vec3(stride * 0.95 * effort, 0.0, 0.0);
	}
	if (part == SHIN_L || part == SHIN_R) {
		if (mode == FLY) return vec3(-0.7, 0.0, 0.0);
		if (mode == THROWN) return vec3(-0.8 + 0.7 * sin(phase * 2.6 + side), 0.0, 0.0);
		return vec3(-(0.25 + 0.95 * max(0.0, cos(phase) * -side)) * effort, 0.0, 0.0);
	}
	if (part == TORSO) {
		if (mode == SWING) return vec3(-0.25 * sin(share * PI), mix(-0.7, 0.8, smoothstep(0.25, 0.6, share)) * (1.0 - smoothstep(0.75, 1.0, share)), 0.0);
		if (mode == FLY) return vec3(-0.3, 0.0, 0.1 * sin(phase * 0.5));
		if (mode == THROWN) return vec3(0.4 * sin(phase * 1.7), 0.0, 0.3);
		if (mode == AIM) return vec3(0.0, 0.18, 0.0);
		return vec3(-0.16 * effort, 0.14 * sin(phase) * effort, 0.05 * cos(phase));
	}
	if (part == HEAD) return vec3(0.1 + 0.06 * sin(phase * 2.0), mode == SWING ? -0.3 * sin(share * PI) : 0.1 * sin(phase * 0.5 + seed), 0.14 * sin(phase + seed));
	if (part == ARM_L || part == ARM_R) {
		if (mode == CARRY) return vec3(2.85 + 0.06 * sin(phase * 2.0), 0.0, -0.1 * side);
		if (mode == SHIELD && part == ARM_L) return vec3(1.15, 0.0, 0.35);
		if (mode == FLY) return vec3(0.35 + 0.15 * sin(phase + side), 0.0, -0.75 * side);
		if (mode == THROWN) return vec3(2.0 * sin(phase * 1.9 + side * 2.0), 0.0, -1.2 * side);
		if (mode == AIM) return part == ARM_R ? vec3(1.5 * smoothstep(0.0, 0.35, share), 0.0, 0.0) : vec3(0.25, 0.0, -0.15);
		if (mode == SWING) {
			// Up and back first, and then right through.
			float back = smoothstep(0.0, 0.3, share) * (1.0 - smoothstep(0.35, 0.55, share));
			float out_ = smoothstep(0.35, 0.55, share) * (1.0 - smoothstep(0.75, 1.0, share));
			return part == ARM_R ? vec3(0.5 + 2.1 * back + 0.9 * out_, 0.0, -0.4 * back) : vec3(0.9, 0.0, 0.1);
		}
		// Some can't wait to get their hands on something, others just flail.
		if (seed > 0.55) return vec3(1.5 + 0.25 * sin(phase + side), 0.0, -0.1 * side) * (0.35 + 0.65 * effort);
		return vec3(-stride * 0.9 * effort, 0.0, -0.18 * side);
	}
	if (part == FOREARM_L || part == FOREARM_R) {
		if (mode == CARRY) return vec3(0.15, 0.0, 0.0);
		if (mode == SHIELD && part == FOREARM_L) return vec3(0.75, 0.0, 0.0);
		if (mode == FLY) return vec3(0.5, 0.0, 0.0);
		if (mode == THROWN) return vec3(1.0 + 0.8 * sin(phase * 2.4 + side), 0.0, 0.0);
		if (mode == AIM) return part == ARM_R || part == FOREARM_R ? vec3(0.0) : vec3(0.5, 0.0, 0.0);
		if (mode == SWING) return vec3(part == FOREARM_R ? mix(1.3, 0.1, smoothstep(0.35, 0.55, share)) : 1.4, 0.0, 0.0);
		return vec3(0.5 + 0.35 * effort, 0.0, 0.0);
	}
	return vec3(0.0);
}

void vertex() {
	int packed = int(UV2.y + 0.5);
	int part = packed & 31;
	is_lit = (packed & 64) != 0 ? 1.0 : 0.0;
	float phase = INSTANCE_CUSTOM.x;
	heat = 0.0;
	// What it is up to, and a number of its own behind the point.
	int mode = int(INSTANCE_CUSTOM.y + 0.01);
	float share = INSTANCE_CUSTOM.z;
	float seed = fract(INSTANCE_CUSTOM.y + 0.01) * 1.25;
	flash = mode == BURST ? 0.0 : INSTANCE_CUSTOM.w;
	paint = (packed & 32) != 0 ? skin * (0.86 + 0.2 * seed) : COLOR.rgb;
	vec3 place = VERTEX;
	vec3 normal = NORMAL;
	float size = length(MODEL_MATRIX[1].xyz);
	if (mode == BURST) {
		if (is_lit > 0.5) {
			place = middles[part];
		}
		float luck = phase + float(part) * 1.7;
		vec3 loose = vec3(random(luck) - 0.5, 0.0, random(luck + 0.3) - 0.5);
		float angle = INSTANCE_CUSTOM.w * TAU;
		vec3 speed = (loose * 7.0 + vec3(sin(angle), 0.0, cos(angle)) * (1.5 + 6.0 * random(luck + 0.9)) + vec3(0.0, 3.0 + 4.5 * random(luck + 0.6), 0.0)) / size;
		float pull = fall / size;
		float high = middles[part].y + MODEL_MATRIX[3].y / size - thick;
		float lands = (speed.y + sqrt(max(speed.y * speed.y + 2.0 * pull * high, 0.0))) / pull;
		float flies = min(share, lands);
		vec3 along = speed * flies;
		along.y -= 0.5 * pull * flies * flies;
		float after = max(share - lands, 0.0);
		// One more hop.
		float hop = speed.y * 0.3;
		float hops = min(after, 2.0 * hop / pull);
		along += vec3(speed.x, 0.0, speed.z) * 0.35 * hops;
		along.y += hop * hops - 0.5 * pull * hops * hops;
		vec3 axis = vec3(random(luck + 1.1), random(luck + 1.2), random(luck + 1.3)) * 2.0 - 1.0;
		mat3 spin = turned(axis * 9.0 * (flies + hops * 0.5));
		float here = 1.0 - smoothstep(2.3, 2.8, share);
		place = middles[part] + spin * (place - middles[part]) * here + along;
		normal = spin * normal;
	} else {
		int joint = part;
		for (int i = 0; i < 3 && joint >= 0; i++) {
			mat3 turn = turned(bend(joint, mode, phase, share, seed));
			place = pivots[joint] + turn * (place - pivots[joint]);
			normal = turn * normal;
			joint = PARENT[joint];
		}
		if (is_lit > 0.5 && mode == AIM && part == FOREARM_R) {
			heat = smoothstep(0.1, 0.7, share) * (0.75 + 0.25 * sin(share * share * 60.0));
			place += normal * 0.07 * heat;
		}
		if (is_lit > 0.5 && mode == FLY && part == TORSO) {
			// Flames flicker.
			place.y -= (0.12 + 0.1 * sin(phase * 9.0 + place.x * 40.0)) * step(place.y, pivots[TORSO].y);
		}
		if (mode != FLY && mode != THROWN) {
			place.y += 0.05 * abs(cos(phase)) * share;
		}
	}
	VERTEX = place;
	NORMAL = normal;
}

void fragment() {
	vec2 soft = fwidth(UV) * 0.7 + 0.005;
	vec3 color = paint;
	if (UV2.y < 63.5 && COLOR.a < 0.25) {
		float edge = max(soft.x, soft.y);
		float inside = 1.0 - smoothstep(1.0 - edge, 1.0 + edge, length(UV));
		vec2 a = abs(UV) - STROKE;
		vec2 b = abs(UV) - STROKE.yx;
		float plus = max(1.0 - smoothstep(-edge, edge, max(a.x, a.y)), 1.0 - smoothstep(-edge, edge, max(b.x, b.y)));
		color = mix(BLACK, WHITE, inside * (1.0 - plus));
	} else if (UV2.y < 63.5 && COLOR.a < 0.75) {
		vec2 inside = 1.0 - smoothstep(1.0 - soft, 1.0 + soft, abs(UV));
		vec2 side = smoothstep(-soft, soft, UV);
		float is_light = mix(side.y, 1.0 - side.y, 1.0 - side.x);
		color = mix(paint, mix(BLACK, WHITE, is_light), inside.x * inside.y);
	} else if (is_lit < 0.5) {
		METALLIC = UV.x;
	}
	ALBEDO = mix(color, vec3(1.0, 0.25, 0.15), flash * 0.75);
	EMISSION = is_lit * mix(glow * 1.6, vec3(1.0, 0.8, 0.35) * 5.0, heat) + vec3(1.0, 0.2, 0.1) * flash * 0.25;
	ROUGHNESS = UV2.x;
}
