/**
 * The place the page happens in: the inside of a dark geode. Its facets catch a light that follows the pointer, it takes the
 * colour of the mode being looked at, and everything that happens on the server runs through it as a wave.
 */
const still = matchMedia('(prefers-reduced-motion: reduce)');
let gl;
let at;
let canvas;
const want = { a: [0.69, 0.33, 1], b: [0.36, 0.18, 0.72] };
const now = { a: [...want.a], b: [...want.b], m: [0, 0] };
const aim = [0, 0];
const waves = [];
const hex = (c) => [0, 2, 4].map((i) => parseInt(c.slice(1 + i, 3 + i), 16) / 255);

const CODE = `#version 300 es
precision highp float; out vec4 o;
uniform vec2 R, m; uniform float t, scroll; uniform vec3 A, B; uniform vec4 P[4];
float h1(vec2 p) { p = fract(p * vec2(234.34, 435.345)); p += dot(p, p + 34.23); return fract(p.x * p.y); }
vec2 h2(vec2 p) { float n = h1(p); return vec2(n, h1(p + n + 3.1)); }
// the facet a point is on: how far its edge is, and which one it is
vec4 facet(vec2 p) {
  vec2 g = floor(p), f = fract(p), id = g; float a = 9., b = 9.;
  for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
    vec2 c = vec2(x, y), h = h2(g + c), r = c + .5 + .44 * sin(t * .09 + 6.2831 * h) - f;
    float d = dot(r, r);
    if (d < a) { b = a; a = d; id = g + c; } else if (d < b) b = d;
  }
  return vec4(sqrt(b) - sqrt(a), h1(id), h1(id + 7.7), sqrt(a));
}
void main() {
  vec2 uv = (gl_FragCoord.xy - .5 * R) / R.y, p = uv * mat2(.87, -.5, .5, .87);
  vec4 a = facet(p * 1.9 + vec2(0., scroll * .35) + m * .05), b = facet(p * 4.6 + vec2(9., scroll * .8) - m * .11);
  vec3 na = normalize(vec3(a.yz - .5, .5)), nb = normalize(vec3(b.yz - .5, .42));
  vec3 L = normalize(vec3(m * 1.5 + .55 * vec2(sin(t * .16), cos(t * .12)), .75));
  float fa = pow(max(dot(na, L), 0.), 7.), fb = pow(max(dot(nb, L), 0.), 12.);
  float ea = smoothstep(.045, 0., a.x), eb = smoothstep(.05, 0., b.x);
  vec3 c = mix(vec3(.020, .011, .038), vec3(.034, .018, .062), a.y);
  c += A * (fa * .085 + ea * (.02 + fa * .30)) + B * (fb * .07 + eb * fb * .22);
  // the pointer carries a lamp
  float lamp = exp(-dot(uv - m * vec2(.5 * R.x / R.y, .5), uv - m * vec2(.5 * R.x / R.y, .5)) * 5.);
  c += A * lamp * (.025 + ea * .16 + fa * .05);
  for (int i = 0; i < 4; i++) {
    float age = P[i].z; if (age < 0.) continue;
    float d = length(uv - P[i].xy), w = exp(-pow((d - age * .95) * 7., 2.)) * P[i].w * exp(-age * 1.5);
    c += (A + .25) * w * (.05 + ea * .9 + fa * .5 + eb * .25);
  }
  c *= 1. - .55 * smoothstep(.35, 1.15, length(uv * vec2(.8, 1.)));
  c += (h1(gl_FragCoord.xy + fract(t)) - .5) / 190.;
  o = vec4(c, 1.);
}`;

export function geode(target) {
  canvas = target;
  gl = canvas.getContext('webgl2', { alpha: false, antialias: false, powerPreference: 'low-power' });
  if (!gl) return canvas.remove();
  const make = (type, code) => {
    const s = gl.createShader(type);
    gl.shaderSource(s, code);
    gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s));
    return s;
  };
  const prog = gl.createProgram();
  try {
    gl.attachShader(prog, make(gl.VERTEX_SHADER, '#version 300 es\nvoid main(){vec2 p=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.);gl_Position=vec4(p,0.,1.);}'));
    gl.attachShader(prog, make(gl.FRAGMENT_SHADER, CODE));
  } catch {
    return canvas.remove();
  }
  gl.linkProgram(prog);
  gl.useProgram(prog);
  at = Object.fromEntries(['R', 'm', 't', 'scroll', 'A', 'B', 'P'].map((n) => [n, gl.getUniformLocation(prog, n)]));
  addEventListener('pointermove', (e) => ((aim[0] = (e.clientX / innerWidth) * 2 - 1), (aim[1] = 1 - (e.clientY / innerHeight) * 2)), { passive: true });
  addEventListener('resize', size);
  document.addEventListener('visibilitychange', () => !document.hidden && go());
  addEventListener('scroll', () => still.matches && draw(performance.now()), { passive: true });
  size();
  go();
}

function size() {
  // soft light does not need every pixel
  const k = innerWidth > 900 ? 0.5 : 0.6;
  canvas.width = Math.max(1, Math.round(innerWidth * k));
  canvas.height = Math.max(1, Math.round(innerHeight * k));
  if (gl) draw(performance.now());
}

/** The colour of everything: the light, and the light under it. */
export function tint(a, b) {
  want.a = hex(a);
  want.b = hex(b);
  if (still.matches && gl) ((now.a = [...want.a]), (now.b = [...want.b]), draw(performance.now()));
}

/** Something happened there (a place on the screen): it runs through the stone. */
export function wave(x, y, strength = 1) {
  if (still.matches) return;
  waves.unshift({ x: (x - innerWidth / 2) / innerHeight, y: (innerHeight / 2 - y) / innerHeight, at: performance.now(), strength });
  waves.length = Math.min(4, waves.length);
}

let on = false;
let last = 0;
function go() {
  if (on || still.matches) return;
  on = true;
  requestAnimationFrame(frame);
}
function frame(ms) {
  if (document.hidden) return (on = false);
  // thirty a second, or sixty while a wave runs
  if (ms - last > (waves.length && ms - waves[0].at < 2600 ? 14 : 31)) draw(ms);
  requestAnimationFrame(frame);
}
function draw(ms) {
  last = ms;
  for (const k of ['a', 'b']) now[k] = now[k].map((v, i) => v + (want[k][i] - v) * 0.07);
  now.m = now.m.map((v, i) => v + (aim[i] - v) * 0.06);
  gl.viewport(0, 0, canvas.width, canvas.height);
  gl.uniform2f(at.R, canvas.width, canvas.height);
  gl.uniform2f(at.m, ...now.m);
  gl.uniform1f(at.t, still.matches ? 12 : ms / 1000);
  gl.uniform1f(at.scroll, -scrollY / innerHeight);
  gl.uniform3f(at.A, ...now.a);
  gl.uniform3f(at.B, ...now.b);
  const p = new Float32Array(16).fill(-1);
  waves.forEach((w, i) => p.set([w.x, w.y, (ms - w.at) / 1000, w.strength], i * 4));
  gl.uniform4fv(at.P, p);
  gl.drawArrays(gl.TRIANGLES, 0, 3);
}
