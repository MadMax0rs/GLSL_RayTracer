#version 330
precision highp float;

uniform vec2 resolution;
uniform float time;

out vec4 outColor;


const float EPSILON = 0.0001;
const float PI = 3.141592653589;
const vec3 skyColor = vec3(0.1333, 0.702, 0.9255);
const int PLANE = 0;
const int SPHERE = 1;
const int BOX = 2;
const vec3 sunDirection = normalize(vec3(1, 1, 1));
const bool traceSun = false;
const float maxFloat = 3.402823466e38;

// Settings
const int maxSteps = 10;
const float maxStepDist = 1000.0;
const int maxBounces = 10;
const int numRays = 1;


struct Object {
	vec3 color;
	float dist;
	int func;	// 0 Infinite plane, 1 Sphere, 2 Rectangular Prism
	vec3 position;
	vec3 size;	// Sphere uses length of vector as radius
	float emissive;
	float roughness;
};

struct Ray {
	vec3 origin;
	vec3 position;
	vec3 direction;
	vec3 color;
	int closestIndex;
	vec3 lastHit;
};

struct MapReturn {
	vec3 color;
	float closestDist;
	int closestIndex;
};


// Global vars
vec3 camPos = vec3(0,0,-3);

// Should be the length of the array;
const int numObjects = 2;
const int ObjArrLen = numObjects;// + 1;
bool hitLight = false;

// (a < 0 || isnan(a)) ? maxFloat : a
float checkNegative(float a) {
	bool b = a < 0.0;
	bool c = isnan(a);
	return b || c ? maxFloat : a;
}

// SDFs
float sdSphere( vec3 pos, float rad )
{
  return length(pos)-rad;
}
float intersectSphere(vec3 pos, vec3 dir, float rad) {
	float a = dot(pos, dir);
	float b = dot(dir, dir);
	float c = dot(pos, pos);
	float ret = (-a + sqrt(a*a-b*(c-rad*rad))) / b;
	ret = checkNegative(ret);
	//return ret;
	return ret;
}
float traceSphere(vec3 pos, vec3 dir, float rad, bool useSD) {
	return useSD ? sdSphere(pos, rad) : intersectSphere(pos, dir, rad);
}

float sdPlane(vec3 pos, float height) {
	return pos.y - height;
}
float intersectPlane(vec3 pos, vec3 dir, float height) {
	return checkNegative((pos.y-height) / -dir.y);
}
float tracePlane(vec3 pos, vec3 dir, float height, bool useSD) {
	return useSD ? sdPlane(pos, height) : intersectPlane(pos, dir, height);
}

float sdBox(vec3 pos, vec3 size) {
	// Pos is a distance from the center to the edge of the box
	vec3 q = abs(pos) - size;
	return length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0);
}

float intersectBox(vec2 pos, vec2 dir, vec2 size) {
	// Generalize equation to 1 quadrent
	vec2 newPos = -abs(pos)/size;
	// Pos is a distance from the center to the edge of the box
	int space;
	// Above
	space |= int(newPos.y > size.y);
	// Side
	space |= int(newPos.x > size.x) * 2;

	float ret = 0.0;

	// Inside
	if (space == 0) {
		return 0.0;
	} else if ((space & 1) == 1) {
		// Get stepSize from ray pos to box top edge
		float a = (pos.y - size.y) / dir.y;
		

	} else if ((space & 2) == 2) {
		bool hitTop = (1.0 - pos.x)/pos.y >= dir.x / -dir.y;
		// Get stepSize from ray pos to box right edge
		// vec2 step = (pos.x - size.x) / dir.x;
		// vec3 normDir = step * dir;
		// vec3 newPos = normDir + pos;
		// ret = float(sdBox(pos, size) < EPSILON) * length(newPos - pos);
		
	}
	return ret;
}


float random(inout uint state) {
	state *= (state + 642451u) * (state + 987463u) * (state + 153211u) * (state + 854985u);
	return float(state) / 4294967296.0;
}

vec3 randomDirection(inout uint state) {
	float theta = random(state) * 2.0 * PI;
	float phi = random(state) * 2.0 * PI;
	return vec3(
		sin(theta) * cos(phi),
		sin(theta) * sin(phi),
		cos(theta)
	);
}

