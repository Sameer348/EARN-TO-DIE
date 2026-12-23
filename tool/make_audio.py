"""Synthesises every sound (stdlib only). Run: python3 tool/make_audio.py"""
import math, os, random, struct, wave
R = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
rnd = random.Random(4)
tau = 2 * math.pi

def save(name, s, peak=.85):
    m = max(abs(v) for v in s) or 1
    with wave.open(f'{OUT}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(b''.join(struct.pack('<h', int(v / m * peak * 32767)) for v in s))

def lp(s, a):
    y, out = 0., []
    for v in s:
        y += a * (v - y); out.append(y)
    return out

def noise(n): return [rnd.uniform(-1, 1) for _ in range(n)]
def env(s, d, a=.003): return [v * min(1, i / R / a) * math.exp(-i / R / d) for i, v in enumerate(s)]
def mix(*xs):
    out = [0.] * max(map(len, xs))
    for x in xs:
        for i, v in enumerate(x): out[i] += v
    return out
def gain(s, g): return [v * g for v in s]
def sweep(f0, f1, d, tone=math.sin):
    ph, out, n = 0., [], int(R * d)
    for i in range(n):
        ph += tau * (f0 * (f1 / f0) ** (i / n)) / R; out.append(tone(ph))
    return out
def sq(p): return 1. if math.sin(p) > 0 else -1.
def saw(p): return (p / tau % 1) * 2 - 1
def drive(s, k): return [math.tanh(v * k) for v in s]

# Engine: a whole number of cycles, so the loop is seamless.
n = R; f = 45
eng = [sum(math.sin(tau * f * h * i / R + h * h) / h ** .8 for h in (1, 2, 3, 4, 5, 6, 8)) * (1 + .35 * math.sin(tau * 15 * i / R)) for i in range(n)]
save('engine', lp(drive(eng, .8), .35), .7)
b = lp(noise(R), .4); fade = 2000
b = [b[i] * (i / fade) + b[R - fade + i] * (1 - i / fade) if i < fade else b[i] for i in range(R - fade)]
save('boost', b, .7)
for k in range(3):
    save(f'splat{k}', mix(env(lp(noise(int(R * .3)), .25 + k * .1), .05), gain(env(sweep(260 - k * 40, 60, .3), .06), .8), [0.] * 900 + gain(env(lp(noise(4000), .5), .03), .5)))
save('crunch', mix(env(drive(lp(noise(R // 2), .6), 2), .08), gain(env(sweep(180, 50, .5, sq), .07), .5), gain(env(sweep(1900, 1500, .3), .04), .25)))
save('crate', mix(env(lp(noise(R // 3), .45), .05), gain(env(sweep(420, 200, .2, sq), .03), .4), [0.] * 1500 + gain(env(lp(noise(R // 4), .5), .04), .5)))
save('explode', drive(mix(env(lp(noise(int(R * 1.3)), .12), .32), env(sweep(130, 28, 1.2), .3)), 2.4), .95)
save('gun', mix(env(lp(noise(R // 8), .7), .02), gain(env(sweep(300, 90, .12), .03), .9)), .6)
save('slam', drive(mix(env(sweep(90, 26, .9), .25), env(lp(noise(R), .06), .2)), 3), .95)
save('acid', env([v * math.sin(i / 60) for i, v in enumerate(lp(noise(R // 3), .3))], .1), .5)
save('click', mix(env(sweep(900, 500, .05), .012), gain(env(noise(800), .006), .4)), .5)
save('cash', mix(env(sweep(1320, 1320, .3), .05), [0.] * 1400 + env(sweep(1980, 1980, .35), .08)), .5)
save('pickup', mix(*[[0.] * (i * 1500) + env(sweep(x, x, .3), .08) for i, x in enumerate((523, 659, 880))]), .6)
save('upgrade', mix(env(drive(lp(noise(R // 4), .6), 2), .03), *[[0.] * (2200 + i * 1700) + env(sweep(x, x, .5, lambda p: math.sin(p) + .3 * sq(p)), .13) for i, x in enumerate((392, 523, 784))]), .7)
save('stunt', mix(*[[0.] * (i * 1100) + env(sweep(x, x, .4, lambda p: math.sin(p) + .25 * saw(p)), .1) for i, x in enumerate((440, 554, 659, 880))]), .6)

def horn(notes, step, d):
    return mix(*[[0.] * int(i * step * R) + env(lp(mix(sweep(x, x, d, saw), gain(sweep(x * 1.006, x * 1.006, d, saw), .8)), .25), d * .45, .01) for i, x in enumerate(notes) if x])
save('win', horn([196, 262, 330, 392, 0, 330, 523], .14, .9), .8)
save('lose', horn([220, 208, 175, 131], .26, 1.1), .75)

# Music: tails wrap to the start so loops stay seamless.
def track(name, bpm, bars, bass, lead, hat):
    beat = R * 60 / bpm; N = int(beat * 4 * bars); out = [0.] * N
    def put(t, s, g):
        o = int(t * beat)
        for i, v in enumerate(s): out[(o + i) % N] += v * g
    kick = env(sweep(120, 42, .3), .1); sn = mix(env(lp(noise(R // 4), .6), .06), gain(env(sweep(190, 150, .2), .05), .7)); ht = env(noise(R // 16), .015)
    for bar in range(bars):
        root = bass[bar % len(bass)]
        for e in range(8):
            t = bar * 4 + e / 2
            fz = root * (1 if e % 4 != 3 else 1.189)
            put(t, env(lp(drive(mix(sweep(fz, fz, .34, saw), sweep(fz * 1.5, fz * 1.5, .34, saw)), 1.6), .16), .16, .005), .5)
            if hat: put(t, ht, .16); put(t + .25, ht, .07)
        for t in (0, 1.5, 2): put(bar * 4 + t, kick, .9)
        for t in (1, 3): put(bar * 4 + t, sn, .5 if hat else .22)
        for j, m in enumerate(lead[bar % len(lead)]):
            if m: put(bar * 4 + j * .5, env(lp(sweep(m, m, .7, sq), .12), .22, .01), .2)
    save(name, out, .75)
E1, G1, A1, D1, C1 = 41.2, 49, 55, 36.7, 32.7
track('music_drive', 138, 8, [E1 * 2, E1 * 2, G1 * 2, A1 * 2, E1 * 2, E1 * 2, C1 * 2, D1 * 2],
      [[330, 0, 392, 0, 440, 392, 0, 330], [0] * 8, [392, 0, 440, 0, 494, 440, 0, 392], [440, 0, 0, 392, 0, 330, 294, 0],
       [330, 0, 392, 0, 440, 494, 0, 587], [0] * 8, [523, 0, 494, 0, 392, 0, 330, 0], [294, 0, 330, 0, 370, 0, 392, 0]], True)
track('music_garage', 84, 4, [E1 * 2, G1 * 2, A1 * 2, D1 * 2],
      [[165, 0, 196, 0, 247, 0, 0, 220], [196, 0, 0, 247, 0, 294, 0, 0], [220, 0, 262, 0, 330, 0, 294, 0], [147, 0, 0, 185, 0, 220, 0, 0]], False)
