shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec3 head_local = vec3(0.0, 0.42, 0.0);
uniform vec3 body_local = vec3(0.0, -0.12, 0.0);
uniform float r_head = 0.16;
uniform float r_body = 0.2;
uniform float smin_k = 0.5;
uniform float envelope_radius = 1.02;
uniform float envelope_bias = 0.55;
uniform float envelope_smin_k = 0.48;
uniform float axis_radius = 0.38;
uniform float axis_smin_k = 0.42;
uniform float liquid_ripple = 0.45;
uniform float motion = 0.0;
uniform vec4 albedo_color : source_color = vec4(0.32, 0.86, 0.48, 1.0);
uniform float roughness = 0.26;
uniform float metallic = 0.07;
uniform float wobble = 0.0;
uniform float impact_pulse = 0.0;

const int MAX_OBS = 6;
uniform int obstacle_count = 0;
uniform vec4 obstacle_pos_r[MAX_OBS];
uniform vec4 obstacle_normal_push[MAX_OBS];
uniform float obstacle_bulge = 0.3;
uniform float obstacle_radial_scale = 2.0;
uniform float obstacle_max_bulge = 1.2;
// Fracción del rango de influencia: banda donde se acoplan vértices al plano (ripple / SDF vs raycast).
uniform float obstacle_snap_band = 1.0;
// Fuerza del acople al plano (0 = off, 1 = pegar fuerte en la banda).
uniform float obstacle_snap_strength = 1.0;

const int MAX_SUPPORTS = 8;
uniform vec4 support_probes[MAX_SUPPORTS];
uniform float support_droop = 1.0;
uniform float support_droop_max = 2.0;
uniform float support_y_bias_top = 0.6;
uniform float support_y_bias_bottom = -0.6;

varying vec3 v_local;
varying float v_contact;
varying float v_hang;

