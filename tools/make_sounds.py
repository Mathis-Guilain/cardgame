"""Fabrique tous les sons du jeu (audio/sfx) et les voix marmonnées (audio/voices).

Usage, depuis le dossier du projet :  python tools/make_sounds.py
Aucune bibliothèque à installer. Pour remplacer un son par un vrai enregistrement,
il suffit de mettre un fichier .wav du même nom à sa place (et de ne plus relancer
ce script, qui l'écraserait).
"""
import array, math, os, random, wave

RATE = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
TAU = 2 * math.pi


# --- Briques -------------------------------------------------------------------

def silence(seconds):
    return [0.0] * int(seconds * RATE)


def tone(freq, seconds, decay=6.0, end=None, wave_shape="sine", attack=0.004):
    """Note qui s'éteint ; `end` : fréquence d'arrivée (glissement)."""
    out, phase, n = [], 0.0, int(seconds * RATE)
    for i in range(n):
        t = i / RATE
        f = freq if end is None else freq * (end / freq) ** (i / n)
        phase += TAU * f / RATE
        if wave_shape == "sine":
            v = math.sin(phase)
        elif wave_shape == "soft":
            v = math.sin(phase) + 0.35 * math.sin(2 * phase) + 0.15 * math.sin(3 * phase)
        else:  # "saw"
            v = sum(math.sin(k * phase) / k for k in range(1, 9)) * 0.6
        out.append(v * math.exp(-decay * t) * min(t / attack, 1.0) * min((n - i) / (0.01 * RATE), 1.0))
    return out


def noise(seconds, low=200, high=6000, decay=10.0, attack=0.004, end_high=None):
    """Souffle filtré ; `end_high` fait glisser la coupure (bruit qui monte ou descend)."""
    out, a, b, n = [], 0.0, 0.0, int(seconds * RATE)
    for i in range(n):
        t = i / RATE
        cut = high if end_high is None else high * (end_high / high) ** (i / n)
        a += (1 - math.exp(-TAU * cut / RATE)) * (random.uniform(-1, 1) - a)
        b += (1 - math.exp(-TAU * low / RATE)) * (a - b)
        out.append((a - b) * math.exp(-decay * t) * min(t / attack, 1.0) * min((n - i) / (0.01 * RATE), 1.0))
    return out


def swell(samples):
    """Volume en cloche : monte puis redescend."""
    n = len(samples)
    return [v * math.sin(math.pi * i / n) for i, v in enumerate(samples)]


def mix(*parts):
    """Chaque partie : (samples, début en secondes, volume)."""
    out = silence(max(at + len(s) / RATE for s, at, _ in parts) + 0.001)
    for samples, at, volume in parts:
        start = int(at * RATE)
        for i, v in enumerate(samples):
            out[start + i] += v * volume
    return out


def chimes(freqs, step, seconds=0.5, decay=7.0):
    return mix(*[(tone(f, seconds, decay, wave_shape="soft"), i * step, 0.6) for i, f in enumerate(freqs)])


def metal(freq, seconds, decay):
    """Métal : des notes qui ne vont pas ensemble."""
    return mix(*[(tone(freq * r, seconds, decay * (0.8 + 0.4 * i)), 0, 0.5 / (i + 1)) for i, r in enumerate([1, 2.76, 5.4, 8.93]) if freq * r < RATE / 2.2])


