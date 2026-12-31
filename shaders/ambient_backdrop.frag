#version 460 core
#include <flutter/runtime_effect.glsl>

// Rich animated liquid-aurora ambient backdrop shader for Apple TV aesthetic.
// Follows focused app dominant color glow, theme palette, and subtle D-pad parallax.

uniform vec2 uSize;
uniform float uTime;
uniform vec2 uParallax;      // -1..1 offset from focus position
uniform vec4 uBaseTop;
uniform vec4 uBaseBottom;
uniform vec4 uOrb1;
uniform vec4 uOrb2;
uniform vec4 uOrb3;
uniform vec4 uFocusColor;    // rgb=focused app color, a=strength

out vec4 fragColor;

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

void main() {
  vec2 safeSize = max(uSize, vec2(1.0));
  vec2 uv = FlutterFragCoord().xy / safeSize;
  float aspect = safeSize.x / safeSize.y;
  vec2 p = vec2((uv.x - 0.5) * aspect, uv.y - 0.5);

  float t = uTime * 0.22;
  vec2 shift = uParallax * 0.055;

  // Deep diagonal liquid canvas gradient
  float gradT = clamp(uv.y * 0.72 + uv.x * 0.28, 0.0, 1.0);
  vec3 col = mix(uBaseTop.rgb, uBaseBottom.rgb, gradT);

  // Flowing organic aurora ribbons
  float waveA = sin(p.x * 1.9 + t * 1.1) * cos(p.y * 2.1 - t * 0.7);
  float waveB = sin(p.x * 2.8 - t * 0.6 + p.y * 1.4);
  float ribbon = smoothstep(-0.3, 0.9, waveA * 0.6 + waveB * 0.4);
  col += mix(uOrb1.rgb, uOrb2.rgb, uv.x) * ribbon * 0.075 * uOrb1.a;

  // Three drifting liquid orbs
  vec2 c1 = vec2((-0.55 + 0.14 * cos(t * 0.9)) * aspect * 0.5, -0.22 + 0.10 * sin(t * 1.1)) + shift * 0.9;
  vec2 c2 = vec2((0.62 + 0.12 * sin(t * 0.75)) * aspect * 0.5, -0.10 + 0.12 * cos(t * 0.85)) - shift * 0.7;
  vec2 c3 = vec2((0.05 + 0.18 * cos(t * 0.6)) * aspect * 0.5, 0.42 + 0.08 * sin(t * 0.95)) + shift * 0.5;

  float d1 = length(p - c1);
  float d2 = length(p - c2);
  float d3 = length(p - c3);

  float g1 = exp(-d1 * d1 * 2.2) * uOrb1.a;
  float g2 = exp(-d2 * d2 * 2.0) * uOrb2.a;
  float g3 = exp(-d3 * d3 * 1.9) * uOrb3.a;

  col += uOrb1.rgb * g1 * 0.56;
  col += uOrb2.rgb * g2 * 0.52;
  col += uOrb3.rgb * g3 * 0.48;

  // Dynamic Apple TV focus-based color bloom
  if (uFocusColor.a > 0.005) {
    vec2 focusCenter = vec2(0.16 * aspect + shift.x * 2.4, -0.10 + shift.y * 1.4);
    float df = length(p - focusCenter);
    float gf = exp(-df * df * 1.65) * uFocusColor.a;
    col += uFocusColor.rgb * gf * 0.44;
  }

  // Subtle caustic light shafts across the upper glass plane
  float shaft = pow(clamp(1.0 - uv.y, 0.0, 1.0), 2.8) * (0.5 + 0.5 * sin(uv.x * 5.0 - t * 0.8));
  col += vec3(0.75, 0.88, 1.0) * shaft * 0.045 * uOrb1.a;

  // Delicate vignette for cinematic TV depth & text readability
  float vig = 1.0 - smoothstep(0.55, 1.35, length(p * vec2(0.75, 1.05)));
  col *= mix(0.72, 1.0, vig);

  // Subtle film grain dithering eliminates 8-bit gradient banding on big TV panels
  float grain = (hash21(FlutterFragCoord().xy + fract(uTime) * 100.0) - 0.5) * 0.012;
  col = clamp(col + vec3(grain), 0.0, 1.0);

  fragColor = vec4(col, 1.0);
}
