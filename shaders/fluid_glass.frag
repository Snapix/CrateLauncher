#version 460 core
#include <flutter/runtime_effect.glsl>

// Faithful Flutter GLSL port of the React Bits <FluidGlass /> raymarched SDF shader.
// Supports smooth morphing across 7 optical shapes:
// 0=lens, 1=blob, 2=cube, 3=pill, 4=torus, 5=prism, 6=diamond

uniform vec2 uView;
uniform vec2 uCenterXY;
uniform float uCenterZ;
uniform float uFocal;
uniform vec3 uInv0;
uniform vec3 uInv1;
uniform vec3 uInv2;
uniform float uScale;
uniform float uBound;
uniform float uShapeA;
uniform float uShapeB;
uniform float uMorph;
uniform float uRipple;
uniform float uTime;
uniform float uIor;
uniform float uDispersion;
uniform float uReflection;
uniform float uFrost;
uniform vec4 uTint;
uniform float uShadow;
uniform float uPresence;
uniform vec4 uBackground;
uniform vec4 uMediaRect;
uniform float uMediaOn;
uniform float uTextOn;

uniform sampler2D uMedia;
uniform sampler2D uText;

out vec4 fragColor;

float evalShape(vec3 p, float idx) {
  if (idx < 0.5) {
    // lens
    float a = length(p - vec3(0.0, 0.0, -1.85)) - 2.13;
    float b = length(p - vec3(0.0, 0.0, 1.85)) - 2.13;
    float h = clamp(0.5 - 0.5 * (b - a) / 0.2, 0.0, 1.0);
    return mix(b, a, h) + 0.2 * h * (1.0 - h);
  } else if (idx < 1.5) {
    // blob
    vec3 q = p * 1.6;
    float t = uTime;
    float n = sin(q.x + t * 1.1) * sin(q.y * 1.15 - t * 0.9) * sin(q.z * 0.95 + t * 0.8);
    n += 0.45 * sin(q.x * 1.6 - t * 0.6 + q.z) * sin(q.y * 1.9 + t * 1.2 + q.x * 0.5);
    return (length(p) - 0.92 - 0.085 * n) * 0.78;
  } else if (idx < 2.5) {
    // cube
    vec3 q = abs(p) - vec3(0.6);
    return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - 0.16;
  } else if (idx < 3.5) {
    // pill
    float outline = length(vec2(max(abs(p.x) - 0.58, 0.0), p.y)) - 0.42;
    vec2 q = vec2(outline + 0.16, abs(p.z) - 0.16);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.16;
  } else if (idx < 4.5) {
    // torus
    vec2 q = vec2(length(p.xy) - 0.68, p.z);
    return length(q) - 0.3;
  } else if (idx < 5.5) {
    // prism
    vec3 q = abs(p);
    float side = max(q.x * 0.866025 + p.y * 0.5, -p.y) - 0.5;
    float d = max(q.z - 0.34, side);
    return d - 0.08;
  } else {
    // diamond
    vec3 q = abs(p);
    return (q.x + q.y * 0.92 + q.z * 1.25 - 0.98) * 0.5;
  }
}

float field(vec3 p) {
  float d = evalShape(p, uShapeA);
  if (abs(uShapeA - uShapeB) > 0.25 && uMorph > 0.001) {
    d = mix(d, evalShape(p, uShapeB), uMorph);
  }
  if (uRipple > 0.0001) {
    d += uRipple * sin(p.x * 3.1 + uTime * 2.3) * sin(p.y * 3.4 - uTime * 1.9) * sin(p.z * 2.9 + uTime * 1.6);
  }
  return d;
}

float map(vec3 w) {
  vec3 center = vec3(uCenterXY, uCenterZ);
  mat3 invM = mat3(uInv0, uInv1, uInv2);
  return field(invM * (w - center)) * uScale;
}

vec3 normalAt(vec3 w) {
  float e = 0.45;
  vec2 k = vec2(1.0, -1.0);
  return normalize(
    k.xyy * map(w + k.xyy * e) +
    k.yyx * map(w + k.yyx * e) +
    k.yxy * map(w + k.yxy * e) +
    k.xxx * map(w + k.xxx * e) +
    vec3(0.0, 0.0, 1e-5)
  );
}

