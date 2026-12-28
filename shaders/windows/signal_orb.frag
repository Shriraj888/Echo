#version 460 core

#include <flutter/runtime_effect.glsl>

// Ported from React Bits <SignalOrb /> fragment shader.
// Uniform float slots (packed sequentially by Flutter RuntimeEffect):
//   0      : uTime
//   1..2   : uResolution
//   3..5   : uTint
//   6..8   : uLight
//   9..10  : uCursor
//   11..14 : uMotion (energy, listen, wave, speak)
//   15     : uIntensity
uniform float uTime;
uniform vec2 uResolution;
uniform vec3 uTint;
uniform vec3 uLight;
uniform vec2 uCursor;
uniform vec4 uMotion;
uniform float uIntensity;

out vec4 fragColor;

float grain(vec2 p) {
  vec3 q = fract(p.xyx * vec3(0.1031, 0.103, 0.0973));
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(grain(i), grain(i + vec2(1.0, 0.0)), f.x),
    mix(grain(i + vec2(0.0, 1.0)), grain(i + 1.0), f.x),
    f.y
  ) - 0.5;
}

float haze(vec2 p) {
  mat2 m = mat2(1.69, 1.27, -1.27, 1.69);
  return noise(p) +
         0.48 * noise(m * p) +
         0.24 * noise(m * m * p) +
         0.12 * noise(m * m * m * p);
}

float speechRipple(float a, float t, float energy) {
  float roll = sin(2.0 * a + t * 3.1 + 0.6 * sin(2.4 * t));
  float swell = sin(3.0 * a - t * 3.9 + 1.2 * sin(1.9 * t));
  float ripple = sin(5.0 * a + t * 5.8 + roll) + 0.5 * sin(7.0 * a - t * 4.4 + swell);
  return (0.51 + 0.49 * energy) * (0.038 * roll + 0.045 * swell + 0.019 * ripple);
}