float distToObj(Ray ray, Object obj, bool useSD) {
		if (obj.func == PLANE) {
			return tracePlane(ray.position, ray.direction, obj.position.y, useSD);
		} else if (obj.func == SPHERE) {
			return traceSphere(ray.position - obj.position, ray.direction, obj.size.x, useSD);
		} else if (obj.func == BOX) {
			return sdBox(obj.position - ray.position, obj.size);
		}
}

MapReturn map(Ray _ray, Object[ObjArrLen] objects, bool useSD) {
	int closest = 0;
	
	for (int i = 0; i < numObjects; i++) {
		objects[i].dist = distToObj(_ray, objects[i], useSD);

		float currentDist = objects[i].dist;
		// If current closest is farther, currentDist is less than 0
		float distDifference = objects[closest].dist - currentDist;
		// If distDifference is negative, sign(distDifference) is -1, if positive, then 1, if 0, then 0
		// Then multiply by the current index
		int d = int(sign(distDifference)) * i;

		// If distDifference is negative, the closest object from the last iteration in this loop is farther than the current closest object
		// Since if the object is far away, the index is negative, the max is taken to get the index of the closest object as a
		// Negative index is impossible
		//int prevClosest = closest;
		closest = int(max(closest,d));
		//return vec4(0);
		
	}

	vec3 color = vec3(_ray.color * objects[closest].color);
	// max is component-wise
	color = max(color, vec3(0));

	//vec4 ret = vec4(objects[closest].color, objects[closest].dist);
	//vec4 ret = vec4(0);
	//ray.closestIndex = closest;
	MapReturn ret = MapReturn(color, objects[closest].dist, closest);
	return ret;
}

Ray TempRayPosition(Ray ray, vec3 pos) {
	return Ray(ray.origin, pos, ray.direction, ray.color, ray.closestIndex, ray.lastHit);
}

vec3 calcNormal(Ray ray, Object obj) {
	vec2 e = vec2(EPSILON, 0);
	vec3 v1 = vec3(
		distToObj(TempRayPosition(ray, ray.position + e.xyy), obj, true),
		distToObj(TempRayPosition(ray, ray.position + e.yxy), obj, true),
		distToObj(TempRayPosition(ray, ray.position - e.yyx), obj, true)
	);
	
	vec3 v2 = vec3(
		distToObj(TempRayPosition(ray, ray.position - e.xyy), obj, true),
		distToObj(TempRayPosition(ray, ray.position - e.yxy), obj, true),
		distToObj(TempRayPosition(ray, ray.position + e.yyx), obj, true)
	);
	vec3 a = v1 - v2;
	return normalize(a);
	//return vec3(0);
}

