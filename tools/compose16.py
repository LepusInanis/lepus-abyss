"""Original Lepus score and Foley. Run python3 tools/compose16.py with NumPy and ffmpeg.

No sampled audio or input MIDI. Pitch units are semitones relative to D4.
One short melodic cell (D, F, A, G) recurs over the four arrangements.
"""
import math
from pathlib import Path
import subprocess
import wave
import numpy as np

BASE = Path(__file__).resolve().parents[1] / "modules/audio"
S = 24000
R = np.random.default_rng(1606)
sin = np.sin
tau = math.tau
exp = np.exp


def air(n, width=1):
    return np.convolve(R.normal(size=n), np.ones(width) / math.sqrt(width), mode="same")


def envelope(t, attack, release):
    return np.minimum(1, t / attack) * np.minimum(1, (t[-1] - t) / release)


def note(pitch, duration, instrument):
    t = np.arange(round(S * duration)) / S
    w = 293.6648 * 2 ** (pitch / 12)
    a = tau * w * t
    if instrument == "lute":
        v = (sin(a) + .36 * sin(a * 2.003) + .17 * sin(a * 3.002) * exp(-4 * t))
        v += .065 * air(len(t), 3) * exp(-120 * t)
        return v * exp(-3.2 * t) * envelope(t, .006, .14)
    if instrument == "reed":
        a += sin(5 * tau * t) * .13 * (1 - exp(-3 * t))
        v = sin(a) + .21 * sin(2 * a) + .07 * sin(3 * a) + .018 * air(len(t), 6)
        return v * envelope(t, .11, .21) * (.87 + .13 * sin(2 * tau * t))
    if instrument == "drum":
        return (sin(58 * tau * t - 5 * exp(-48 * t)) + .22 * air(len(t), 6) * exp(-40 * t)) * exp(-8 * t) * envelope(t, .002, .07)
    # Slightly detuned bowed strings
    v = .6 * sin(.998 * a) + .55 * sin(1.002 * a) + .29 * sin(2 * a) + .17 * sin(3.002 * a)
    return v * envelope(t, .29, .48)


DM, G, F, BB, C, A = [(0,3,7), (5,9,12), (3,7,10), (-4,0,3), (-2,2,5), (-5,-1,2)]
THEMES = {
    "menu": (72, [DM,BB,F,C,G,BB,A,DM],
             [[0,3,7,5],[3,None,0,-2],[3,7,10,12],[10,None,5,None],[5,7,9,12],[8,7,3,None],[2,0,-1,None],[0,None,None,None]]),
    "meadow": (64, [DM,F,C,G,DM,BB,C,DM],
               [[None,None,0,3],[7,None,3,None],[2,5,None,None],[0,None,None,None],[None,3,7,5],[3,None,0,None],[-2,2,0,-2],[0,None,None,None]]),
    "town": (87, [F,C,G,DM,F,BB,C,F],
             [[3,7,10,12],[14,12,10,5],[5,9,12,9],[7,None,3,None],[3,7,10,7],[8,7,3,0],[2,3,5,2],[3,None,None,None]]),
    "danger": (110, [DM,DM,BB,A,DM,G,BB,A],
               [[0,None,3,None],[7,5,3,0],[8,None,7,3],[2,None,-1,None],[0,3,7,5],[0,5,9,7],[8,7,3,0],[2,0,-1,None]]),
}


def score(key, bpm, changes, tune):
    beat = 60 / bpm
    y = np.zeros((int(S * beat * 68),2))

    def emit(bar, start, length, pitch, voice, gain, pan):
        at = round((4 * bar + start) * beat * S)
        v = note(pitch, length * beat, voice)
        y[at:at+len(v)] += (v * gain)[:,None] * [1-pan,1+pan]

    for bar, chord in enumerate(changes * 2):
        root, third, fifth = chord
        emit(bar, 0, 4.4, root-12, "bow", .25, -.06)
        emit(bar, .1, 4.2, fifth-12, "bow", .105, .26)
        if key != "meadow" or bar % 4 != 3:
            for j, step in enumerate([root-12, fifth-12, third, fifth-12, root, third, fifth, third]):
                if j % 2 and key in ["meadow","menu"] and bar < 8:
                    continue
                emit(bar, j*.5, 1.86, step, "lute", .28 if j%4 == 0 else .18, (-1)**j * .29)
        if key in ["town", "danger"]:
            for pulse in ([0,1.5,2,3.5] if key == "danger" else [0,2]):
                emit(bar, pulse, .85, 0, "drum", .42 if pulse == 0 else .29, 0)
        phrase = tune[bar % 8]
        for j, pitch in enumerate(phrase):
            if pitch is None:
                continue
            length = 1.87 if j < 3 and phrase[j+1] is None else 1.03
            voice = "lute" if bar<8 and key in ["town","meadow"] else "reed"
            emit(bar, j, length, pitch + (12 if voice == "lute" else 0), voice, .39, -.13)
            if bar >= 8 and j%2 == 0:
                emit(bar, j+.23, 1.65, chord[j]+12, "lute", .14, .32)
    for delay, vol in [(.136,.112),(.241,.077),(.374,.054),(.51,.031)]:
        d = int(delay*S)
        y[d:] += vol*y[:-d,::-1]
    y *= min(.70 / np.max(abs(y)), .15 / np.std(y))
    print(key, len(y)/S, np.std(y))
    subprocess.run(["ffmpeg","-loglevel","error","-y","-f","f32le","-ar",str(S),"-ac","2","-i","-",
                    "-c:a","libvorbis","-q:a","2","-fflags","+bitexact",str(BASE / (key+".ogg"))],
                   input=y.astype("<f4").tobytes(),check=True)


