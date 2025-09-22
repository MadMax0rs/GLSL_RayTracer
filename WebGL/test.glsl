#version 300 es
precision highp float;

const float maxFloat = 3.402823466e38;

out vec4 outColor;

void main() {
	float num = 1.0;
	float a = (1.0 - step(0.0, num))*maxFloat+num;
	outColor = vec4( a, a >= maxFloat, 0, 1);
}