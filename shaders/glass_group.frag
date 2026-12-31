#version 460 core
#include <flutter/runtime_effect.glsl>

// Smooth-min metaball SDF liquid glass merging shader for <GlassGroup />.
// Connects up to 6 adjacent glass pills/circles seamlessly with optical rim lighting.

uniform vec2 uSize;
uniform float uMerge;
uniform float uCount;
uniform float uTime;
uniform vec4 uTint;
uniform float uShine;
uniform vec4 uRect0; // x, y, w, h (top-left origin)
uniform vec4 uRect1;
uniform vec4 uRect2;
uniform vec4 uRect3;
uniform vec4 uRect4;
uniform vec4 uRect5;
uniform vec4 uRadiiA; // r0, r1, r2, r3
uniform vec4 uRadiiB; // r4, r5, reserved, reserved

out vec4 fragColor;

float sdRoundRect(vec2 p, vec2 halfSize, float r) {
  float rr = min(r, min(halfSize.x, halfSize.y));
  vec2 q = abs(p) - halfSize + vec2(rr);
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rr;
}

float smin(float a, float b, float k) {
  if (k <= 0.001) return min(a, b);
  float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
  return mix(b, a, h) - k * h * (1.0 - h);
}

float itemDist(vec2 p, vec4 rect, float r) {
  vec2 hs = rect.zw * 0.5;
  vec2 c = rect.xy + hs;
  return sdRoundRect(p - c, hs, r);
}

float map(vec2 p) {
  float d = 1e5;
  if (uCount > 0.5) d = itemDist(p, uRect0, uRadiiA.x);
  if (uCount > 1.5) d = smin(d, itemDist(p, uRect1, uRadiiA.y), uMerge);
  if (uCount > 2.5) d = smin(d, itemDist(p, uRect2, uRadiiA.z), uMerge);
  if (uCount > 3.5) d = smin(d, itemDist(p, uRect3, uRadiiA.w), uMerge);
  if (uCount > 4.5) d = smin(d, itemDist(p, uRect4, uRadiiB.x), uMerge);
  if (uCount > 5.5) d = smin(d, itemDist(p, uRect5, uRadiiB.y), uMerge);
  return d;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float d = map(p);

  // Soft outer elevation shadow
  float shadowDist = map(p - vec2(0.0, 10.0));
  float shadow = (1.0 - smoothstep(-2.0, 26.0, shadowDist)) * 0.34;
  if (d > 2.0) {
    fragColor = vec4(0.0, 0.0, 0.0, shadow);
    return;
  }

  // Surface normal
  float e = 1.5;
  vec2 g = vec2(
    map(p + vec2(e, 0.0)) - map(p - vec2(e, 0.0)),
    map(p + vec2(0.0, e)) - map(p - vec2(0.0, e))
  );
  vec2 n = length(g) > 1e-4 ? normalize(g) : vec2(0.0, -1.0);

  float insideMask = smoothstep(1.2, -0.8, d);
  float innerDepth = max(0.0, -d);
  float bevel = clamp(1.0 - innerDepth / 18.0, 0.0, 1.0);
  bevel = bevel * bevel * (3.0 - 2.0 * bevel);

  vec2 lightDir = normalize(vec2(-0.58, -0.81));
  float specTop = pow(clamp(dot(n, lightDir) * 0.5 + 0.5, 0.0, 1.0), 3.0);
  float specBot = pow(clamp(dot(n, -lightDir) * 0.5 + 0.5, 0.0, 1.0), 4.0);
  float edgeLine = smoothstep(2.4, 0.0, abs(d + 1.0));
  float innerEdge = smoothstep(6.0, 0.0, innerDepth) * (0.20 + 0.32 * specTop);

  // Subtle liquid sheen sweep across merged cluster
  vec2 uv = p / max(uSize, vec2(1.0));
  float sweep = exp(-pow((uv.x * 0.8 + uv.y * 0.2 - fract(uTime * 0.06) * 2.4 + 0.7) * 5.0, 2.0)) * 0.08 * uShine;

  // Optical glass bridge fill (translucent frost sheen + specular edge)
  vec3 tintCol = uTint.rgb;
  float baseAlpha = uTint.a * (0.58 + 0.42 * bevel);
  float highlight = (edgeLine * (0.48 + 0.45 * specTop + 0.20 * specBot) + innerEdge * 0.55 + sweep) * uShine;

  // Chromatic hint on liquid neck edge
  vec3 prism = vec3(
    0.55 + 0.45 * sin(n.x * 3.2),
    0.55 + 0.45 * sin(n.x * 3.2 + 2.1),
    0.55 + 0.45 * sin(n.x * 3.2 + 4.2)
  );
  vec3 rgb = mix(tintCol, vec3(1.0), clamp(highlight * 0.85, 0.0, 1.0)) + prism * edgeLine * 0.14 * uShine;
  float alpha = clamp(baseAlpha + highlight * 0.62, 0.0, 0.92) * insideMask;

  fragColor = vec4(rgb * alpha, alpha + shadow * (1.0 - insideMask));
}
