"""Fabrique tous les sons du jeu (audio/sfx) et les voix marmonnées (audio/voices).

Usage, depuis le dossier du projet :  python tools/make_sounds.py
Avec --missing : seulement ceux qui n'existent pas encore.
Aucune bibliothèque à installer. Pour remplacer un son par un vrai enregistrement,
il suffit de mettre un fichier .wav du même nom à sa place (et de ne plus relancer
ce script, qui l'écraserait).
"""
import array, math, os, random, sys, wave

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
    if "--missing" in sys.argv and os.path.exists(os.path.join(ROOT, folder, name + ".wav")):
        return  # ne touche pas aux sons qui existent déjà
    peak = max(abs(v) for v in samples) or 1.0
    data = array.array("h", [int(v / peak * volume * 32000) for v in samples])
    os.makedirs(os.path.join(ROOT, folder), exist_ok=True)
    with wave.open(os.path.join(ROOT, folder, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())


# --- Bruitages -----------------------------------------------------------------

def soften(samples, cut=1500):
    """Coupe les aigus (deux filtres à la suite) : le jeu doit sonner grave et doux."""
    k, a, b, out = 1 - math.exp(-TAU * cut / RATE), 0.0, 0.0, []
    for v in samples:
        a += k * (v - a)
        b += k * (a - b)
        out.append(b)
    return out


def wood(freq, seconds=0.18, decay=26):
    """Coup sur du bois : une note courte et sourde."""
    return mix((tone(freq, seconds, decay, end=freq * 0.8), 0, 1), (tone(freq * 2.6, seconds * 0.5, decay * 2), 0, 0.25), (noise(0.03, 150, 1400, 110), 0, 0.5))


def creak(seconds):
    """Une vieille porte : une suite de petits coups de bois de plus en plus rapprochés."""
    parts, at = [], 0.0
    while at < seconds:
        t = at / seconds
        parts.append((wood(150 + 130 * math.sin(t * 5.0) + random.uniform(-12, 12), 0.05, 45), at, 0.35 + 0.4 * math.sin(math.pi * t)))
        at += 0.045 - 0.022 * math.sin(math.pi * t)
    return mix(*parts)


def make_sfx():
    thud = lambda f, s=0.2: tone(f, s, 16, end=f * 0.45)
    creak = lambda s: mix(*[(tone(random.uniform(95, 130) + 45 * i / 12, 0.035, 50, wave_shape="saw"), s * (i / 12) ** 0.8, 0.5) for i in range(12)])
    crumple = lambda s: mix(*[(noise(0.05, 300, 2200, 60), random.uniform(0, s), random.uniform(0.3, 1)) for _ in range(16)])
    sfx = {
        # Combat
        "draw": (swell(noise(0.17, 250, 900, 0, end_high=2200)), 0.4),
        "place": (mix((thud(110, 0.14), 0, 1), (noise(0.05, 200, 1600, 60), 0, 0.5)), 0.6),
        "attack": (swell(noise(0.2, 120, 1900, 0, end_high=400)), 0.5),
        "hit": (mix((thud(130), 0, 1), (noise(0.09, 120, 1500, 45), 0, 0.8)), 0.8),
        "big_hit": (mix((tone(82, 0.9, 5, end=30), 0, 1.3), (noise(0.5, 40, 900, 8), 0, 0.9), (thud(150, 0.25), 0, 0.8), (tone(41, 1.1, 3), 0.05, 0.7)), 1.0),
        "die": (mix((tone(210, 0.45, 5, end=55, wave_shape="soft"), 0, 0.7), (crumple(0.3), 0.05, 0.5)), 0.6),
        "heal": (chimes([220, 277, 330], 0.09), 0.45),
        "attack_up": (mix((tone(75, 0.32, 3, end=190, wave_shape="saw"), 0, 0.7), (wood(262), 0.24, 0.6)), 0.5),
        "summon": (mix((tone(98, 0.3, 4, end=233, wave_shape="soft"), 0, 0.8), (wood(196), 0.24, 0.9), (crumple(0.15), 0.2, 0.3)), 0.55),
        "freeze": (mix(*[(tone(f, 0.35, 11), 0.05 * i, 0.5) for i, f in enumerate([523, 659, 784, 587])]), 0.35),
        "disc_warning": (mix((tone(520, 0.12, 30, wave_shape="soft"), 0, 0.7), (tone(700, 0.16, 24, wave_shape="soft"), 0.13, 0.7), (noise(0.25, 1500, 4000, 14), 0, 0.2)), 0.35),
        "disc": (mix((swell(noise(0.42, 300, 1200, 0, end_high=3600)), 0, 0.8), (tone(180, 0.35, 5, end=420, wave_shape="saw"), 0.02, 0.25), (tone(420, 0.3, 6, end=150, wave_shape="saw"), 0.34, 0.22), (thud(95, 0.3), 0.62, 0.8)), 0.5),
        "burn": (mix((noise(1.6, 200, 3200, 2.2, attack=0.05), 0, 0.9), (tone(60, 1.4, 2.5, end=28), 0, 1.0), (crumple(1.4), 0.1, 0.9), (tone(880, 1.1, 3, end=110, wave_shape="soft"), 0.02, 0.3)), 0.9),
        "echo": (mix(*[(tone(440, 0.7, 6, wave_shape="soft"), 0.16 * i, 0.8 * 0.5 ** i) for i in range(4)], *[(tone(663, 0.5, 9), 0.16 * i, 0.3 * 0.5 ** i) for i in range(4)]), 0.3),
        "frost": (mix(*[(tone(f, 0.3, 12), 0.07 * i, 0.4) for i, f in enumerate([392, 494, 440, 587])], (noise(0.45, 900, 2800, 5, attack=0.2), 0, 0.35)), 0.3),
        "hatch": (mix((wood(330, 0.08, 50), 0, 0.7), (wood(294, 0.08, 50), 0.16, 0.8), (crumple(0.3), 0.3, 0.9), (syllable(350, 0.16, "i", bend=0.8), 0.46, 0.7)), 0.5),
        "ghost": (mix((swell(noise(0.7, 500, 1500, 0, end_high=3000)), 0, 0.7), (swell(tone(330, 0.7, 0, end=520)), 0, 0.35), (swell(tone(337, 0.7, 0, end=498)), 0, 0.35)), 0.4),
        "claw": (mix((creak(0.5), 0, 0.6), (swell(tone(140, 0.5, 0, end=230, wave_shape="saw")), 0, 0.3), (metal(420, 0.2, 22), 0.52, 0.7), (swell(tone(190, 0.6, 0, end=260, wave_shape="saw")), 0.7, 0.25)), 0.45),
        "move": (swell(noise(0.22, 100, 700, 0)), 0.5),
        "spite": (mix((noise(0.3, 400, 1200, 4, end_high=3200, attack=0.12), 0, 0.7), (tone(98, 0.4, 5, end=185, wave_shape="saw"), 0, 0.5), (metal(262, 0.2, 18), 0.26, 0.5)), 0.55),
        "sacrifice": (mix((noise(0.28, 300, 900, 5, end_high=2400), 0, 0.8), (tone(165, 0.35, 7, end=65), 0.05, 0.7)), 0.55),
        "mutate": (swell(mix((tone(70, 1.3, 0, end=52, wave_shape="saw"), 0, 0.6), (tone(74.5, 1.3, 0, end=50, wave_shape="saw"), 0, 0.6), (tone(220, 1.3, 0, end=140), 0, 0.12))), 0.65),
        # La « cloche » est un petit gong de bois : deux coups sourds et une résonance grave.
        "bell": (mix((wood(147, 0.3, 12), 0, 1), (tone(110, 0.8, 5), 0, 0.5), (tone(165, 0.5, 8), 0, 0.2)), 0.6),
        "turn": (mix((creak(0.3), 0, 0.35), (wood(131, 0.25, 16), 0.3, 1)), 0.6),
        "scale": (mix((creak(0.35), 0, 0.4), (wood(156, 0.4, 11), 0.3, 0.8)), 0.45),
        "candy": (wood(294, 0.09, 45), 0.35),
        "coins": (mix(*[(wood(random.choice([220, 247, 277]), 0.1, 40), 0.055 * i, 0.6) for i in range(5)]), 0.45),
        "shadow": (swell(mix((tone(62, 0.9, 0, end=82, wave_shape="soft"), 0, 1), (noise(0.9, 60, 300, 0), 0, 0.8))), 0.55),
        "fall": (tone(420, 0.75, 0.4, end=110, attack=0.15), 0.35),
        "door": (mix((creak(1.5), 0, 0.8), (noise(1.5, 50, 380, 0), 0.25, 0.5), (thud(70, 0.4), 1.7, 1.0)), 0.6),
        "reveal": (mix((tone(280, 0.12, 9, end=760), 0, 0.8), (noise(0.12, 900, 5000, 26), 0.02, 0.4), (wood(420, 0.12, 30), 0.1, 0.5)), 0.5),
        "cry": (mix((syllable(330, 0.34, "eu", bend=0.5), 0, 1), (syllable(300, 0.42, "a", bend=-0.6), 0.3, 1)), 0.5),
        "crash": (mix((thud(75, 0.45), 0, 1.2), (noise(0.25, 60, 1800, 16), 0, 0.9), *[(wood(random.uniform(180, 380), 0.2, 22), 0.08 + 0.09 * i + random.uniform(0, 0.03), 0.45) for i in range(5)]), 0.9),
        "become_card": (mix((tone(110, 0.14, 12, end=294, wave_shape="soft"), 0, 0.8), (noise(0.05, 300, 1800, 70), 0.1, 0.6)), 0.55),
        "win": (chimes([196, 247, 294, 392], 0.14, 0.9, 4), 0.6),
        "lose": (mix(*[(tone(f, 0.7, 3.5, wave_shape="soft", end=f * 0.96), 0.3 * i, 0.6) for i, f in enumerate([196, 175, 156, 110])]), 0.55),
        # Objets
        "scissors": (mix((noise(0.07, 500, 2400, 30), 0, 0.8), (noise(0.09, 400, 2000, 25), 0.13, 1), (wood(210, 0.12, 35), 0.14, 0.6)), 0.55),
        "bag": (mix((crumple(0.3), 0, 0.9), (thud(95), 0.28, 0.9)), 0.55),
        # Hors combat
        "stone": (mix((tone(210, 0.06, 60, end=130), 0, 0.9), (noise(0.04, 200, 1300, 90), 0, 0.6)), 0.4),
        "grow": (swell(mix((tone(90, 0.6, 0, end=230, wave_shape="soft"), 0, 0.5), (noise(0.6, 100, 350, 0, end_high=1300), 0, 0.7))), 0.45),
        "chest_open": (mix((creak(0.5), 0, 0.6), (chimes([196, 247, 330], 0.08, 0.6), 0.5, 0.6)), 0.5),
        "chest_close": (mix((thud(95, 0.2), 0, 1), (wood(180, 0.12, 30), 0.02, 0.4)), 0.6),
        "hammer": (mix((metal(330, 0.2, 24), 0, 0.5), (thud(120, 0.15), 0, 1)), 0.65),
        "altar": (mix((swell(noise(0.9, 60, 350, 0, end_high=1200)), 0, 1), (tone(73, 1.0, 2.5, wave_shape="saw"), 0.1, 0.35), (chimes([165, 156], 0.02, 0.9, 4), 0.35, 0.3)), 0.65),
        "buy": (mix((wood(247, 0.12, 30), 0, 0.8), (wood(330, 0.16, 22), 0.1, 0.8)), 0.5),
        "refuse": (mix((tone(110, 0.12, 5, wave_shape="saw"), 0, 0.7), (tone(82, 0.18, 6, wave_shape="saw"), 0.13, 0.7)), 0.4),
        "trash": (mix((crumple(0.22), 0, 0.7), (thud(100, 0.3), 0.22, 0.9)), 0.55),
        "create": (chimes([147, 196, 247, 294, 392], 0.1, 0.9, 4), 0.5),
        "pencil": (swell(noise(0.09, 500, 1500, 0)), 0.18),
        "light_off": (mix((tone(260, 0.06, 60, end=110), 0, 0.9), (noise(0.03, 200, 1200, 120), 0, 0.5)), 0.45),
        "light_on": (mix((tone(520, 0.05, 60, end=880), 0, 0.8), (chimes([659, 988], 0.07, 0.7, 5), 0.03, 0.8)), 0.4),
        "button": (wood(220, 0.08, 50), 0.4),
    }
    for name, (samples, volume) in sfx.items():
        save("sfx", name, soften(samples), volume)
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


def chirp(pitch, seconds):
    """Pépiement rauque (l'oiseau) : trois petites montées."""
    return mix(*[(tone(pitch * (1 + 0.15 * i), seconds / 3, 14, end=pitch * (1.5 + 0.1 * i), wave_shape="soft"), i * seconds / 3.4, 0.7) for i in range(3)])


def creeper(pitch, seconds):
    """La plante géante : un bois qui se tord, très grave."""
    return swell(mix((tone(pitch, seconds, 0, end=pitch * 0.7, wave_shape="saw"), 0, 0.8), (tone(pitch * 1.03, seconds, 0, end=pitch * 0.68, wave_shape="saw"), 0, 0.8), (noise(seconds, 60, 500, 0), 0, 0.6)))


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
        "ermine": person(235, 0.095, ["i", "e", "eu", "a"], throat=1.2, mumble=1700, bend=1.2),
        "sergeant_bolt": person(112, 0.13, ["o", "a", "eu", "o"], throat=0.95, growl=0.6, breath=0.15, bend=-1.2, mumble=1300),
        "old_man": person(72, 0.3, ["ou", "o", "eu", "ou"], throat=0.85, growl=0.3, breath=0.2, bend=-0.8, mumble=800),
        "child": person(225, 0.12, ["a", "e", "i", "o"], throat=1.15, mumble=1700, bend=1.3),
        "mother": person(170, 0.14, ["e", "a", "eu", "o"], throat=1.05, mumble=1500),
        "collector": person(150, 0.17, ["eu", "o", "e", "ou"], throat=1.05, breath=0.12, mumble=1400, bend=0.6),
        "neighbor": neighbor,
        "mechanic": person(105, 0.15, ["o", "eu", "a", "ou"], growl=0.25, mumble=1300),
        "furious_mechanic": person(125, 0.12, ["a", "o", "a", "e"], growl=0.75, breath=0.25, mumble=1500, bend=2.0),
        "cat": [meow(330, 0.42), meow(370, 0.34), meow(290, 0.5)],
        "neighbor_and_cat": neighbor[:3] + [meow(370, 0.34)],
        "hedgehog": person(190, 0.1, ["i", "e", "a", "i"], growl=0.5, breath=0.3, mumble=1600, bend=1.5),
        "bird": [chirp(300, 0.3), chirp(350, 0.24), chirp(260, 0.36)],
        "mole": person(95, 0.17, ["ou", "eu", "o", "ou"], throat=0.9, breath=0.2, mumble=900),
        "hedgehog_and_bird": person(190, 0.1, ["i", "e", "a"], growl=0.5, breath=0.3, mumble=1600) + [chirp(330, 0.26)],
        "giant_plant": [creeper(52, 0.6), creeper(44, 0.75), creeper(61, 0.5)],
        "garden_gnome": person(200, 0.12, ["e", "a", "ou", "e"], throat=1.1, mumble=1600, bend=0.7),
        "frozen_chicken": person(118, 0.2, ["o", "eu", "a", "o"], throat=0.95, growl=0.15, breath=0.2, mumble=1100, bend=-0.6),
        "lobster": person(138, 0.18, ["a", "o", "e", "ou"], throat=0.9, growl=0.2, mumble=1300, bend=0.5),
        "egg": person(215, 0.14, ["ou", "o", "eu", "ou"], throat=1.2, mumble=1000, bend=1.0),
        "chicken_and_egg": person(118, 0.17, ["o", "eu", "a"], throat=0.95, growl=0.15, breath=0.2, mumble=1100) + [syllable(215, 0.14, "ou", throat=1.2, mumble=1000)],
        "snowman": person(56, 0.42, ["ou", "o", "ou", "eu"], throat=0.8, growl=0.35, breath=0.45, mumble=650, bend=-0.6),
        "popsicle": person(210, 0.1, ["i", "e", "i", "a"], throat=1.15, breath=0.12, mumble=1700, bend=1.6),
        "tin_soldier": person(98, 0.13, ["a", "o", "a", "e"], throat=0.9, growl=0.3, mumble=1400, bend=-1.4),
        "spinning_top": person(205, 0.075, ["i", "e", "ou", "i"], throat=1.15, mumble=1700, bend=2.2),
        "toy_box": person(98, 0.13, ["a", "o"], throat=0.9, growl=0.3, mumble=1400, bend=-1.4) + person(205, 0.075, ["i", "ou"], throat=1.15, mumble=1700, bend=2.2),
        "framed_portrait": person(88, 0.24, ["eu", "ou", "o", "eu"], throat=0.9, breath=0.3, mumble=900, bend=-0.4),
        "mirror": [mix((syllable(p, 0.4, v, throat=0.8, breath=0.3, mumble=800, bend=b), 0, 0.8), (syllable(p * 1.5, 0.4, v, throat=1.0, breath=0.3, mumble=800, bend=-b), 0.13, 0.45)) for p, v, b in ((78, "ou", 0.4), (70, "o", -0.4), (84, "eu", 0.3))],
        "rocking_horse": person(128, 0.15, ["i", "e", "a", "e"], throat=0.8, breath=0.2, growl=0.35, mumble=1500, bend=-0.8),
        "picture_book": person(150, 0.18, ["a", "ou", "e", "o"], throat=1.0, breath=0.45, mumble=1100, bend=0.3),
        "magic_lantern": person(104, 0.14, ["o", "eu", "o", "a"], throat=0.75, breath=0.1, growl=0.2, mumble=900, bend=0.4),
        "horse_and_book": person(138, 0.15, ["i", "ou", "a", "e"], throat=0.9, breath=0.3, growl=0.25, mumble=1300, bend=-0.4),
        "turntable": [mix((syllable(p, 0.42, v, throat=0.7, breath=0.2, mumble=700, bend=b), 0, 0.9), (noise(0.4, 1500, 4200, 3), 0, 0.12)) for p, v, b in ((58, "ou", 0.8), (50, "o", -0.7), (64, "a", -0.5))],
        "projection": [mix((syllable(p, 0.34, v, throat=0.72, breath=0.35, mumble=800, bend=b), 0, 0.85), (noise(0.34, 2000, 4500, 2), 0, 0.1)) for p, v, b in ((82, "o", -0.3), (76, "eu", -0.4), (88, "a", -0.2))],
        "music_box": person(290, 0.17, ["a", "i", "a", "ou"], throat=1.25, breath=0.2, mumble=1700, bend=-0.6),
        "gnome": person(170, 0.17, ["e", "a", "ou", "e"], throat=1.05, breath=0.18, growl=0.12, mumble=1300, bend=-0.5),
        "rag_doll": person(215, 0.17, ["ou", "a", "ou", "e"], throat=1.15, breath=0.25, mumble=1300, bend=0.6),
        "car": [engine(34, 0.55), engine(42, 0.4), engine(29, 0.7)],
        "lost_child": person(248, 0.13, ["a", "i", "ou", "e"], throat=1.2, breath=0.25, mumble=1500, bend=0.9),
        # Plusieurs voix qui parlent en même temps, presque ensemble.
        "forgotten": [mix(*[(syllable(p * k, 0.3, v, throat=0.9, breath=0.4, mumble=1000, bend=b), 0.05 * i, 0.5) for i, k in enumerate((1.0, 1.34, 1.72))]) for p, v, b in ((92, "ou", -0.3), (86, "eu", 0.3), (98, "o", -0.4))],
        "thrown_away": [mix((syllable(p, 0.2, v, throat=0.8, breath=0.2, growl=0.35, mumble=800, bend=b), 0, 0.8), (noise(0.16, 900, 3200, 9), 0, 0.22)) for p, v, b in ((118, "o", 0.5), (134, "eu", -0.6), (108, "a", 0.4), (126, "ou", -0.3))],
    }


if __name__ == "__main__":
    random.seed(7)  # toujours les mêmes sons
    count = make_sfx()
    everyone = voices()
    for who, syllables in everyone.items():
        for i, samples in enumerate(syllables):
            save("voices", "%s_%d" % (who, i + 1), samples, 0.5)
    print("%d bruitages et %d voix fabriqués dans audio/." % (count, len(everyone)))