vec4 proceduralBackdrop(vec2 uv) {
  vec2 p = uv - 0.5;
  float t = uTime * 0.25;
  vec3 base = mix(vec3(0.025, 0.04, 0.09), vec3(0.08, 0.05, 0.14), clamp(uv.y + 0.2 * uv.x, 0.0, 1.0));
  vec2 c1 = vec2(0.22 + 0.08 * cos(t), 0.30 + 0.07 * sin(t * 1.2));
  vec2 c2 = vec2(0.78 + 0.08 * sin(t * 0.9), 0.38 + 0.09 * cos(t * 0.8));
  vec2 c3 = vec2(0.50 + 0.11 * cos(t * 0.65), 0.78 + 0.06 * sin(t));
  float o1 = exp(-dot(uv - c1, uv - c1) * 7.0);
  float o2 = exp(-dot(uv - c2, uv - c2) * 6.0);
  float o3 = exp(-dot(uv - c3, uv - c3) * 5.0);
  vec3 col = base + vec3(0.18, 0.42, 0.92) * o1 * 0.65 + vec3(0.08, 0.72, 0.85) * o2 * 0.55 + vec3(0.62, 0.22, 0.82) * o3 * 0.45;
  return vec4(col, 1.0);
}

vec4 sampleContent(vec2 w) {
  vec2 uv = vec2(w.x, uView.y - w.y) / max(uView, vec2(1.0));
  vec2 clampedUv = clamp(uv, vec2(0.0), vec2(1.0));
  vec4 color = uBackground;
  if (uMediaOn > 0.5) {
    vec2 m = (clampedUv - uMediaRect.xy) / max(uMediaRect.zw, vec2(1e-4));
    if (m.x >= 0.0 && m.y >= 0.0 && m.x <= 1.0 && m.y <= 1.0) {
      vec4 media = texture(uMedia, m);
      color = media + color * (1.0 - media.a);
    }
  } else if (uBackground.a < 0.05) {
    // Transparent canvas over live Flutter wallpaper: still provide crisp light sheen.
    color = vec4(0.0);
  }
  if (uTextOn > 0.5) {
    vec4 txt = texture(uText, clampedUv);
    color = txt + color * (1.0 - txt.a);
  }
  return color;
}

vec4 frosted(vec2 w) {
  if (uFrost <= 0.005) return sampleContent(w);
  float r = uFrost * 14.0;
  vec4 sum = sampleContent(w) * 0.2;
  for (int i = 0; i < 8; i++) {
    float a = float(i) * 0.785398 + 0.3;
    float odd = mod(float(i), 2.0);
    sum += sampleContent(w + vec2(cos(a), sin(a)) * r * (0.55 + 0.45 * odd)) * 0.1;
  }
  return sum;
}

vec3 studio(vec3 d) {
  vec2 a = vec2(atan(d.x, max(abs(d.z), 1e-4) * (d.z < 0.0 ? -1.0 : 1.0)), d.y);
  float key = smoothstep(0.45, 0.18, abs(a.x + 0.62)) * smoothstep(0.32, 0.10, abs(a.y - 0.48));
  float strip = smoothstep(0.14, 0.04, abs(a.x - 0.92)) * smoothstep(0.85, 0.32, abs(a.y - 0.05));
  float topGlow = smoothstep(0.35, 0.95, d.y) * smoothstep(-0.2, 0.7, d.z) * 0.85;
  float dome = smoothstep(0.0, 1.0, d.z) * 0.06;
  return vec3(16.0) * key + vec3(7.5) * strip + vec3(1.1) * topGlow + vec3(dome);
}

vec4 studioLight(vec3 d, float weight) {
  vec3 c = studio(d) * weight;
  float a = clamp(max(c.r, max(c.g, c.b)), 0.0, 1.0);
  return vec4(min(c, vec3(a)), a);
}

vec2 landing(vec3 o, vec3 d, vec2 fallback) {
  if (d.z > -0.0005) return fallback;
  return o.xy + d.xy * (-o.z / d.z);
}

