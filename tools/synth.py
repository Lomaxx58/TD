"""Sintetizador y compositor procedural para la música y los efectos de Torres del Reino.
Genera .ogg (música en bucle) y .wav (efectos) sin usar muestras externas."""
import numpy as np, os, subprocess, sys
from scipy.signal import lfilter, butter, fftconvolve

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else "out"
MUS = os.path.join(OUT, "music"); SFX = os.path.join(OUT, "sfx")
os.makedirs(MUS, exist_ok=True); os.makedirs(SFX, exist_ok=True)

def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
def t_(n): return np.arange(n) / SR

def env_adsr(n, a=0.01, d=0.1, s=0.7, r=0.2):
    a_n, d_n, r_n = int(a*SR), int(d*SR), int(r*SR)
    s_n = max(0, n - a_n - d_n - r_n)
    e = np.concatenate([np.linspace(0, 1, max(a_n,1)), np.linspace(1, s, max(d_n,1)),
                        np.full(s_n, s), np.linspace(s, 0, max(r_n,1))])
    return np.pad(e, (0, max(0, n-len(e))))[:n]

def lp(x, fc, order=2):
    b, a = butter(order, min(fc/(SR/2), 0.99), 'low'); return lfilter(b, a, x)
def hp(x, fc, order=2):
    b, a = butter(order, min(fc/(SR/2), 0.99), 'high'); return lfilter(b, a, x)
def bp(x, lo, hi):
    b, a = butter(2, [lo/(SR/2), min(hi/(SR/2),0.99)], 'band'); return lfilter(b, a, x)

rng = np.random.default_rng(7)

# ---------------------------------------------------------------- instrumentos
def saw(f, t):
    return 2 * ((t * f) % 1.0) - 1
def tri(f, t):
    return 2 * np.abs(2 * ((t * f) % 1.0) - 1) - 1

def pluck(m, dur, bright=0.5, decay=0.996):
    f = hz(m); N = int(SR / f); n = int(dur * SR) + SR // 2
    x = np.zeros(n); burst = rng.uniform(-1, 1, N)
    burst = lp(burst, 1500 + 6000*bright); x[:N] = burst
    a = np.zeros(N + 2); a[0] = 1; a[N] = -decay*0.5; a[N+1] = -decay*0.5
    y = lfilter([1.0], a, x)
    return y / (np.max(np.abs(y)) + 1e-9) * env_adsr(n, 0.002, 0.05, 1.0, 0.25)

def harp(m, dur):
    return pluck(m, dur, 0.35, 0.998)

def pad(m, dur, bright=1200):
    n = int((dur + 0.6) * SR); t = t_(n); f = hz(m); y = np.zeros(n)
    for det in (-0.12, 0.0, 0.11):
        y += saw(f * 2**(det/12), t + rng.uniform(0,1))
    y = lp(y, bright, 2) / 3
    return y * env_adsr(n, 0.35, 0.3, 0.8, 0.6)

def strings(m, dur):
    n = int((dur + 0.4) * SR); t = t_(n); f = hz(m)
    vib = 1 + 0.004*np.sin(2*np.pi*5.2*t)
    ph = np.cumsum(f*vib)/SR
    y = sum((2*((ph*k*2**(d/1200)+rng.uniform()) % 1)-1)/k**0.2 for k,d in ((1,-6),(1,7),(2,0)))
    y = lp(y, 2600, 2)/3
    return y * env_adsr(n, 0.12, 0.2, 0.85, 0.35)

def flute(m, dur):
    n = int((dur + 0.15) * SR); t = t_(n); f = hz(m)
    vib = 1 + 0.006*np.sin(2*np.pi*5.5*t) * np.clip(t*3, 0, 1)
    ph = np.cumsum(f*vib)/SR
    y = np.sin(2*np.pi*ph) + 0.25*np.sin(4*np.pi*ph) + 0.08*np.sin(6*np.pi*ph)
    breath = lp(rng.normal(0, 1, n), 3000) * 0.05
    return (y + breath) * env_adsr(n, 0.04, 0.1, 0.8, 0.12)

def brass(m, dur):
    n = int((dur + 0.15) * SR); t = t_(n); f = hz(m); y = saw(f, t) + 0.6*saw(f*1.003, t)
    e = env_adsr(n, 0.04, 0.15, 0.75, 0.12)
    # filtro que se abre con la envolvente (por bloques)
    out = np.zeros(n); blk = 512
    for i in range(0, n, blk):
        fc = 500 + 3200 * e[min(i, n-1)]
        out[i:i+blk] = lp(y[i:i+blk+64], fc)[:len(out[i:i+blk])]
    return out * e * 0.6