def bank():
    data, index = [], []
    # name, seconds, resonant modes in Hz, amount and colour of the transient
    palette = [
        ("wood",.35,[119,262,615],.58,7), ("stone",.34,[253,680,1190],.64,3),
        ("metal",.81,[606,926,1577,2719],.23,2), ("block",.55,[430,911,2031],.6,2),
        ("step",.23,[77,125],1.2,12), ("cloth",.24,[],1,6), ("door",.54,[102,305,831],.4,10),
        ("crack",.63,[],1,4), ("pickup",.19,[684,1093],.43,3), ("hurt",.32,[122,253],.65,18),
        ("cast",.42,[],1,4), ("splash",.51,[],1,13), ("bite",.31,[270,486],.48,8),
        ("reel",.23,[420,721],1.4,5), ("blade",.35,[588,1084],2.3,6),
        ("bird",.64,[1980],.02,1), ("howl",1.34,[326,652,978],.03,6),
        ("bark",.39,[296,588],.31,13), ("growl",.86,[77,159,241],.72,22),
        ("ok",.26,[660,990],.012,4), ("error",.23,[208,266],.03,6),
        ("wind",3.8,[],1,125), ("water",3.6,[],1,20), ("rain",3.3,[],1,5),
        ("fire",2.85,[],1,61), ("forest",3.7,[],1,17),
        ("cave",3.35,[68,70,143],.58,157), ("town",3.5,[],1,74)]
    for key, seconds, modes, noise, width in palette:
        n = round(seconds * S)
        t = np.arange(n)/S
        p = t / seconds
        phase = t.copy()
        env = exp(-5 * p)
        transient = exp(-15 * p)
        if seconds > 2:
            env = .62 + .18*sin(t*4.17) + .16*sin(t*7.73)
            transient = env
        elif key in ["cloth","cast","blade","splash"]:
            transient = sin(p*math.pi)**2
            env = transient*.24
        elif key in ["crack","reel"]:
            transient = (sin(17 * math.pi * p)**16+.18)*exp(-2*p)
            env = transient
        elif key in ["bite","pickup"]:
            phase = t + p*t*.43
        elif key in ["hurt","bark","door"]:
            phase = t - p*t*.24
        elif key in ["bird","howl","growl"]:
            phase = t + seconds*.017*sin(8*p)
            env = sin(p*math.pi)**2 * (.65+.35*sin(p*(43 if key=="bird" else 97)))
            transient = env
        y = noise * air(n,width) * transient
        for i, hz in enumerate(modes):
            y += sin(tau*hz*phase) * env / (i+1)
        if key in ["rain","water","splash","fire","cave"]:
            for _ in range({"rain":210,"water":53,"fire":32,"splash":25,"cave":2}[key]):
                a = int(R.uniform(.035,.94)*n)
                d = min(n-a, 2048)
                sq = t[:d]
                pulse = sin(tau*R.uniform(335,2500)*sq*(1+8*sq)) if key!="fire" else air(d,2)
                y[a:a+d] += R.uniform(.3,3) * pulse * exp(-sq*R.uniform(54,406))
        if key=="town":
            for i in range(8):
                y += .7*sin(tau*R.uniform(125,253)*t+sin(20*t)) * sin(3*(i+1)*t)**4
        if seconds < 2:
            y *= envelope(t,.003,.038)
        else:
            # Seamless overlapping splice.
            fade = np.linspace(0,1,2400)
            y[:2400] = fade*y[:2400]+(1-fade)*y[-2400:]
            y = y[:-2400]
        y = np.tanh(y * .18 / np.std(y))
        index.append((key,sum(map(len,data)),len(y)))
        data.append((y*27100).astype("<i2"))
    with wave.open(str(BASE / "bank.wav"),"wb") as pcm:
        pcm.setparams((1,2,S,0,"NONE",""))
        pcm.writeframes(np.concatenate(data).tobytes())
    with open(BASE / "bank.gd","w",encoding="utf-8") as script:
        script.write("extends RefCounted\n# Generated by tools/compose16.py. Offsets in mono frames.\nconst INDEX := {\n")
        for key, offset, count in index:
            script.write(f'\t"{key}":[{offset},{count}],\n')
        script.write("}\n")


if __name__ == "__main__":
    for name, data in THEMES.items():
        score(name, *data)
    bank()
