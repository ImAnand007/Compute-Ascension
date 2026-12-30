shader_type spatial;

uniform vec3 tint : source_color;
uniform float weave = 1.0;
instance uniform vec3 upper = vec3(0.0, 0.28, 0.0);
instance uniform vec3 lower = vec3(0.0, -0.28, 0.0);
varying vec3 fabric_point;

void vertex() {
	fabric_point = VERTEX;
	float along = -VERTEX.y;
	float transition = smoothstep(0.41, 0.61, along);
	vec3 upper_span = upper * (1.0 - along / 0.51);
	vec3 lower_span = lower * ((along - 0.51) / 0.49);
	vec3 axis = normalize(mix(normalize(upper), -normalize(lower), transition));
	vec3 across = normalize(vec3(1.0, 0.0, 0.0) - axis * axis.x);
	vec3 forward = cross(across, axis);
	mat3 frame = mat3(across, axis, forward);
	float compression = 1.0 - dot(normalize(upper), -normalize(lower));
	float creases = compression * sin(along * 147.0) * 0.0018 * (1.0 - abs(2.0 * transition - 1.0));
	VERTEX = mix(upper_span, lower_span, transition)
		+ frame * vec3(VERTEX.x, 0.0, VERTEX.z + creases);
	NORMAL = normalize(frame * NORMAL);
}

void fragment() {
	vec2 thread = fabric_point.xz + vec2(fabric_point.y * 0.13);
	float grain = sin(thread.x * 1500.0) * sin(thread.y * 1280.0);
	grain *= 1.0 - smoothstep(0.002, 0.004, length(fwidth(thread)));
	float fold = sin(fabric_point.y * 89.0 + fabric_point.x * 27.0) * 0.025;
	ALBEDO = tint * (1.0 + fold + grain * 0.065 * weave);
	ROUGHNESS = 0.86 - grain * 0.025;
	SPECULAR = 0.19;
}
