// DSHOS「晨雾流光」· 液态玻璃开关
// Adapted from 夏夏的AI灵感 · 第 26 期《一颗开关的 10 种性格》04 液态玻璃开关,
// MIT, Copyright (c) 2026 夏夏的AI灵感. See THIRD_PARTY_NOTICES.md.
//
// The original Canvas 2D drawSw_glass(): a signed-distance capsule lens over
// an aurora + LIQUID backdrop. Inside the knob the backdrop is sampled along
// the edge normal (bend = 10 + 48*edge²), red / green / blue at 1.38 / 1.00 /
// 0.62 displacement for prism dispersion, plus a Fresnel rim and caustics.
// This is the same math in one fragment-shader pass, at the switch's size.

#version 460 core

#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;        // widget size in logical px
uniform vec4 uTrack;       // halfW, halfH, radius, unused
uniform vec4 uKnob;        // centreX (from widget centre), halfW, halfH, radius
uniform float uOn;         // 0..1, spring-clamped
uniform float uScale;      // track width / 580 (the design's px scale)
uniform sampler2D uTex;    // the aurora + LIQUID backdrop, drawn by Dart

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// The original JS reads bytes 0..255; Flutter's texture() returns 0..1.
vec3 tap(vec2 p) {
  return texture(uTex, p / uSize).rgb * 255.0;
}

void main() {
  vec2 pc = FlutterFragCoord().xy;
  vec2 p = pc - uSize * 0.5;

  float dtTrack = sdRoundedBox(p, uTrack.xy, uTrack.z);
  if (dtTrack > 2.0) {
    fragColor = texture(uTex, pc / uSize);
    return;
  }

  vec2 dl = p - vec2(uKnob.x, 0.0);
  float dtDrop = sdRoundedBox(dl, uKnob.yz, uKnob.w);
  vec2 dropHalf = uKnob.yz;
  float dR = uKnob.w;

  float s = uScale;
  float on = uOn;

  if (dtDrop < 1.5) {
    // ---- looking through the liquid knob ----
    float aa = clamp((1.5 - dtDrop) / 2.2, 0.0, 1.0);
    float edge = clamp(1.0 + dtDrop / 52.0, 0.0, 1.0);
    float e2 = edge * edge;
    float eps = 1.5;
    float gx = sdRoundedBox(dl + vec2(eps, 0.0), dropHalf, dR)
             - sdRoundedBox(dl - vec2(eps, 0.0), dropHalf, dR);
    float gy = sdRoundedBox(dl + vec2(0.0, eps), dropHalf, dR)
             - sdRoundedBox(dl - vec2(0.0, eps), dropHalf, dR);
    float glen = length(vec2(gx, gy)) + 1e-6;
    vec2 n = vec2(gx, gy) / glen;
    float bend = (10.0 + 48.0 * e2 * edge) * s;
    // the middle of the lens pulls the backdrop inwards a little
    vec2 mag = -dl * 0.16 * (1.0 - e2) * s;

    float r = tap(pc - n * bend * 1.38 + mag).r;
    float g = tap(pc - n * bend * 1.00 + mag).g;
    float b = tap(pc - n * bend * 0.62 + mag).b;

    float fresnel = pow(edge, 2.8);
    float topLight = max(0.0, -n.x * 0.45 - n.y * 0.89);
    float botBounce = max(0.0, n.x * 0.35 + n.y * 0.92);
    float spec = pow(topLight, 3.2) * fresnel * 210.0
               + pow(botBounce, 2.6) * fresnel * 105.0;
    float tint = 4.0 + 28.0 * fresnel;

    vec3 rgb = vec3(r * 1.04 + tint + spec + on * 6.0,
                    g * 1.06 + tint + spec + on * 12.0,
                    b * 1.10 + tint + spec + on * 18.0);
    fragColor = vec4(clamp(rgb / 255.0, 0.0, 1.0) * aa, aa);
  } else {
    // ---- the glass capsule around the knob ----
    float aa = clamp((1.5 - dtTrack) / 2.2, 0.0, 1.0);
    float edge = clamp(1.0 + dtTrack / 34.0, 0.0, 1.0);
    float eps = 1.5;
    float gx = sdRoundedBox(p + vec2(eps, 0.0), uTrack.xy, uTrack.z)
             - sdRoundedBox(p - vec2(eps, 0.0), uTrack.xy, uTrack.z);
    float gy = sdRoundedBox(p + vec2(0.0, eps), uTrack.xy, uTrack.z)
             - sdRoundedBox(p - vec2(0.0, eps), uTrack.xy, uTrack.z);
    float glen = length(vec2(gx, gy)) + 1e-6;
    vec2 n = vec2(gx, gy) / glen;
    float bend = 16.0 * edge * edge * s;

    float r = tap(pc - n * bend * 1.12).r;
    float g = tap(pc - n * bend * 1.00).g;
    float b = tap(pc - n * bend * 0.88).b;

    float rim = pow(edge, 3.2) * (max(0.0, -n.y * 0.8 - n.x * 0.3) * 140.0 + 45.0);
    float glowOn = on * 32.0;

    vec3 rgb = vec3(r * 0.78 + 14.0 + rim + glowOn * 0.4,
                    g * 0.82 + 18.0 + rim + glowOn * 1.1,
                    b * 0.88 + 26.0 + rim + glowOn * 1.3);
    fragColor = vec4(clamp(rgb / 255.0, 0.0, 1.0) * aa, aa);
  }
}