def bell(m, dur):
    n = int((dur + 1.5) * SR); t = t_(n); f = hz(m)
    mod = np.sin(2*np.pi*f*3.5*t) * 2.5*np.exp(-t*3)
    y = np.sin(2*np.pi*f*t + mod) * np.exp(-t*2.2)
    return y * env_adsr(n, 0.002, 0.1, 1, 0.3)

def bass(m, dur):
    n = int((dur + 0.1) * SR); t = t_(n); f = hz(m)
    y = np.sin(2*np.pi*f*t) + 0.35*tri(f, t) + 0.15*np.sin(4*np.pi*f*t)
    return y * env_adsr(n, 0.01, 0.15, 0.7, 0.08)

def chip(m, dur):
    n = int((dur + 0.05) * SR); t = t_(n); f = hz(m)
    y = np.sign(np.sin(2*np.pi*f*t)) * 0.5 + 0.5*tri(f, t)
    return lp(y, 4000) * env_adsr(n, 0.005, 0.08, 0.6, 0.05) * 0.6

INSTR = dict(pluck=pluck, harp=harp, pad=pad, strings=strings, flute=flute, brass=brass,
             bell=bell, bass=bass, chip=chip)

# ---------------------------------------------------------------- percusión
def kick(dur=0.4):
    n = int(dur*SR); t = t_(n); f = 50 + 110*np.exp(-t*30)
    return np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-t*8)
def snare(dur=0.25):
    n = int(dur*SR); t = t_(n)
    return (bp(rng.normal(0,1,n), 1200, 7000)*0.8 + np.sin(2*np.pi*190*t)*0.5) * np.exp(-t*18)
def hat(dur=0.06):
    n = int(dur*SR); t = t_(n); return hp(rng.normal(0,1,n), 7000) * np.exp(-t*60) * 0.5
def shaker(dur=0.08):
    n = int(dur*SR); t = t_(n); return bp(rng.normal(0,1,n), 4000, 9000) * np.sin(np.pi*t/dur) * 0.35
def tom(m=45, dur=0.5):
    n = int(dur*SR); t = t_(n); f = hz(m)*(1+0.5*np.exp(-t*20))
    return np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-t*6)
def timpani(m=38, dur=1.2):
    n = int(dur*SR); t = t_(n); f = hz(m)*(1+0.08*np.exp(-t*8))
    y = np.sin(2*np.pi*np.cumsum(f)/SR) + 0.3*np.sin(2*np.pi*np.cumsum(f*1.5)/SR)
    y += lp(rng.normal(0,1,n), 600) * 0.3 * np.exp(-t*25)
    return y * np.exp(-t*3)

DRUM = dict(k=kick, s=snare, h=hat, sh=shaker, t=lambda: tom(45), tl=lambda: tom(40), ti=timpani)

def reverb_ir(sec=2.2, damp=3000, seed=1):
    r = np.random.default_rng(seed); n = int(sec*SR); t = t_(n)
    ir = r.normal(0, 1, n) * np.exp(-t * 3.2 / sec * 2)
    ir = lp(ir, damp); ir[:int(0.012*SR)] = 0
    return ir / np.sqrt(np.sum(ir**2))

IR_L, IR_R = reverb_ir(seed=1), reverb_ir(seed=2)

# ---------------------------------------------------------------- composición
MODES = {
    "major": [0,2,4,5,7,9,11], "minor": [0,2,3,5,7,8,10], "dorian": [0,2,3,5,7,9,10],
    "phrygdom": [0,1,4,5,7,8,10], "phrygian": [0,1,3,5,7,8,10], "harmminor": [0,2,3,5,7,8,11],
}

def scale_note(root, mode, degree, octave=0):
    sc = MODES[mode]; o, d = divmod(degree, 7)
    return root + sc[d] + 12*(o + octave)

def chord(root, mode, deg):
    return [scale_note(root, mode, deg + k) for k in (0, 2, 4)]