float smin_poly(float a, float b, float k) {
	if (k < 0.0001) {
		return min(a, b);
	}
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float sdf_sphere(vec3 p, vec3 c, float r) {
	return length(p - c) - r;
}

float sdf_tapered_capsule(vec3 p, vec3 a, vec3 b, float ra, float rb) {
	vec3 pa = p - a;
	vec3 ba = b - a;
	float bl2 = max(dot(ba, ba), 1e-6);
	float h = clamp(dot(pa, ba) / bl2, 0.0, 1.0);
	float r = mix(ra, rb, h);
	return length(pa - ba * h) - r;
}

float sdf_blob(vec3 p) {
	float d1 = sdf_sphere(p, head_local, r_head);
	float d2 = sdf_sphere(p, body_local, r_body);
	float core = smin_poly(d1, d2, smin_k);

	// Main volume: sphere envelope biased toward the body (keeps the "bag with
	// marbles" silhouette at rest).
	vec3 env_c = mix(head_local, body_local, clamp(envelope_bias, 0.0, 1.0));
	float d_env_sphere = sdf_sphere(p, env_c, envelope_radius);

	// Axial connective tube: ensures the blob stays rounded and connected to
	// both marbles no matter how stretched head/body get. Tapered slightly so
	// the body end reads a touch fuller.
	float tilt = clamp((envelope_bias - 0.5) * 1.4, -1.0, 1.0);
	float r_axis_body = axis_radius * (1.0 + tilt * 0.25);
	float r_axis_head = axis_radius * (1.0 - tilt * 0.25);
	float d_axis = sdf_tapered_capsule(p, body_local, head_local, r_axis_body, r_axis_head);

	float d_env = smin_poly(d_env_sphere, d_axis, axis_smin_k);
	return smin_poly(core, d_env, envelope_smin_k);
}

vec3 sdf_normal(vec3 p) {
	vec2 e = vec2(0.0007, 0.0);
	float dx = sdf_blob(p + e.xyy) - sdf_blob(p - e.xyy);
	float dy = sdf_blob(p + e.yxy) - sdf_blob(p - e.yxy);
	float dz = sdf_blob(p + e.yyx) - sdf_blob(p - e.yyx);
	return normalize(vec3(dx, dy, dz));
}

void vertex() {
	v_local = VERTEX;
	v_contact = 0.0;
	v_hang = 0.0;

	vec3 p = VERTEX;
	const float relax = 0.56;
	float rel = sdf_blob(p);
	p -= sdf_normal(p) * rel * relax;
	rel = sdf_blob(p);
	p -= sdf_normal(p) * rel * relax;
	rel = sdf_blob(p);
	p -= sdf_normal(p) * rel * relax;
	rel = sdf_blob(p);
	p -= sdf_normal(p) * rel * relax;
	rel = sdf_blob(p);
	p -= sdf_normal(p) * rel * relax;
	rel = sdf_blob(p);
	p -= sdf_normal(p) * rel * relax;
	rel = sdf_blob(p);
	p -= sdf_normal(p) * rel * relax;

	vec3 p_sdf = p;

	// Environment response: obstacles as half-spaces, clamp + lateral bulge.
	vec3 total_bulge = vec3(0.0);
	float total_t = 0.0;
	for (int i = 0; i < MAX_OBS; i++) {
		if (i >= obstacle_count) { break; }
		vec4 pr = obstacle_pos_r[i];
		vec4 np = obstacle_normal_push[i];
		float range = pr.w;
		float strength = np.w;
		if (range < 0.001 || strength < 0.001) { continue; }
		vec3 op = pr.xyz;
		vec3 on = np.xyz;

		// Clamp vertices past the wall onto the wall plane (no growth, just project).
		float s = dot(p - op, on);
		if (s < 0.0) {
			p -= on * s;
			s = 0.0;
		}

		float tn = 1.0 - clamp(s / range, 0.0, 1.0);
		float rad = distance(p, op);
		float tr = 1.0 - clamp(rad / max(range * obstacle_radial_scale, 0.001), 0.0, 1.0);
		float t = tn * tr * strength;
		t = t * t;
		if (t <= 0.0) { continue; }

		vec3 radv = p - op;
		vec3 tang = radv - on * dot(radv, on);
		float tl = length(tang);
		if (tl > 1e-4) {
			total_bulge += (tang / tl) * t * range * obstacle_bulge;
		}
		total_t += t;
	}
	// Cap the lateral bulge so the overall prop cannot grow past obstacle_max_bulge.
	float bulge_len = length(total_bulge);
	if (bulge_len > obstacle_max_bulge) {
		total_bulge *= obstacle_max_bulge / max(bulge_len, 1e-5);
	}
	p += total_bulge;
	v_contact = clamp(total_t, 0.0, 1.5);

	// Overhang droop: weighted support from XZ probes, pulls unsupported vertices down.
	float sum_w = 0.0;
	float sum_sup = 0.0;
	for (int i = 0; i < MAX_SUPPORTS; i++) {
		vec4 sp = support_probes[i];
		float rinf = sp.w;
		if (rinf < 0.001) { continue; }
		vec2 d2 = p.xz - sp.xy;
		float d = length(d2);
		float w = 1.0 - smoothstep(rinf * 0.25, rinf, d);
		sum_sup += sp.z * w;
		sum_w += w;
	}
	if (sum_w > 0.001) {
		float support = sum_sup / sum_w;
		float lack = clamp(1.0 - support, 0.0, 1.0);
		float y_bias = smoothstep(support_y_bias_top, support_y_bias_bottom, p.y);
		float droop_y = min(lack * support_droop * (0.25 + 0.75 * y_bias), support_droop_max);
		p.y -= droop_y;
		v_hang = lack;
	}

	vec3 n = sdf_normal(p);

	float t_time = TIME * 3.14159265;
	float wb = clamp(wobble, 0.0, 1.0);
	float mv = clamp(motion, 0.0, 1.0);
	float ct = clamp(v_contact, 0.0, 1.0);
	float hg = clamp(v_hang, 0.0, 1.0);
	// Menos ripple cuando hay contacto fuerte: evita separar la superficie del plano.
	float rip_contact_damp = 1.0 - ct * 0.5;
	float rip = liquid_ripple * (0.0035 + wb * 0.008 + mv * 0.005 + ct * 0.004 + hg * 0.006) * rip_contact_damp;
	float w1 = sin(t_time * 1.15 + dot(p, vec3(6.1, 4.4, 3.3))) * rip;
	float w2 = sin(t_time * 0.92 + dot(p, vec3(-3.2, 7.1, 5.0))) * rip * 0.65;
	float w3 = cos(t_time * 1.4 + p.y * 18.0 + p.x * 11.0) * rip * 0.35;
	p += n * (w1 + w2 + w3);

	// Re-acoplar al plano del obstáculo: el ripple y el SDF pueden dejar un hueco
	// frente a suelo/pared. Además compensa el antiguo tope global que alejaba
	// vértices del plano tras el bulge.
	for (int j = 0; j < MAX_OBS; j++) {
		if (j >= obstacle_count) { break; }
		vec4 pr2 = obstacle_pos_r[j];
		vec4 np2 = obstacle_normal_push[j];
		float range2 = pr2.w;
		float strength2 = np2.w;
		if (range2 < 0.001 || strength2 < 0.001) { continue; }
		vec3 op2 = pr2.xyz;
		vec3 on2 = np2.xyz;
		float s2 = dot(p - op2, on2);
		if (s2 < 0.0) {
			p -= on2 * s2;
			continue;
		}
		float band = obstacle_snap_band * range2;
		if (s2 > 0.0 && s2 < band && obstacle_snap_strength > 0.001) {
			float rad2 = distance(p, op2);
			float tr2 = 1.0 - clamp(rad2 / max(range2 * obstacle_radial_scale, 0.001), 0.0, 1.0);
			float fall = 1.0 - clamp(s2 / band, 0.0, 1.0);
			fall *= fall;
			float wsnap = fall * tr2 * strength2;
			wsnap = clamp(wsnap, 0.0, 1.0);
			p -= on2 * s2 * obstacle_snap_strength * wsnap;
		}
	}

	n = sdf_normal(p);
	float n_amp = (0.004 + wb * 0.006 + mv * 0.004 + ct * 0.003 + hg * 0.004) * liquid_ripple * rip_contact_damp;
	n.x += sin(t_time + p.y * 20.0) * n_amp;
	n.y += sin(t_time * 0.8 + p.x * 16.0) * n_amp * 0.75;
	n.z += cos(t_time * 0.7 + p.z * 17.0) * n_amp;
	n = normalize(n);

	VERTEX = p;
	NORMAL = n;
}

void fragment() {
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(NORMAL, v), 0.0, 1.0);
	float fr = pow(1.0 - ndv, 2.05);
	vec3 base = albedo_color.rgb;
	vec3 cool = vec3(0.72, 1.05, 1.12);
	float mv = clamp(motion, 0.0, 1.0);
	float ct = clamp(v_contact, 0.0, 1.0);
	float hg = clamp(v_hang, 0.0, 1.0);
	vec3 tint = mix(base, base * cool, fr * (0.1 + mv * 0.06 + ct * 0.08 + hg * 0.06));
	ALBEDO = tint * (0.62 + 0.38 * fr);
	float wet = mix(roughness * 0.55, roughness + 0.16, ndv);
	ROUGHNESS = clamp(wet + fr * 0.2 - ct * 0.06 - hg * 0.04, 0.02, 1.0);
	METALLIC = clamp(metallic + fr * 0.12 + mv * 0.03, 0.0, 0.32);
	float shim = sin(dot(v_local, vec3(1.7, 2.3, 1.9)) * 5.0 + TIME * 3.0) * 0.5 + 0.5;
	EMISSION = base * (0.035 * fr + impact_pulse * 0.14 + shim * wobble * 0.015 + mv * 0.012 + ct * 0.05 + hg * 0.04);
}
