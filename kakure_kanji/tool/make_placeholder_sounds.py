"""仮の効果音（WAV）をプログラムで作る。

本番の音（効果音ラボ https://soundeffect-lab.info/ ）に差し替えるときは、
assets/sounds/ の同じ名前のファイルを置き換え、lib/features/sound/sound_effects.dart の
拡張子を合わせる。
"""
import math
import struct
import wave

RATE = 22050


def tone(f, dur, kind='sine', vol=0.3, f2=None, start=0.0):
    n = int(RATE * dur)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / n
        fr = f if f2 is None else f * (f2 / f) ** t
        ph += 2 * math.pi * fr / RATE
        if kind == 'sine':
            v = math.sin(ph)
        elif kind == 'tri':
            v = 2 / math.pi * math.asin(math.sin(ph))
        elif kind == 'square':
            v = 1.0 if math.sin(ph) >= 0 else -1.0
        else:  # saw
            v = 2 * ((ph / (2 * math.pi)) % 1) - 1
        env = math.exp(-5 * t) * min(1, i / (RATE * 0.004))
        out.append(v * env * vol)
    return start, out


def mix(parts, total):
    buf = [0.0] * int(RATE * total)
    for start, data in parts:
        s = int(RATE * start)
        for i, v in enumerate(data):
            if s + i < len(buf):
                buf[s + i] += v
    return buf


def save(name, buf):
    with wave.open(f'assets/sounds/{name}.wav', 'w') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b''.join(
            struct.pack('<h', int(max(-1, min(1, v)) * 32000)) for v in buf))


def at(t, p):
    return (t, p[1])


save('select', mix([tone(880, .12, 'sine', .45, 1320)], .14))
save('deselect', mix([tone(520, .1, 'sine', .4, 340)], .12))
save('correct', mix([at(i * .06, tone(f, .5, 'tri', .22))
                     for i, f in enumerate([1568, 2093, 2637, 3136])], .75))
save('wrong', mix([tone(180, .12, 'square', .12), at(.15, tone(160, .14, 'square', .12))], .32))
save('already', mix([tone(660, .4, 'sine', .35, 440)], .42))
save('clear', mix([at(t, tone(f, .35, 'tri', .22)) for f, t in
                   [(523, 0), (659, .14), (784, .28), (1047, .42), (784, .62), (1047, .76)]]
                  + [at(t, tone(f / 2, .35, 'sine', .12)) for f, t in
                     [(523, 0), (659, .14), (784, .28), (1047, .42), (784, .62), (1047, .76)]],
                  1.2))
save('register', mix([tone(2400, .35, 'saw', .06, 5200), at(.05, tone(3200, .5, 'tri', .16))], .6))
print('ok')