class Track:
    def __init__(self, bars, bpm, beats=4):
        self.bpm = bpm; self.beat = 60.0/bpm; self.bars = bars; self.beats = beats
        self.L = int(bars*beats*self.beat*SR)
        self.tail = int(3*SR)
        self.buf = {}  # bus -> estéreo
    def add(self, bus, sig, start_beat, vol=1.0, pan=0.0):
        if bus not in self.buf:
            self.buf[bus] = np.zeros((2, self.L + self.tail + SR*4))
        b = self.buf[bus]; s = max(0, int(start_beat*self.beat*SR))
        sig = sig[: b.shape[1] - s] * vol
        l = np.cos((pan+1)*np.pi/4); r = np.sin((pan+1)*np.pi/4)
        b[0, s:s+len(sig)] += sig*l*1.41; b[1, s:s+len(sig)] += sig*r*1.41
    def render(self, rev_amount=0.25, bus_rev=None):
        bus_rev = bus_rev or {}
        mix = np.zeros((2, self.L + self.tail + SR*4))
        for bus, b in self.buf.items():
            mix += b
            amt = bus_rev.get(bus, rev_amount)
            if amt > 0:
                wl = fftconvolve(b[0], IR_L)[:mix.shape[1]]; wr = fftconvolve(b[1], IR_R)[:mix.shape[1]]
                mix[0] += wl*amt; mix[1] += wr*amt
        # plegar la cola al inicio para que el bucle sea continuo
        out = mix[:, :self.L].copy(); extra = mix[:, self.L:]
        k = 0
        while k < extra.shape[1]:
            seg = extra[:, k:k+self.L]; out[:, :seg.shape[1]] += seg; k += self.L
        return out

def master(x, target=0.85):
    x = x - np.mean(x, axis=1, keepdims=True)
    x = np.tanh(x / (np.max(np.abs(x)) + 1e-9) * 1.4)
    return x / np.max(np.abs(x)) * target

def save_ogg(name, x, q=4):
    wav = os.path.join(MUS, name + ".wav")
    write_wav(wav, x)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", str(q),
                    os.path.join(MUS, name + ".ogg")], check=True)
    os.remove(wav)