vec2 shadowAt(vec2 w, float under) {
  if (uShadow <= 0.001) return vec2(0.0);
  vec3 lightDir = normalize(vec3(-0.42, 0.55, 1.0));
  vec2 footprint = uCenterXY + lightDir.xy / lightDir.z * uCenterZ;
  float dist = length(w - footprint);
  if (dist > uBound * 1.65) return vec2(0.0);
  vec3 p = vec3(w, 0.0);
  float t = 3.0;
  float occlusion = 1.0;
  float deepest = 1e5;
  for (int i = 0; i < 16; i++) {
    float h = map(p + lightDir * t);
    deepest = min(deepest, h);
    if (h > 0.0) occlusion = min(occlusion, 5.5 * h / t);
    if (t > uCenterZ * 2.5 + uBound * 1.8) break;
    t += clamp(abs(h) * 0.95, 3.0, uBound * 0.35);
  }
  float dark = 0.0;
  float caustic = 0.0;
  if (deepest > 0.0) {
    dark = (1.0 - clamp(occlusion, 0.0, 1.0)) * 0.34;
  } else {
    float depth = -deepest / max(uBound, 1.0);
    caustic = smoothstep(0.10, 0.48, depth) * (uIor - 1.0) * 1.9;
    dark = exp(-depth * 13.0) * 0.38;
  }
  float sDark = dark * uShadow * uPresence * mix(0.45, 1.0, under);
  float sGlow = clamp(caustic * uShadow * uPresence, 0.0, 1.0) * mix(0.14, 0.32, under);
  return vec2(sDark, sGlow);
}

vec4 shade(vec4 color, vec2 factors) {
  vec3 rgb = color.rgb * (1.0 - factors.x);
  float alpha = color.a + factors.x - color.a * factors.x;
  rgb = vec3(factors.y) + rgb * (1.0 - factors.y);
  alpha = factors.y + alpha * (1.0 - factors.y);
  return vec4(rgb, alpha);
}

