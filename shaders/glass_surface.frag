#version 460 core
#include <flutter/runtime_effect.glsl>

// Optical GlassSurface shader compatible with ImageFilter.shader (Impeller BackdropFilter).
// First uniform MUST be vec2 uSize and first sampler MUST be sampler2D uBackdrop.

uniform vec2 uSize;
uniform vec4 uParams0;     // x=borderRadius, y=depth, z=refraction, w=zoom
uniform vec4 uParams1;     // x=dispersion, y=shine, z=lightAngleRad, w=shadow
uniform vec4 uParams2;     // x=saturation, y=brightness, z=tintOpacity, w=time
uniform vec4 uTintColor;   // rgb=tint, a=autoFlag
uniform vec4 uPointer;     // x=normX, y=normY, z=active(0..1), w=focusGlow(0..1)
uniform vec4 uFocusColor;  // rgb=dominant icon color, a=strength

uniform sampler2D uBackdrop;

out vec4 fragColor;

float sdRoundRect(vec2 p, vec2 halfSize, float r) {
  float rr = min(r, min(halfSize.x, halfSize.y));
  vec2 q = abs(p) - halfSize + vec2(rr);
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rr;
}

vec2 sampleUv(vec2 uv) {
  vec2 clamped = clamp(uv, vec2(0.002), vec2(0.998));
#ifdef IMPELLER_TARGET_OPENGLES
  clamped.y = 1.0 - clamped.y;
#endif
  return clamped;
}

vec3 adjustColor(vec3 c, float sat, float bri) {
  float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
  vec3 res = mix(vec3(lum), c, sat) * bri;
  return clamp(res, 0.0, 1.0);
}