vec3 traceRay(Ray ray, inout uint state) {
	Object[ObjArrLen] objects = Object[ObjArrLen] (
		Object(vec3(0.7), maxStepDist, PLANE, vec3(0, -4, 0), vec3(0), 0.0, 1.0),
		Object(vec3( 0, 0.7, 0), maxStepDist, SPHERE, vec3(-3.0, 0, 0), vec3(1,0,0), 0.0, 1.0)

		// Use final object for ray's starting specular value
		//Object(vec3(0), maxStepDist, PLANE, vec3(0,-maxFloat,0), vec3(0), 0.0, 0.0)
	);

	int bounces = 0;
	vec3 normal = vec3(0);
	for (int i = 0; i <= maxSteps; i++) {
		MapReturn Map = map(ray, objects, false);
		//return vec3(Map.closestDist / 10.0);
		normal = vec3(0);
		if (Map.closestDist == -1.0) {
			return vec3(0);
		}

		ray.position += ray.direction * Map.closestDist;

		if (Map.closestDist > maxStepDist || i >= maxSteps) {
			if (ray.lastHit - camPos == vec3(0)) {
				ray.color = ray.color * skyColor;
			}
			ray.color = max(vec3(0), ray.color);
			//ray.color = skyColor;
			break;
		}
		
		// HIT OBJECT
		ray.closestIndex = Map.closestIndex;
		ray.color = Map.color;
		// DISABLE REFLECTIONS
		//break;
		// save the last hit for when we need to trace the light 
		ray.lastHit = ray.position;
		
		bounces++;
		if (bounces >= maxBounces) {
			break;
		}
		// reflect ray across normal
		normal = calcNormal(ray, objects[Map.closestIndex]);
		return normal;


		// Specular reflection
		ray.direction = normalize(ray.direction - 2.0*dot(ray.direction, normal)*normal);

		// Diffuse Reflection
		//vec3 direction = randomDirection(state);
		//ray.direction = direction * sign(dot(normal, direction));


		// do this so it doesnt intersect with the current hit object
		ray.position += ray.direction * EPSILON;
		//break;
	}
	if (traceSun) {
		// Trace light back to source - hard shadows
		ray.direction = sunDirection;
		ray.position = ray.lastHit;
		for (int i = maxSteps; i >= 0; i--) {
			// do this so it doesnt hit maxSteps after 1 collision
			ray.position += ray.direction * EPSILON * 10.0;
			
			// Crashes if use same name as before
			MapReturn _map = map(ray, objects, false);

			
			
			// if closestDisc > maxStepDist, exit loop
			i *= int(sign(maxStepDist - _map.closestDist));
			
			/*if (_map.closestDist > maxStepDist) {
				break;
			}*/
			
			// Object in shadow
			float temp = _map.closestDist - EPSILON;
			i *= int(sign(temp));
			//ray.color *= sign(temp);
			
			/*if (_map.closestDist < EPSILON) {
				outColor = vec4(0,0,0,1);
				return;
			}*/
		}
	}
	return ray.color;
}

void main() {
	vec2 uv = gl_FragCoord.xy / resolution;
	float aspectRatio = resolution.x/resolution.y;
	vec2 normUV = uv*2.0-1.0;
	normUV.x *= aspectRatio;
	vec3 posOnNearPlane = camPos + vec3(normUV,0);
	//vec3 epsilon = vec3(-EPSILON, EPSILON, 0) * 10.0;

	vec3 lightStartColor = vec3(1);
	uint state = uint(gl_FragCoord.y*resolution.x + gl_FragCoord.x);

	vec3 color;

	Ray ray;
	for (int i = 0; i < numRays; i++) {
		ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0)), lightStartColor, numObjects, camPos);
		color += traceRay(ray, state);
		//break;
	}
	color /= float(numRays);

	/*// Top Left
	ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0) + epsilon.xyz), lightStartColor, numObjects - 1, camPos);
	vec3 color = traceRay(ray, state);

	// Top Middle
	ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0) + epsilon.zyz), lightStartColor, numObjects - 1, camPos);
	color = traceRay(ray, state);

	// Top Right
	ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0) + epsilon.yyz), lightStartColor, numObjects - 1, camPos);
	color += traceRay(ray, state);

	// Middle Left
	ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0) + epsilon.xzz), lightStartColor, numObjects - 1, camPos);
	color += traceRay(ray, state);

	// Middle Middle
	ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0) + epsilon.zzz), lightStartColor, numObjects - 1, camPos);
	color += traceRay(ray, state);

	// Middle Right
	ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0) + epsilon.yzz), lightStartColor, numObjects - 1, camPos);
	color += traceRay(ray, state);

	// Bottom Left
	ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0) + epsilon.xxz), lightStartColor, numObjects - 1, camPos);
	color += traceRay(ray, state);

	// Bottom Middle
	ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0) + epsilon.zxz), lightStartColor, numObjects - 1, camPos);
	color += traceRay(ray, state);

	// Bottom Right
	ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0) + epsilon.yxz), lightStartColor, numObjects - 1, camPos);
	color += traceRay(ray, state);

	color /= 9.0;*/
	//ray = Ray(posOnNearPlane, posOnNearPlane, normalize(vec3(normUV, 1.0)), lightStartColor, numObjects - 1, camPos);
	//color = vec3(intersectSphere(ray.position, ray.direction, 2.8))/10.0;

    outColor = vec4(color, 1);
    //gl_FragColor = vec4(normal, 1);
    //gl_FragColor = vec4(uv, 0, 1);
}