def write_wav(path, x, sr=SR):
    import wave
    if x.ndim == 1: x = x[None, :]
    data = (np.clip(x.T, -1, 1) * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(data.shape[1]); w.setsampwidth(2); w.setframerate(sr); w.writeframes(data.tobytes())

RHYTHMS = [  # patrones de melodía por compás (duraciones en pulsos)
    [1, 1, 1, 1], [1.5, 0.5, 1, 1], [2, 1, 1], [0.5, 0.5, 1, 2], [1, 0.5, 0.5, 2],
    [3, 1], [1, 1, 2], [0.5, 0.5, 0.5, 0.5, 1, 1], [2, 2], [1.5, 0.5, 2],
]

def make_melody(r, root, mode, prog, bars_per_chord, octave, density):
    """Melodía con estructura A A' B A, notas de acorde en tiempos fuertes."""
    nbars = len(prog) * bars_per_chord
    pats = [RHYTHMS[i] for i in r.choice(len(RHYTHMS), 4)]
    pats = [p for p in pats]
    if density < 0.5: pats = [[2, 2], [3, 1], [4], [2, 1, 1]]
    phrase = []  # (beat, dur, midi)
    cur = scale_note(root, mode, 0, octave) ; deg = 7*octave
    motif = None
    for bar in range(nbars):
        ch_deg = prog[(bar // bars_per_chord) % len(prog)]
        part = (bar // 4) % 4
        pat = pats[bar % 4] if part != 2 else pats[(bar+2) % 4]
        if part in (0, 3) and motif is not None and bar % 4 < len(motif) and bar >= 4:
            src = motif[bar % 4]
            for (b, d, dg) in src:
                shift = 0 if part == 3 else (2 if r.random() < 0.3 else 0)
                phrase.append((bar*4 + b, d, dg + shift, ch_deg))
            continue
        bar_notes = []; b = 0
        for i, d in enumerate(pat):
            strong = (b == 0 or b == 2)
            if strong:
                tones = [ch_deg + k for k in (0, 2, 4)]
                cands = [x + 7*o for x in tones for o in (octave-1, octave, octave+1)]
                deg = min(cands, key=lambda c: abs(c - deg) + r.random()*2.5)
            else:
                deg += r.choice([-2, -1, -1, 1, 1, 2])
            deg = int(np.clip(deg, 7*octave - 3, 7*octave + 9))
            bar_notes.append((b, d, deg))
            b += d
        if bar < 4:
            motif = (motif or []) + [bar_notes]
        for (b, d, dg) in bar_notes:
            phrase.append((bar*4 + b, d, dg, ch_deg))
    # resolver al final en la tónica
    if phrase:
        b, d, dg, c = phrase[-1]; phrase[-1] = (b, d, 7*octave, c)
    return [(b, d, scale_note(root, mode, dg)) for (b, d, dg, c) in phrase]

def compose(name, root, mode, bpm, prog, bars_per_chord, parts, seed, rev=0.25, loops=2):
    r = np.random.default_rng(seed)
    nbars = len(prog) * bars_per_chord * loops
    tr = Track(nbars, bpm)
    full_prog = prog * loops
    mel = make_melody(r, root, mode, full_prog, bars_per_chord, parts.get("mel_oct", 1), parts.get("density", 1))
    for bar in range(nbars):
        deg = full_prog[bar // bars_per_chord]
        ch = chord(root, mode, deg); b0 = bar * 4
        first = bar % bars_per_chord == 0
        if "pad" in parts and first:
            for m in ch:
                tr.add("pad", INSTR[parts["pad"]](m + 12*parts.get("pad_oct", 0), bars_per_chord*4*tr.beat), b0, parts.get("pad_vol", 0.12), r.uniform(-0.5, 0.5))
        if "bass" in parts:
            style = parts.get("bass_style", "root")
            if style == "root":
                if first or bars_per_chord == 1:
                    tr.add("bass", bass(ch[0]-24, 3.8*tr.beat), b0, 0.42)
            elif style == "pulse":
                for k in range(4):
                    tr.add("bass", bass(ch[0]-24 + (12 if k == 2 else 0), 0.9*tr.beat), b0 + k, 0.34)
            elif style == "gallop":
                for k in range(4):
                    for o, d in ((0, 0.5), (0.5, 0.25), (0.75, 0.25)):
                        tr.add("bass", bass(ch[0]-24, d*tr.beat*0.9), b0 + k + o, 0.3)
        if "arp" in parts:
            ins = INSTR[parts["arp"]]; step = parts.get("arp_step", 0.5)
            notes = ch + [ch[0]+12, ch[1]+12, ch[2]] if parts.get("arp_wide") else ch + [ch[0]+12]
            seq = notes + notes[-2:0:-1]
            k = 0; bb = 0.0
            while bb < 4 - 1e-6:
                m = seq[k % len(seq)] + 12*parts.get("arp_oct", 0)
                tr.add("arp", ins(m, step*tr.beat*1.6), b0 + bb, parts.get("arp_vol", 0.18), 0.35 if k % 2 else -0.35)
                bb += step; k += 1
        if "ostinato" in parts:
            ins = INSTR[parts["ostinato"]]
            for k in range(8):
                m = ch[0] + (12 if k % 4 == 2 else 0) + (7 if k % 4 == 3 else 0)
                tr.add("ost", ins(m - 12, 0.45*tr.beat), b0 + k*0.5, parts.get("ost_vol", 0.14), -0.2)
        if "chords" in parts and first:
            for i, m in enumerate(ch):
                tr.add("chords", INSTR[parts["chords"]](m, 1.8*tr.beat), b0, parts.get("chords_vol", 0.1), (i-1)*0.4)
        drums = parts.get("drums")
        if drums:
            for kind, beats, vol in drums:
                for bt in beats:
                    jitter = r.uniform(-0.005, 0.005)
                    tr.add("drums", DRUM[kind](), b0 + bt + jitter, vol, r.uniform(-0.2, 0.2) if kind in ("h", "sh") else 0)
    if "mel" in parts:
        ins = INSTR[parts["mel"]]
        # la melodía entra a partir del segundo bloque si 'mel_late'
        start_bar = parts.get("mel_start", 0)
        for (b, d, m) in mel:
            if b < start_bar*4: continue
            tr.add("mel", ins(m + 12*parts.get("mel_shift", 0), d*tr.beat*0.95), b, parts.get("mel_vol", 0.22), 0.1)
    if "counter" in parts:
        ins = INSTR[parts["counter"]]
        for (b, d, m) in mel[::2]:
            if b >= 8*4:
                tr.add("counter", ins(m - 12 + 4 - 4, d*tr.beat*1.8), b, parts.get("counter_vol", 0.08), -0.4)
    x = tr.render(rev, parts.get("bus_rev"))
    save_ogg(name, master(x, 0.8))
    print("música", name, f"{tr.L/SR:.1f}s")

def jingle(name, events, bpm, length_beats, rev=0.3):
    tr = Track(length_beats/4, bpm)
    tr.tail = int(0.1*SR)
    for (bus, ins, m, beat, dur, vol) in events:
        sig = INSTR[ins](m, dur*tr.beat) if ins in INSTR else DRUM[ins]()
        tr.add(bus, sig, beat, vol)
    mix = np.zeros((2, tr.L + SR*4))
    for bus, b in tr.buf.items():
        mix += b[:, :mix.shape[1]]
        mix[0] += fftconvolve(b[0], IR_L)[:mix.shape[1]]*rev; mix[1] += fftconvolve(b[1], IR_R)[:mix.shape[1]]*rev
    n = tr.L + SR*2; x = mix[:, :n]
    fade = np.ones(n); fade[-SR:] = np.linspace(1, 0, SR); x *= fade
    save_ogg(name, master(x, 0.8))
    print("jingle", name)

# ================================================================= MÚSICA
D_ = [("k",[0,2],0.5),("s",[1,3],0.25),("h",[0,0.5,1,1.5,2,2.5,3,3.5],0.12)]

def all_music():
    compose("menu", 50, "dorian", 80, [0, 6, 5, 6], 2,
        dict(pad="strings", pad_oct=-1, pad_vol=0.11, arp="harp", arp_step=0.5, arp_vol=0.16, arp_wide=True,
             mel="flute", mel_vol=0.2, mel_start=4, density=0.4, bass="bass", bass_style="root",
             drums=[("ti", [0], 0.25)], counter="strings", counter_vol=0.05), seed=11, rev=0.35)
    compose("nivel1", 55, "major", 112, [0, 4, 5, 3], 1,
        dict(pad="pad", pad_vol=0.06, arp="pluck", arp_step=0.5, arp_vol=0.15, mel="flute", mel_vol=0.2,
             bass="bass", bass_style="pulse", drums=[("k",[0,2],0.45),("sh",[0.5,1.5,2.5,3.5],0.3),("s",[3],0.15)]),
        seed=21, rev=0.2, loops=4)
    compose("nivel2", 52, "minor", 92, [0, 5, 2, 6], 2,
        dict(pad="pad", pad_vol=0.1, arp="bell", arp_step=1.0, arp_vol=0.08, mel="pluck", mel_vol=0.22, density=0.6,
             bass="bass", bass_style="root", counter="flute", counter_vol=0.07,
             drums=[("tl",[0],0.3),("t",[2.5],0.2),("sh",[1,3],0.2)]), seed=33, rev=0.35)
    compose("nivel3", 53, "major", 100, [0, 2, 3, 4], 2,
        dict(pad="strings", pad_vol=0.08, arp="harp", arp_step=0.25, arp_vol=0.12, mel="flute", mel_vol=0.2,
             bass="bass", bass_style="root", drums=[("k",[0],0.3),("sh",[0.5,1.5,2.5,3.5],0.22),("t",[3.5],0.15)]),
        seed=45, rev=0.3)
    compose("nivel4", 57, "phrygdom", 122, [0, 1, 6, 0], 1,
        dict(arp="pluck", arp_step=0.25, arp_vol=0.12, mel="brass", mel_vol=0.18, bass="bass", bass_style="gallop",
             chords="pluck", chords_vol=0.14, drums=[("t",[0,1.5,2],0.4),("tl",[3],0.35),("sh",[0.5,1,2.5,3.5],0.25),("s",[1,3],0.12)]),
        seed=57, rev=0.22, loops=4)
    compose("nivel5", 49, "harmminor", 76, [0, 3, 5, 4], 2,
        dict(pad="pad", pad_vol=0.12, pad_oct=-1, arp="bell", arp_step=0.75, arp_vol=0.09, mel="flute", mel_vol=0.16,
             density=0.4, bass="bass", bass_style="root", drums=[("ti",[0],0.3),("tl",[2.5],0.15)]), seed=61, rev=0.45)
    compose("nivel6", 47, "minor", 104, [0, 5, 6, 0], 2,
        dict(pad="strings", pad_vol=0.09, arp="bell", arp_step=0.5, arp_vol=0.1, mel="flute", mel_vol=0.2,
             bass="bass", bass_style="pulse", ostinato="pluck", ost_vol=0.1,
             drums=[("k",[0,2.5],0.4),("s",[1,3],0.18),("h",[0.5,1.5,2.5,3.5],0.12)]), seed=73, rev=0.4)
    compose("nivel7", 50, "phrygian", 96, [0, 1, 0, 6], 2,
        dict(pad="pad", pad_vol=0.1, pad_oct=-1, arp="pluck", arp_step=0.5, arp_vol=0.11, mel="brass", mel_vol=0.14, density=0.6,
             bass="bass", bass_style="pulse", drums=[("tl",[0,0.75],0.35),("t",[2],0.25),("sh",[1,3],0.2),("s",[3.5],0.1)]),
        seed=81, rev=0.35)
    compose("nivel8", 48, "minor", 136, [0, 5, 2, 6], 1,
        dict(pad="strings", pad_vol=0.1, ostinato="strings", ost_vol=0.12, mel="brass", mel_vol=0.22,
             bass="bass", bass_style="gallop", chords="brass", chords_vol=0.07,
             drums=[("k",[0,1.5,2],0.5),("s",[1,3],0.3),("h",[0.5,1.5,2.5,3.5],0.12),("ti",[0],0.2)]), seed=99, rev=0.28, loops=4)
    # jingles
    C = 60
    ev = []
    for i, m in enumerate([C, C+4, C+7]):
        ev.append(("b", "brass", m, i*0.5, 0.45, 0.25))
    ev += [("b", "brass", C+12, 1.5, 2.5, 0.3), ("b", "brass", C+7, 1.5, 2.5, 0.2), ("b", "brass", C+4, 1.5, 2.5, 0.2),
           ("s", "strings", C-12, 1.5, 3, 0.2), ("d", "ti", 0, 0, 0, 0.4), ("d", "ti", 0, 1.5, 0, 0.5),
           ("a", "harp", C+16, 2.0, 1, 0.15), ("a", "harp", C+19, 2.25, 1, 0.15), ("a", "harp", C+24, 2.5, 1.5, 0.15)]
    jingle("victoria", ev, 110, 8)
    D = 62
    ev = [("s", "strings", D+7, 0, 1, 0.22), ("s", "strings", D+5, 1, 1, 0.22), ("s", "strings", D+3, 2, 1, 0.22),
          ("s", "strings", D+2, 3, 3, 0.24), ("s", "strings", D-10, 3, 3, 0.2), ("s", "strings", D-2, 3, 3, 0.15),
          ("d", "ti", 0, 3, 0, 0.45), ("p", "bell", D-12, 3, 2, 0.12)]
    jingle("derrota", ev, 70, 8)

# ================================================================= EFECTOS
def addp(x, seg, s=0):
    e = min(len(x), s + len(seg)); x[s:e] += seg[:e-s]; return x
def norm(x, v=0.8): return x / (np.max(np.abs(x)) + 1e-9) * v
def sfx(name, x, v=0.8): write_wav(os.path.join(SFX, name + ".wav"), norm(x, v), 22050) if False else write_wav(os.path.join(SFX, name + ".wav"), norm(_rs(x), v), 22050); print("sfx", name)
def _rs(x):  # 44100 -> 22050
    return lp(x, 10000)[::2]
def noise(n): return rng.normal(0, 1, n)
def sweep(f0, f1, dur, shape="sin"):
    n = int(dur*SR); f = np.geomspace(f0, f1, n); ph = np.cumsum(f)/SR
    return np.sin(2*np.pi*ph) if shape == "sin" else 2*(ph % 1)-1

def all_sfx():
    n = lambda d: int(d*SR)
    t = lambda d: t_(n(d))
    # disparos
    x = bp(noise(n(0.18)), 1500, 6000) * np.exp(-t(0.18)*30); x[:n(0.03)] += sweep(900, 400, 0.03)*0.5
    sfx("arco", x, 0.5)
    x = lp(noise(n(0.6)), 700) * np.exp(-t(0.6)*9) + kick(0.6)*1.2
    sfx("canon", x, 0.75)
    x = lp(noise(n(0.9)), 1200) * np.exp(-t(0.9)*5) + kick(0.9)*0.8 + bp(noise(n(0.9)), 2000, 6000)*np.exp(-t(0.9)*20)*0.4
    sfx("explosion", x, 0.8)
    x = sweep(2400, 1200, 0.25)*np.exp(-t(0.25)*12) + bell(84, 0.1)[:n(0.25)]*0.4
    sfx("hielo", x, 0.45)
    x = bp(noise(n(0.25)), 3000, 9000)*np.exp(-t(0.25)*10); x *= (np.sin(2*np.pi*60*t(0.25)) > 0) * 0.7 + 0.3
    sfx("rayo", x, 0.5)
    x = sweep(300, 120, 0.12, "saw")*np.exp(-t(0.12)*25) + bp(noise(n(0.12)), 800, 3000)*np.exp(-t(0.12)*40)
    sfx("ballesta", x, 0.6)
    x = np.zeros(n(0.4));
    for k in range(5):
        s = n(0.02 + k*0.06); seg = sweep(600+k*120, 900+k*150, 0.05)*np.exp(-t(0.05)*40)
        x[s:s+len(seg)] += seg
    x += lp(noise(n(0.4)), 900)*np.exp(-t(0.4)*8)*0.3
    sfx("veneno", x, 0.45)
    x = lp(noise(n(0.5)), 500)*np.exp(-t(0.5)*7) + sweep(200, 60, 0.5)*np.exp(-t(0.5)*5)
    sfx("mortero", x, 0.7)
    x = bp(noise(n(0.7)), 300, 2500) * np.sin(np.pi*t(0.7)/0.7)
    sfx("viento", x, 0.5)
    x = sweep(500, 1500, 0.3, "saw")*0.3 + np.sin(2*np.pi*880*t(0.3))*0.4; x *= np.exp(-t(0.3)*6)
    sfx("arcano", lp(x, 4000), 0.35)
    x = np.concatenate([np.zeros(n(0.0)), bp(noise(n(0.12)), 2500, 7000)*np.exp(-t(0.12)*30)])
    x2 = np.sin(2*np.pi*1200*t(0.12))*np.exp(-t(0.12)*30)*0.3
    sfx("espada", x + x2, 0.4)
    # economía e interfaz
    x = np.concatenate([np.sin(2*np.pi*1318*t(0.07)), np.sin(2*np.pi*1760*t(0.18))*np.exp(-t(0.18)*10)])
    sfx("moneda", x, 0.35)
    x = kick(0.25)*0.6 + lp(noise(n(0.25)), 1500)*np.exp(-t(0.25)*14)*0.6
    x2 = np.zeros(n(0.45)); x2[:len(x)] += x; x2[n(0.12):n(0.12)+len(x)] += x*0.8
    sfx("construir", x2, 0.6)
    x = np.zeros(n(0.6))
    for i, m in enumerate([72, 76, 79, 84]):
        s = n(i*0.08); seg = bell(m, 0.2)[:n(0.4)]; x[s:s+len(seg)] += seg[:len(x)-s]
    sfx("mejorar", x, 0.45)
    x = np.zeros(n(0.4))
    for i, m in enumerate([84, 79]):
        s = n(i*0.1); seg = np.sin(2*np.pi*hz(m)*t(0.2))*np.exp(-t(0.2)*15); x[s:s+len(seg)] += seg
    sfx("vender", x, 0.35)
    sfx("click", np.sin(2*np.pi*900*t(0.04))*np.exp(-t(0.04)*80) + bp(noise(n(0.04)), 2000, 6000)*np.exp(-t(0.04)*120)*0.3, 0.3)
    sfx("hover", np.sin(2*np.pi*1500*t(0.03))*np.exp(-t(0.03)*120), 0.12)
    x = sweep(300, 150, 0.15, "saw"); sfx("error", lp(x, 1500)*np.exp(-t(0.15)*8), 0.35)
    # enemigos
    x = bp(noise(n(0.2)), 300, 1500)*np.exp(-t(0.2)*15) + sweep(400, 150, 0.2)*np.exp(-t(0.2)*12)*0.5
    sfx("muerte", x, 0.4)
    x = sweep(160, 40, 1.2)*np.exp(-t(1.2)*2.5) + lp(noise(n(1.2)), 800)*np.exp(-t(1.2)*3)*0.6
    sfx("muerte_jefe", x, 0.8)
    x = np.concatenate([sweep(400, 200, 0.15, "saw"), sweep(300, 120, 0.3, "saw")]); x = lp(x, 1200)*0.7
    sfx("vida_perdida", x * np.concatenate([np.ones(n(0.15)), np.exp(-t(0.3)*6)]), 0.55)
    x = sweep(90, 70, 1.6, "saw")
    x = lp(x, 900)*env_adsr(len(x), 0.15, 0.3, 0.8, 0.6)
    sfx("cuerno", x + lp(sweep(135, 105, 1.6, "saw"), 900)*env_adsr(len(x), 0.15, 0.3, 0.8, 0.6)*0.6, 0.6)
    x = sweep(120, 60, 1.0, "saw"); x = lp(x, 600)*np.exp(-t(1.0)*2) + lp(noise(n(1.0)), 400)*np.exp(-t(1.0)*3)*0.5
    sfx("rugido", x, 0.7)
    # poderes
    x = np.zeros(n(1.6))
    for k in range(30):
        s = n(rng.uniform(0, 1.3)); seg = bp(noise(n(0.1)), 1500, 6000)*np.exp(-t(0.1)*40)
        x[s:s+len(seg)] += seg*rng.uniform(0.3, 1)
    sfx("lluvia_flechas", x, 0.6)
    x = sweep(3000, 800, 0.8)*np.exp(-t(0.8)*3)*0.4 + bp(noise(n(0.8)), 4000, 10000)*np.exp(-t(0.8)*4)*0.4
    for m in (88, 91, 95):
        addp(x, bell(m, 0.5)*0.25)
    sfx("congelar", x, 0.6)
    x = np.zeros(n(1.6)); x[:n(1.0)] += sweep(200, 1200, 1.0)*np.linspace(0, 1, n(1.0))*0.3
    ex = lp(noise(n(1.2)), 900)*np.exp(-t(1.2)*4) + kick(1.2)*1.5; x[n(0.45):n(0.45)+len(ex)] += ex[:len(x)-n(0.45)]
    sfx("meteorito", x, 0.85)
    x = np.zeros(n(1.0))
    for i, m in enumerate([67, 72, 76, 79]):
        s = n(i*0.07); seg = brass(m, 0.25)[:n(0.5)]; x[s:s+len(seg)] += seg[:len(x)-s]
    sfx("furia", x, 0.6)
    x = np.zeros(n(1.0))
    for k in range(12):
        s = n(k*0.05 + rng.uniform(0, 0.03)); seg = np.sin(2*np.pi*rng.uniform(1500, 2500)*t(0.12))*np.exp(-t(0.12)*25)
        x[s:s+len(seg)] += seg
    sfx("tesoro", x, 0.5)
    x = bp(noise(n(1.2)), 2000, 9000)*np.exp(-t(1.2)*3) + sweep(80, 40, 1.2)*np.exp(-t(1.2)*2)*0.8
    x[:n(0.05)] += noise(n(0.05))
    sfx("ira_divina", x, 0.8)
    x = np.zeros(n(0.6))
    for k in range(3):
        s = n(k*0.15); seg = (bp(noise(n(0.1)), 200, 1500)*np.exp(-t(0.1)*30))
        x[s:s+len(seg)] += seg
    addp(x, brass(55, 0.3)*0.3)
    sfx("refuerzos", x, 0.6)
    sfx("poder_listo", addp(bell(84, 0.2)[:n(0.5)].copy(), bell(91, 0.2)*0.6), 0.35)
    x = np.concatenate([sweep(400, 800, 0.1)*0.5, np.zeros(n(0.05)), sweep(600, 1200, 0.15)*np.exp(-t(0.15)*8)])
    addp(x, bell(88, 0.2)*0.4, n(0.15))
    sfx("cofre", x, 0.45)
    x = lp(noise(n(0.5)), 1200)*np.exp(-t(0.5)*8) + bp(noise(n(0.5)), 200, 800)*np.exp(-t(0.5)*5)
    sfx("romper", x, 0.6)
    x = sweep(200, 900, 0.6)*np.exp(-t(0.6)*2)*0.4
    for m in (72, 79, 84): addp(x, bell(m, 0.4)*0.2)
    sfx("altar", x, 0.5)
    x = np.zeros(n(0.5)); x[:n(0.3)] += lp(noise(n(0.3)), 300)*np.exp(-t(0.3)*10); x += sweep(80, 160, 0.5, "saw")*0.15
    sfx("ruta", lp(x, 800), 0.55)

if __name__ == "__main__":
    what = sys.argv[2] if len(sys.argv) > 2 else "all"
    if what in ("all", "sfx"): all_sfx()
    if what in ("all", "music"): all_music()