void main() {
  vec2 safeSize = max(uSize, vec2(2.0));
  vec2 fc = FlutterFragCoord().xy;
  vec2 uv = fc / safeSize;
  vec2 halfSize = safeSize * 0.5;
  vec2 p = fc - halfSize;

  float radius = uParams0.x;
  float depth = max(1.0, uParams0.y);
  float refraction = uParams0.z;
  float zoom = max(0.7, uParams0.w);

  float dispersion = uParams1.x;
  float shine = uParams1.y;
  float lightAngle = uParams1.z;

  float sat = uParams2.x;
  float bri = uParams2.y;
  float tintOpacity = uParams2.z;
  float time = uParams2.w;

  float d = sdRoundRect(p, halfSize, radius);
  vec4 outColor;
  if (d > 1.5) {
    outColor = texture(uBackdrop, sampleUv(uv));
  } else {
    // Approximate SDF normal via finite differences.
    float e = 1.5;
    vec2 grad = vec2(
      sdRoundRect(p + vec2(e, 0.0), halfSize, radius) - sdRoundRect(p - vec2(e, 0.0), halfSize, radius),
      sdRoundRect(p + vec2(0.0, e), halfSize, radius) - sdRoundRect(p - vec2(0.0, e), halfSize, radius)
    );
    vec2 n2 = length(grad) > 1e-4 ? normalize(grad) : vec2(0.0, -1.0);

    // Curved glass meniscus bevel profile near edges.
    float innerDist = max(0.0, -d);
    float edgeBand = clamp(1.0 - innerDist / depth, 0.0, 1.0);
    float bevel = edgeBand * edgeBand * (3.0 - 2.0 * edgeBand);
    float meniscus = sin(edgeBand * 1.5707963);

    // Subtle center zoom & edge refraction offset.
    vec2 centered = uv - 0.5;
    vec2 zoomedUv = centered / zoom + 0.5;

    // Interactive optical lens bulge around pointer/focus point.
    vec2 pointerOffset = vec2(0.0);
    if (uPointer.z > 0.01) {
      vec2 dp = uv - uPointer.xy;
      float rDist = length(dp * vec2(safeSize.x / max(safeSize.y, 1.0), 1.0));
      float bulge = exp(-rDist * rDist * 9.0) * 0.035 * uPointer.z;
      pointerOffset = -dp * bulge * refraction;
    }

    vec2 refrOffset = -n2 * (meniscus * refraction * (depth * 0.72) / safeSize) + pointerOffset;
    vec2 baseUv = zoomedUv + refrOffset;

    vec3 col;
    if (dispersion > 0.001) {
      vec2 dispVec = n2 * (bevel * dispersion * 0.014);
      float r = texture(uBackdrop, sampleUv(baseUv - dispVec)).r;
      float g = texture(uBackdrop, sampleUv(baseUv)).g;
      float b = texture(uBackdrop, sampleUv(baseUv + dispVec)).b;
      col = vec3(r, g, b);
    } else {
      col = texture(uBackdrop, sampleUv(baseUv)).rgb;
    }

    // Soft extra internal optical glow tap to simulate thick frosted dispersion.
    vec2 blurStep = vec2(2.2) / safeSize;
    vec3 soft = (
      texture(uBackdrop, sampleUv(baseUv + vec2(blurStep.x, 0.0))).rgb +
      texture(uBackdrop, sampleUv(baseUv - vec2(blurStep.x, 0.0))).rgb +
      texture(uBackdrop, sampleUv(baseUv + vec2(0.0, blurStep.y))).rgb +
      texture(uBackdrop, sampleUv(baseUv - vec2(0.0, blurStep.y))).rgb
    ) * 0.25;
    col = mix(col, soft, 0.28 + bevel * 0.22);
    col = adjustColor(col, sat, bri);

    // Adaptive tinting + deep thickness absorption.
    float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
    vec3 autoTint = lum > 0.56 ? vec3(0.95, 0.97, 1.0) : vec3(0.10, 0.13, 0.20);
    vec3 tintRgb = uTintColor.a > 0.5 ? autoTint : uTintColor.rgb;
    col = mix(col, tintRgb, clamp(tintOpacity * (0.28 + 0.14 * bevel), 0.0, 0.52));

    // Directional specular rim shine rotated by lightAngle.
    vec2 lightDir = vec2(cos(lightAngle - 2.356), sin(lightAngle - 2.356));
    float spec = pow(clamp(dot(n2, lightDir) * 0.5 + 0.5, 0.0, 1.0), 3.0);
    float rimOpp = pow(clamp(dot(n2, -lightDir) * 0.5 + 0.5, 0.0, 1.0), 4.0);
    float edgeLine = smoothstep(2.6, 0.0, abs(d + 0.9));
    float innerGlow = bevel * (0.14 + 0.26 * spec) * shine;

    // Animated traveling specular sheen across glass surface.
    float sweepPos = fract(time * 0.09);
    float diag = (uv.x * 0.75 + uv.y * 0.25);
    float sheen = exp(-pow((diag - (sweepPos * 2.2 - 0.6)) * 4.5, 2.0)) * 0.06 * shine;

    col += vec3(1.0) * (innerGlow * 0.58 + edgeLine * (0.34 + 0.42 * spec + 0.18 * rimOpp) * shine + sheen);

    // Chromatic caustic rim micro-fringe on edges.
    vec3 prism = vec3(
      0.55 + 0.45 * sin(n2.x * 3.0 + lightAngle),
      0.55 + 0.45 * sin(n2.x * 3.0 + lightAngle + 2.1),
      0.55 + 0.45 * sin(n2.x * 3.0 + lightAngle + 4.2)
    );
    col += prism * edgeLine * dispersion * 0.35;

    // Focus dominant color aura for Apple TV card focus pop.
    if (uPointer.w > 0.005) {
      float aura = bevel * 0.48 + edgeLine * 0.65;
      col = mix(col, uFocusColor.rgb, clamp(aura * uPointer.w * uFocusColor.a * 0.65, 0.0, 0.65));
      col += uFocusColor.rgb * edgeLine * uPointer.w * 0.38;
    }

    float mask = smoothstep(1.2, -0.4, d);
    vec3 orig = texture(uBackdrop, sampleUv(uv)).rgb;
    outColor = vec4(mix(orig, clamp(col, 0.0, 1.0), mask), 1.0);
  }
  fragColor = outColor;
}