def save(folder, name, samples, volume=0.7):
    peak = max(abs(v) for v in samples) or 1.0
    data = array.array("h", [int(v / peak * volume * 32000) for v in samples])
    os.makedirs(os.path.join(ROOT, folder), exist_ok=True)
    with wave.open(os.path.join(ROOT, folder, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())


# --- Bruitages -----------------------------------------------------------------

def make_sfx():
    thud = lambda f, s=0.2: tone(f, s, 16, end=f * 0.45)
    creak = lambda s: mix(*[(tone(random.uniform(190, 260) + 90 * i / 12, 0.03, 50, wave_shape="saw"), s * (i / 12) ** 0.8, 0.5) for i in range(12)])
    crumple = lambda s: mix(*[(noise(0.05, 900, 7000, 60), random.uniform(0, s), random.uniform(0.3, 1)) for _ in range(16)])
    sfx = {
        # Combat
        "draw": (swell(noise(0.17, 700, 1800, 0, end_high=7000)), 0.4),
        "place": (mix((thud(150, 0.12), 0, 1), (noise(0.06, 800, 5000, 60), 0, 0.5)), 0.6),
        "attack": (swell(noise(0.2, 300, 5000, 0, end_high=900)), 0.5),
        "hit": (mix((thud(190), 0, 1), (noise(0.09, 300, 4000, 45), 0, 0.8)), 0.8),
        "die": (mix((tone(420, 0.45, 5, end=90, wave_shape="soft"), 0, 0.7), (crumple(0.3), 0.05, 0.5)), 0.6),
        "heal": (chimes([659, 880, 1109], 0.08), 0.45),
        "attack_up": (mix((tone(130, 0.32, 3, end=390, wave_shape="saw"), 0, 0.7), (tone(784, 0.2, 12, wave_shape="soft"), 0.24, 0.5)), 0.5),
        "freeze": (mix(*[(tone(f, 0.35, 11), 0.05 * i, 0.5) for i, f in enumerate([2100, 2660, 3170, 2380])]), 0.35),
        "move": (swell(noise(0.22, 250, 1600, 0)), 0.45),
        "sacrifice": (mix((noise(0.28, 1000, 3000, 5, end_high=8000), 0, 0.8), (tone(300, 0.35, 7, end=120), 0.05, 0.6)), 0.55),
        "mutate": (swell(mix((tone(70, 1.3, 0, end=52, wave_shape="saw"), 0, 0.6), (tone(74.5, 1.3, 0, end=50, wave_shape="saw"), 0, 0.6), (tone(590, 1.3, 0, end=380), 0, 0.12))), 0.65),
        "bell": (mix((metal(1180, 1.3, 3.2), 0, 1), (noise(0.02, 2000, 9000, 150), 0, 0.4)), 0.5),
        "scale": (mix((creak(0.35), 0, 0.4), (metal(520, 0.4, 11), 0.3, 0.7)), 0.4),
        "candy": (mix((tone(1500, 0.06, 70), 0, 0.8), (noise(0.03, 1500, 8000, 120), 0, 0.5)), 0.35),
        "shadow": (swell(mix((tone(62, 0.9, 0, end=82, wave_shape="soft"), 0, 1), (noise(0.9, 60, 300, 0), 0, 0.8))), 0.55),
        "fall": (tone(1500, 0.75, 0.4, end=330, attack=0.15), 0.35),
        "crash": (mix((thud(95, 0.45), 0, 1.2), (noise(0.25, 150, 5000, 16), 0, 0.9), *[(metal(random.uniform(700, 1700), 0.2, 22), 0.08 + 0.09 * i + random.uniform(0, 0.03), 0.45) for i in range(5)]), 0.9),
        "become_card": (mix((tone(260, 0.12, 14, end=880, wave_shape="soft"), 0, 0.8), (noise(0.05, 900, 7000, 70), 0.1, 0.6)), 0.55),
        "win": (chimes([523, 659, 784, 1047], 0.13, 0.7, 5), 0.55),
        "lose": (mix(*[(tone(f, 0.55, 4, wave_shape="soft", end=f * 0.97), 0.26 * i, 0.6) for i, f in enumerate([392, 349, 311, 233])]), 0.5),
        # Hors combat
        "stone": (mix((tone(480, 0.05, 80, end=300), 0, 0.9), (noise(0.04, 700, 4000, 90), 0, 0.7)), 0.4),
        "grow": (swell(mix((tone(180, 0.6, 0, end=520, wave_shape="soft"), 0, 0.5), (noise(0.6, 300, 900, 0, end_high=4000), 0, 0.7))), 0.45),
        "chest_open": (mix((creak(0.5), 0, 0.6), (chimes([784, 988, 1319], 0.07, 0.5), 0.5, 0.6)), 0.5),
        "chest_close": (mix((thud(130, 0.18), 0, 1), (metal(900, 0.12, 30), 0.02, 0.3)), 0.6),
        "hammer": (mix((metal(1450, 0.22, 20), 0, 0.7), (thud(170, 0.12), 0, 0.9)), 0.65),
        "altar": (mix((swell(noise(0.9, 120, 700, 0, end_high=2600)), 0, 1), (tone(98, 1.0, 2.5, wave_shape="saw"), 0.1, 0.35), (chimes([330, 311], 0.02, 0.8, 4), 0.35, 0.3)), 0.65),
        "buy": (mix((metal(1700, 0.35, 9), 0.09, 0.7), (tone(1900, 0.06, 50), 0, 0.5)), 0.45),
        "refuse": (mix((tone(155, 0.12, 5, wave_shape="saw"), 0, 0.7), (tone(116, 0.18, 6, wave_shape="saw"), 0.13, 0.7)), 0.4),
        "trash": (mix((crumple(0.22), 0, 0.7), (metal(330, 0.35, 12), 0.25, 0.8)), 0.55),
        "create": (chimes([523, 784, 1047, 1319, 1568], 0.09, 0.8, 5), 0.5),
        "light_off": (mix((tone(900, 0.04, 90, end=300), 0, 0.8), (noise(0.03, 1000, 6000, 120), 0, 0.5)), 0.4),
        "button": (mix((tone(620, 0.04, 80, end=360), 0, 0.9), (noise(0.02, 1000, 5000, 150), 0, 0.4)), 0.4),
    }
    for name, (samples, volume) in sfx.items():
        save("sfx", name, samples, volume)
    return len(sfx)


# --- Voix marmonnées -----------------------------------------------------------
# Une voix = quelques syllabes sans mots. Le jeu les enchaîne au hasard pendant que
# le texte s'écrit : des syllabes longues donnent une voix lente.

VOWELS = {"o": (430, 850), "ou": (320, 760), "eu": (400, 1450), "a": (680, 1150), "e": (480, 1700), "i": (300, 2100)}


def syllable(pitch, seconds, vowel, throat=1.0, breath=0.06, growl=0.0, bend=0.0, mumble=1500):
    """`throat` : taille de la bouche (petit = aigu). `growl` : voix râpeuse. `bend` : mélodie."""
    f1, f2 = (f * throat for f in VOWELS[vowel])
    n, phase, muffled = int(seconds * RATE), 0.0, 0.0
    state = [[0.0, 0.0], [0.0, 0.0]]
    out = []
    for i in range(n):
        x = i / n
        f = pitch * 2 ** (bend * (x - 0.5)) * (1 + 0.012 * math.sin(TAU * 6 * i / RATE))
        phase = (phase + f / RATE) % 1.0
        source = (1 - 2 * phase) + random.uniform(-breath, breath) * 3
        if growl:
            source *= 1 - growl * (0.5 + 0.5 * math.sin(TAU * 31 * i / RATE))
        opening = min(1.0, x / 0.3)  # commence bouche fermée (« m », « b »)
        v = 0.0
        for k, (centre, width, gain) in enumerate([(f1 * (0.6 + 0.4 * opening), 110, 1.0), (f2, 170, 0.5 * opening)]):
            r = math.exp(-math.pi * width / RATE)
            y = (1 - r) * source + 2 * r * math.cos(TAU * centre / RATE) * state[k][0] - r * r * state[k][1]
            state[k][1], state[k][0] = state[k][0], y
            v += gain * y
        muffled += (1 - math.exp(-TAU * mumble / RATE)) * (v - muffled)
        out.append(muffled * min(x / 0.15, 1.0) * min((1 - x) / 0.35, 1.0))
    return out


def meow(pitch, seconds):
    n, phase, out = int(seconds * RATE), 0.0, []
    for i in range(n):
        x = i / n
        phase += TAU * pitch * (0.85 + 0.5 * math.sin(math.pi * min(x * 1.3, 1.0))) / RATE
        bright = math.sin(math.pi * x)
        out.append((math.sin(phase) + 0.6 * bright * math.sin(2 * phase) + 0.4 * bright * math.sin(3 * phase)) * math.sin(math.pi * x) ** 0.7)
    return out


def engine(pitch, seconds):
    n, phase, low, out = int(seconds * RATE), 0.0, 0.0, []
    for i in range(n):
        x = i / n
        phase += pitch * (1 + 0.6 * math.sin(math.pi * x)) / RATE
        pulse = math.exp(-9 * (phase % 1.0)) * (1.0 if int(phase) % 2 else 0.7) + random.uniform(-0.12, 0.12)
        low += 0.12 * (pulse - low)
        out.append((low - 0.12) * min(x / 0.1, 1.0) * min((1 - x) / 0.25, 1.0))
    return out


def voices():
    def person(pitch, seconds, vowels, **options):
        spread = [1.0, 1.12, 0.92, 1.04]
        bends = [0.2, -0.25, 0.1, -0.1]
        return [syllable(pitch * spread[i], seconds * (0.9 + 0.1 * i), v, bend=options.get("bend", 1.0) * bends[i],
            **{k: o for k, o in options.items() if k != "bend"}) for i, v in enumerate(vowels)]
    neighbor = person(135, 0.15, ["o", "a", "eu", "e"])
    return {
        "ermine": person(390, 0.085, ["i", "e", "eu", "a"], throat=1.45, mumble=3200, bend=1.6),
        "sergeant_bolt": person(112, 0.13, ["o", "a", "eu", "o"], throat=0.95, growl=0.6, breath=0.15, bend=-1.2, mumble=1300),
        "old_man": person(72, 0.3, ["ou", "o", "eu", "ou"], throat=0.85, growl=0.3, breath=0.2, bend=-0.8, mumble=800),
        "child": person(320, 0.11, ["a", "e", "i", "o"], throat=1.3, mumble=2800, bend=1.5),
        "mother": person(215, 0.14, ["e", "a", "eu", "o"], throat=1.15, mumble=2200),
        "collector": person(150, 0.17, ["eu", "o", "e", "ou"], throat=1.05, breath=0.12, mumble=1400, bend=0.6),
        "neighbor": neighbor,
        "mechanic": person(105, 0.15, ["o", "eu", "a", "ou"], growl=0.25, mumble=1300),
        "furious_mechanic": person(125, 0.12, ["a", "o", "a", "e"], growl=0.75, breath=0.25, mumble=2000, bend=2.0),
        "cat": [meow(620, 0.42), meow(700, 0.32), meow(540, 0.5)],
        "neighbor_and_cat": neighbor[:3] + [meow(700, 0.32)],
        "car": [engine(34, 0.55), engine(42, 0.4), engine(29, 0.7)],
    }


if __name__ == "__main__":
    random.seed(7)  # toujours les mêmes sons
    count = make_sfx()
    everyone = voices()
    for who, syllables in everyone.items():
        for i, samples in enumerate(syllables):
            save("voices", "%s_%d" % (who, i + 1), samples, 0.5)
    print("%d bruitages et %d voix fabriqués dans audio/." % (count, len(everyone)))
