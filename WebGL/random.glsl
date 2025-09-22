#version 300 es
precision highp float;

uniform vec2 resolution;
uniform float time;

out vec4 outColor;

float random(inout uint state) {
	state *= (state + 642451u) * (state + 987463u) * (state + 153211u) * (state + 854985u);
	return float(state) / 4294967296.0;
}

void main() {
	vec2 uv = gl_FragCoord.xy / resolution;
	float aspectRatio = resolution.x/resolution.y;

	uint id = uint(gl_FragCoord.y*resolution.x + gl_FragCoord.x);

	float r = random(id);
	float g = random(id);
	float b = random(id);

	
    outColor = vec4(r, g, b, 1);
    //gl_FragColor = vec4(normal, 1);
    //gl_FragColor = vec4(uv, 0, 1);
}