void main() {
  vec2 raw = FlutterFragCoord().xy;
  // Flip Y so orientation matches WebGL gl_FragCoord (Y-up).
  vec2 frag = vec2(raw.x, uResolution.y - raw.y);
  float side = max(1.0, min(uResolution.x, uResolution.y));
  vec2 uv = (frag - 0.5 * uResolution) / (0.5 * side);

  float t = uTime;
  float energy = uMotion.x;
  float listen = uMotion.y;
  float wave = uMotion.z;
  float speak = uMotion.w;
  float small = 1.0 - smoothstep(36.0, 124.0, side);

  float radius = 0.84 + 0.024 * listen + 0.006 * sin(t * 2.0) + energy * 0.076 - 0.018 * speak;
  float ripple = speechRipple(atan(uv.y, uv.x + 0.00001), t, energy);
  ripple *= speak * smoothstep(0.0, 0.68, length(uv));
  float peak = max(0.0, radius + ripple - 0.92);
  radius += ripple - peak * peak / (peak + 0.07);

  vec2 p = uv / radius;
  float phase = (5.1 - small * 0.4) * p.x - 3.2 * t + 0.34 * sin(p.x * 2.4 + t * 1.6) - uCursor.x * 0.7;
  float crest = sin(phase);
  float swell = 0.5 + 0.5 * sin(2.2 * t);
  p /= vec2(1.0 + wave * 0.032, 1.0 - wave * 0.059);
  p.y -= wave * (0.03 + 0.019 * swell) * crest;

  float d = length(p) - 1.0;
  // Analytic AA compatible with Impeller / SkSL without requiring fwidth().
  float aa = max(1.5 / side, 0.010);
  float coverage = 1.0 - smoothstep(-aa, aa, d);
  if (coverage <= 0.0) {
    fragColor = vec4(0.0);
    return;
  }

  vec3 mist = mix(uLight, vec3(1.0), 0.65);
  vec3 deep = uTint * vec3(0.17, 0.14, 0.28);
  float z = sqrt(max(0.0, 1.0 - dot(p, p)));
  float arc = 1.0 - z;
  vec2 q = p - uCursor * vec2(0.12, 0.16) * z;
  q *= 1.0 + 0.80 * arc;
  float angle = (0.18 + 0.24 * sin(0.82 * t) + (0.56 + speak * 0.32) * z) * (1.0 - 0.63 * wave);
  q = mat2(cos(angle), sin(angle), -sin(angle), cos(angle)) * q;
  float band = (0.23 + 0.094 * swell) * sin(phase + 2.1 * arc);
  q.y -= 0.54 * arc;
  q.y += mix(0.24 * sin(q.x * 3.6 - t * 1.3), -0.46 * band, wave) - energy * 0.22 + ripple * 0.85;

  vec2 drift = vec2(
    haze(q * 1.45 - vec2(t * 0.42, 0.7)),
    haze(q * 1.15 + vec2(2.0, t * 0.36))
  );
  vec2 flow = q + 0.62 * drift;
  float vapor = haze(flow * 1.7 - vec2(0.31 * t, 0.0));
  float wisps = haze(flow * vec2(2.6, 6.4) + vapor * 0.78 - t * 0.16);
  float h = q.y - 0.54 * wave * band +
            (0.44 * drift.y + 0.36 * vapor + (1.0 - small) * 0.092 * wisps) *
            (1.0 - 0.30 * wave);

  float shade = 0.26 * vapor + 0.35 * drift.x - 0.18 * drift.y;
  float offset = p.x + 0.27 + shade;
  float beam = exp(-1.85 * offset * offset);
  float cloud = h + 0.072 * wisps * (1.0 - small) + 0.10 * drift.y;
  float height = p.y + 0.61 * drift.y + 0.15 * vapor;
  vec3 air = mix(uTint, uLight, 0.49 + 0.41 * beam);
  vec3 sky = mix(air, uTint * 0.54, smoothstep(0.06, 1.57, height) * (0.77 + 0.23 * wave));
  float density = smoothstep(-0.15, 0.28 + 0.06 * wave, cloud);
  float scatter = smoothstep(-0.41, 0.16, h) * (1.0 - smoothstep(0.12, 0.68, cloud));
  sky = mix(sky, mist, (0.22 + 0.69 * beam - 0.08 * wave + 0.09 * small) * scatter);

  float wake = p.y + 0.25 - 0.23 * sin(phase + 0.84 + 2.3 * arc) + 0.26 * vapor;
  float fold = mix(h + 0.34 + 0.37 * drift.x - 0.14 * flow.x, wake, 0.55 * wave);
  float front = smoothstep(-0.32, 0.13, fold);
  vec3 base = mix(deep, uTint * 0.94, smoothstep(-0.95, 0.0, h - shade));
  base = mix(base, uLight, 0.52 * front * smoothstep(-0.45, 0.21, h + shade + 0.16));
  vec3 col = mix(base, sky, density);
  col = mix(col, deep, 0.44 * (1.0 - front));
  float layer = 1.0 - smoothstep(0.0, 0.21, abs(fold + 0.07 * vapor));
  col = mix(col, uLight, layer * (0.035 + 0.20 * beam));

  vec3 keyDir = normalize(vec3(-0.50, 0.58, 0.64) + vec3(uCursor * 0.14, 0.0));
  float key = dot(vec3(p, z), keyDir);
  float fill = smoothstep(-0.12, 0.98, dot(p, vec2(0.76, -0.65)));
  float rim = arc * arc;
  float diffuse = smoothstep(-0.18, 0.88, key + 0.10 * shade);
  col *= 0.23 + 0.85 * diffuse;
  col = mix(col, mist, 0.18 * smoothstep(0.62, 1.0, key + 0.11 * shade));
  col += uTint * fill * (0.17 + 0.65 * arc);
  col = mix(col, uLight, rim * (0.2 + 0.46 * fill + 0.52 * smoothstep(-0.31, 0.65, key)));
  col = pow(max(col, vec3(0.001)), vec3(1.0 / max(0.01, uIntensity)));
  col += (grain(frag) - 0.5) * 0.068 * (1.0 - small);
  fragColor = vec4(clamp(col, 0.0, 1.0) * coverage, coverage);
}