void main() {
  vec2 fc = FlutterFragCoord().xy;
  vec2 w = vec2(fc.x, uView.y - fc.y);
  vec3 center = vec3(uCenterXY, uCenterZ);
  vec3 camera = vec3(uView * 0.5, uFocal);
  vec3 ro = camera;
  vec3 rd = normalize(vec3(w, 0.0) - camera);
  float pixel = 1.0;
  float eps = 0.35;

  vec4 baseBg = sampleContent(w);
  vec2 bgFactors = shadowAt(w, 1.0);
  vec4 background = shade(baseBg, bgFactors);

  vec3 oc = ro - center;
  float b = dot(oc, rd);
  float c = dot(oc, oc) - uBound * uBound;
  float disc = b * b - c;
  vec4 outColor = background;

  if (disc > 0.0 && uPresence > 0.001) {
    float sq = sqrt(disc);
    float t = max(-b - sq, 0.0);
    float tEnd = -b + sq;
    float closest = 1e5;
    float closestT = t;
    bool hit = false;
    for (int i = 0; i < 64; i++) {
      float d = map(ro + rd * t);
      if (d < closest) {
        closest = d;
        closestT = t;
      }
      if (d < eps) {
        hit = true;
        break;
      }
      t += d * 0.92;
      if (t > tEnd) break;
    }
    if (!hit && closest < pixel * 0.4) {
      hit = true;
      t = closestT;
    }

    vec4 tone = frosted(uCenterXY);
    if (!hit) {
      float cover = clamp(1.0 - closest / 1.4, 0.0, 1.0) * uPresence;
      if (cover > 0.001) {
        vec3 edgeP = ro + rd * closestT;
        vec3 edgeN = normalAt(edgeP);
        vec3 edgeMirror = reflect(rd, edgeN);
        vec4 edgeTone = tone * uReflection * 0.65 + studioLight(edgeMirror, uReflection) * 0.55;
        outColor = mix(background, edgeTone + background * (1.0 - edgeTone.a), cover * 0.72);
      }
    } else {
      vec3 p = ro + rd * t;
      vec3 n = normalAt(p);
      vec3 mirrorDir = reflect(rd, n);
      float cosi = clamp(-dot(rd, n), 0.0, 1.0);
      float f0 = pow((uIor - 1.0) / (uIor + 1.0), 2.0);
      float fresnel = f0 + (1.0 - f0) * pow(1.0 - cosi, 5.0);
      float band = smoothstep(0.42, 0.12, cosi);

      // Trace interior with up to 2 total internal reflection bounces.
      vec3 inside = refract(rd, n, 1.0 / max(uIor, 1.001));
      vec3 q = p + inside * eps * 4.0;
      vec3 exitDir = inside;
      vec3 exitN = n;
      float travel = 0.0;
      bool escaped = false;
      for (int bounce = 0; bounce < 2; bounce++) {
        for (int i = 0; i < 40; i++) {
          float d = map(q);
          if (d > -eps) break;
          float stepLen = max(-d * 0.92, eps);
          q += inside * stepLen;
          travel += stepLen;
        }
        exitN = normalAt(q);
        vec3 out1 = refract(inside, -exitN, uIor);
        if (dot(out1, out1) > 0.0) {
          exitDir = out1;
          escaped = true;
          break;
        }
        inside = reflect(inside, -exitN);
        q += inside * eps * 4.0;
      }
      if (!escaped) exitDir = inside;
      if (exitDir.z > -0.2) exitDir = normalize(vec3(exitDir.xy, -0.2 - abs(exitDir.z)));

      vec2 hitT = landing(q, exitDir, w);
      vec4 green = frosted(hitT);
      vec4 red = green;
      vec4 blue = green;
      if (escaped && uDispersion > 0.001) {
        float spread = uDispersion * 0.065;
        vec3 dirR = refract(inside, -exitN, uIor - spread);
        vec3 dirB = refract(inside, -exitN, uIor + spread);
        if (dot(dirR, dirR) > 0.0 && dirR.z < -0.2) {
          red = frosted(landing(q, dirR, hitT));
        }
        if (dot(dirB, dirB) > 0.0 && dirB.z < -0.2) {
          blue = frosted(landing(q, dirB, hitT));
        }
      }

      vec2 hitFactors = shadowAt(hitT, 0.0);
      red = shade(red, hitFactors);
      green = shade(green, hitFactors);
      blue = shade(blue, hitFactors);
      vec4 transmitted = mix(vec4(red.r, green.g, blue.b, max(max(red.a, green.a), blue.a)), tone, band);

      vec4 mirror = mirrorDir.z < -0.0005
        ? frosted(landing(p, mirrorDir, w)) * uReflection
        : studioLight(mirrorDir, uReflection);
      mirror = mix(mirror, tone * uReflection, band);

      vec3 tintRgb = max(uTint.rgb, vec3(0.001));
      vec3 beer = pow(tintRgb, vec3(uTint.a * travel / max(uBound, 1.0)));
      transmitted.rgb *= beer;
      float body = (1.0 - dot(beer, vec3(0.3333))) * 0.7;
      transmitted += vec4(uTint.rgb * body, body) * (1.0 - transmitted.a);

      vec4 reflected = mirrorDir.z < -0.0005
        ? mirror * fresnel
        : studioLight(mirrorDir, uReflection * fresnel);
      vec4 glass = reflected + transmitted * (1.0 - reflected.a);

      float edge = 1.0 - smoothstep(0.04, 0.30, cosi);
      glass = mix(glass, mirror + background * (1.0 - mirror.a), edge * 0.75);

      vec2 facing = normalize(vec2(-0.42, 0.55));
      float rimLight = pow(1.0 - cosi, 2.8) * (0.3 + 0.7 * abs(dot(normalize(n.xy + vec2(1e-5)), facing))) * 0.62 * uReflection;
      rimLight *= smoothstep(0.0, 0.08, cosi);

      float fringe = pow(1.0 - cosi, 4.2) * uDispersion * 0.55;
      vec3 rainbow = vec3(
        0.6 + 0.4 * sin(atan(n.y, n.x) * 2.0 + 0.0),
        0.6 + 0.4 * sin(atan(n.y, n.x) * 2.0 + 2.09),
        0.6 + 0.4 * sin(atan(n.y, n.x) * 2.0 + 4.19)
      );
      vec3 rimColor = vec3(rimLight) + rainbow * fringe;
      float rimAlpha = clamp(max(rimLight, fringe * 0.6), 0.0, 1.0);
      glass = vec4(min(rimColor, vec3(1.0)), rimAlpha) + glass * (1.0 - rimAlpha * 0.65);

      float internalSheen = pow(1.0 - cosi, 2.2) * 0.16 * uReflection + fresnel * 0.14 * uReflection;
      glass.rgb = clamp(glass.rgb + vec3(internalSheen), 0.0, 1.0);
      glass.a = clamp(max(glass.a, internalSheen + fresnel * 0.25 + 0.08 * uPresence), 0.0, 1.0);

      outColor = mix(background, glass, uPresence);
    }
  }
  fragColor = outColor;
}
