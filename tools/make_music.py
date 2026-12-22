"""Compose et fabrique la musique du jeu (audio/music).

Usage, depuis le dossier du projet :
    python tools/make_music.py <dossier temporaire>
    godot --headless --path . --script res://tools/pack_music.gd -- <dossier temporaire>

Des valses bancales en la mineur, à 100 à la noire. Toutes les pistes ont la même grille
d'accords (16 mesures) et jouent en même temps, au même endroit :
  - pour chaque décor (stand, garage, greenhouse, cold_room, attic, memories, void) et pour les boss (boss), 2 pistes longues
    (64 mesures) : l'accompagnement (<nom>) et la mélodie (<nom>_tune) ;
  - dark : le malaise, qui s'ajoute quand l'histoire s'assombrit ;
  - une piste de 16 mesures par instrument de carte (CardData.instrument).
Le jeu monte ou baisse le volume de chaque piste (scripts/ui/music.gd).
Aucune bibliothèque à installer. Chaque piste peut être remplacée : audio/music/<nom>.ogg
passe avant le fichier fabriqué ici (garder le tempo et la durée).
"""
import array, math, os, random, sys, wave
from multiprocessing import Pool

RATE = 22050
BEAT = 13230  # 0,6 s
BAR = 3 * BEAT
GRID = 16
SECTIONS = 4
TAU = 2 * math.pi

NAMES = {"C": 0, "C#": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "Bb": 10, "B": 11}
# Basse, puis les trois notes de l'accord.
CHORDS = {
    "Am": ("A2", "A3 C4 E4"), "Dm": ("D2", "A3 D4 F4"), "E7": ("E2", "G#3 D4 E4"), "F": ("F2", "A3 C4 F4"),
    "C": ("C2", "G3 C4 E4"), "Bb": ("Bb2", "Bb3 D4 F4"),
}
PROGRESSION = "Am Am Dm Am E7 E7 Am Am F C Dm Am Bb E7 Am E7".split()

THEME = [
    "E5:1 C5:.5 B4:.5 A4:1", "E4:1 A4:1 -:1", "F5:1 D5:.5 E5:.5 F5:1", "E5:2 -:1",
    "D5:1 B4:.5 G#4:.5 B4:1", "E4:1 G#4:1 B4:1", "C5:.5 B4:.5 A4:1 E4:1", "A4:2 -:1",
    "A4:.5 C5:.5 F5:1 C5:1", "E5:1 G5:.5 E5:.5 C5:1", "F5:.5 E5:.5 D5:1 A4:1", "C5:1 A4:1 -:1",
    "D5:.5 F5:.5 Bb5:1 F5:1", "E5:1 D5:.5 B4:.5 G#4:1", "A4:1 E4:.5 G#4:.5 A4:1", "-:3",
]
ANSWER = [
    "-:1 A3:.5 C4:.5 E4:1", "C4:1.5 B3:.5 A3:1", "-:1 D4:.5 F4:.5 A4:1", "G#4:1 A4:2",
    "-:1 E4:.5 G#4:.5 B4:1", "D5:1.5 B4:.5 G#4:1", "A4:1 C5:1 B4:.5 A4:.5", "E4:2 -:1",
    "-:1 F4:.5 A4:.5 C5:1", "G4:1.5 E4:.5 C4:1", "D4:.5 E4:.5 F4:1 A4:1", "E4:2 -:1",
    "F4:1 D4:1 Bb3:1", "B3:.5 D4:.5 E4:1 G#4:1", "A4:.5 -:.5 A4:.5 -:.5 A3:1", "-:2 E4:.5 G#4:.5",
]


# Garage : une contrebasse et un type louche qui joue de la trompette bouchée.
SHADY = [
    "-:1 E4:.5 Eb4:.5 D4:.5 C4:.5", "A3:2 -:1", "-:1 F4:.5 E4:.5 D4:1", "C4:.5 B3:.5 A3:2",
    "-:.5 B3:.5 D4:1 E4:1", "G#3:2 B3:1", "C4:.5 A3:.5 E3:2", "-:3",
    "C4:1.5 A3:.5 F3:1", "G3:1 C4:1 E4:1", "D4:.5 F4:.5 A4:1.5 -:.5", "G4:.5 E4:.5 C4:1 A3:1",
    "Bb3:1 D4:.5 F4:.5 D4:1", "E4:1.5 D4:.5 B3:1", "A3:1 -:2", "-:1.5 E3:.5 G#3:.5 B3:.5",
]
# Serre : de longues notes qui poussent de travers.
DAMP = [
    "E4:2 F4:1", "E4:3", "A4:1.5 G#4:.5 A4:1", "F4:1 E4:2", "D4:2 F4:1", "E4:2 -:1", "C4:1 E4:1 A4:1", "G#4:.5 A4:1.5 -:1",
    "A4:2 G4:1", "E4:2 D4:1", "F4:1.5 E4:.5 D4:1", "C4:2 -:1", "D4:1 F4:1 Bb4:1", "B4:1 G#4:2", "A4:3", "-:1 E4:1 D4:1",
]
# Chambre froide : une berceuse qui grelotte et qui s'arrête au milieu des phrases.
FROST = [
    "A4:2 E4:1", "C5:2 B4:1", "A4:1 F4:2", "E4:3", "G#4:2 B4:1", "D5:1 B4:2", "C5:1.5 B4:.5 A4:1", "-:3",
    "C5:2 A4:1", "G4:1 E4:2", "F4:1 A4:1 D5:1", "C5:2 -:1", "Bb4:2 F4:1", "G#4:1.5 E4:1.5", "A4:3", "-:2 G#4:1",
]
# Grenier : une comptine dont on a oublié la fin ; chaque phrase est répétée, comme un écho.
DUST = [
    "E5:1 C5:1 A4:1", "E5:1 C5:1 A4:1", "D5:1.5 C5:.5 A4:1", "A4:3", "B4:1 G#4:1 E4:1", "B4:1 G#4:1 E4:1", "C5:1 B4:1 A4:1", "-:3",
    "F4:1 A4:1 C5:1", "E5:2 C5:1", "D5:1 A4:1 F4:1", "A4:2 -:1", "Bb4:1 D5:1 F5:1", "E5:1.5 D5:.5 B4:1", "A4:3", "-:3",
]
# Salle des souvenirs : une berceuse au piano d'enfant, avec des trous là où le film saute.
REEL = [
    "A4:2 C5:1", "E5:3", "D5:1 C5:1 B4:1", "A4:3", "B4:2 E4:1", "G#4:3", "A4:1.5 B4:.5 C5:1", "-:3",
    "C5:2 A4:1", "F4:3", "D5:2 A4:1", "F5:2 E5:1", "D5:1 Bb4:1 F4:1", "E4:2 G#4:1", "A4:3", "-:3",
]
# Vide blanc : la berceuse du film, dont il ne reste que quelques notes.
BLANK = [
    "A4:3", "-:3", "D5:1 C5:2", "-:3", "B4:3", "-:3", "A4:2 E4:1", "-:3",
    "C5:3", "-:3", "D5:2 A4:1", "-:3", "F5:1 E5:2", "-:3", "A4:3", "-:3",
]
# Défaite : chaque phrase descend, et la dernière note tombe un peu à côté.
FUNERAL = [
    "E5:1.5 E5:.5 E5:1", "D5:1 C5:2", "D5:1.5 D5:.5 F5:1", "E5:1 C5:1 A4:1", "B4:1.5 B4:.5 D5:1", "C5:1 B4:1 G#4:1", "A4:3", "-:3",
    "C5:1.5 C5:.5 F5:1", "E5:1 C5:2", "D5:1.5 C5:.5 A4:1", "C5:2 A4:1", "Bb4:1.5 Bb4:.5 D5:1", "B4:1 G#4:2", "A4:2 G#4:1", "A4:3",
]
BROKEN = [
    "-:3", "-:1 E5:.5 C5:.5 A4:1", "-:3", "-:3", "-:3", "-:1 E5:.5 D5:.5 B4:.5 -:.5", "-:3", "C5:.5 B4:.5 A4:1 -:1",
    "-:3", "-:1 G5:.5 E5:.5 C5:1", "-:3", "-:3", "-:3", "-:1 E5:.5 D5:.5 -:1", "-:3", "E5:.5 C5:.5 -:2",
]
# Boss : des cuivres graves, toujours sur le temps.
HEAVY = [
    "A3:2 C4:1", "E4:2 D4:.5 C4:.5", "D4:1.5 F4:.5 D4:1", "C4:2 A3:1", "B3:1 D4:1 E4:1", "G#3:3", "A3:1 B3:1 C4:1", "E4:3",
    "F4:1.5 E4:.5 C4:1", "G4:2 E4:1", "D4:1 F4:1 A4:1", "E4:2 C4:1", "Bb3:1 D4:1 F4:1", "E4:1.5 D4:.5 B3:1", "A3:.5 A3:.5 C4:1 E4:1", "E4:2 G#3:1",
]


def midi(name):
    return NAMES[name[:-1]] + 12 * (int(name[-1]) + 1)


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def chord(bar):
    bass, notes = CHORDS[PROGRESSION[bar % GRID]]
    return midi(bass), [midi(n) for n in notes.split()]


# --- Instruments : (fréquence, secondes) → échantillons --------------------------

def shape(n, i, attack, release):
    return min(i / (attack * RATE), 1.0) * min((n - i) / (release * RATE), 1.0)


def partials(freq, seconds, weights, decay=0.0, attack=0.01, release=0.05, vibrato=0.0, ratios=None, faster=0.0):
    """Somme d'harmoniques. `faster` : les harmoniques hautes s'éteignent plus vite."""
    n = int(seconds * RATE)
    out = [0.0] * n
    for k, weight in enumerate(weights):
        f = freq * (ratios[k] if ratios else k + 1)
        if f > 5500 or weight == 0:
            continue
        step, d, phase = TAU * f / RATE, decay * (1 + faster * k), 0.0
        for i in range(n):
            t = i / RATE
            phase += step * (1 + vibrato * math.sin(TAU * 5.3 * t)) if vibrato else step
            out[i] += weight * math.sin(phase) * (math.exp(-d * t) if d else 1.0)
    return [v * shape(n, i, attack, release) for i, v in enumerate(out)]


def string(freq, seconds, bright=0.5, damp=0.996):
    """Corde pincée (Karplus-Strong)."""
    size = max(2, int(RATE / freq))
    rng = random.Random(size)
    line, last = [], 0.0
    for _ in range(size):
        last += bright * (rng.uniform(-1, 1) - last)
        line.append(last)
    out, n = [], int(seconds * RATE)
    for i in range(n):
        j = i % size
        v = line[j]
        line[j] = damp * 0.5 * (v + line[(j + 1) % size])
        out.append(v * min((n - i) / 600, 1.0))
    return out


def hiss(seconds, low, high, decay, seed=1):
    rng, out, a, b = random.Random(seed), [], 0.0, 0.0
    ka, kb = 1 - math.exp(-TAU * high / RATE), 1 - math.exp(-TAU * low / RATE)
    for i in range(int(seconds * RATE)):
        a += ka * (rng.uniform(-1, 1) - a)
        b += kb * (a - b)
        out.append((a - b) * math.exp(-decay * i / RATE))
    return out


def slide(start, end, seconds, decay=4.0, weights=(1, 0.3, 0.1)):
    out, phase, n = [], 0.0, int(seconds * RATE)
    for i in range(n):
        x = i / n
        phase += TAU * start * (end / start) ** x / RATE
        out.append(sum(w * math.sin((k + 1) * phase) for k, w in enumerate(weights)) * math.exp(-decay * i / RATE) * shape(n, i, 0.01, 0.04))
    return out


def layer(*parts):
    out = [0.0] * max(len(p) for p, _ in parts)
    for samples, volume in parts:
        for i, v in enumerate(samples):
            out[i] += v * volume
    return out


INSTRUMENTS = {
    "bass": lambda f, s: string(f, min(s, 1.1), 0.35, 0.992),
    "reed": lambda f, s: partials(f, s, (1, 0.55, 0.42, 0.2, 0.16, 0.07), attack=0.03, release=0.05, vibrato=0.0025),
    "clarinet": lambda f, s: partials(f, s, (1, 0.04, 0.5, 0.03, 0.22, 0.02, 0.08), attack=0.03, release=0.05, vibrato=0.002),
    "whistle": lambda f, s: layer((partials(f, s, (1, 0.08), attack=0.04, release=0.06, vibrato=0.006), 1), (hiss(s, 900, 2600, 6), 0.12)),
    "box": lambda f, s: partials(f, 1.3, (1, 0.35, 0.12), decay=4.5, attack=0.002, release=0.2, ratios=(1, 3.01, 6.2), faster=1.2),
    "bell": lambda f, s: partials(f, 2.6, (1, 0.6, 0.4, 0.25), decay=1.4, attack=0.004, release=0.6, ratios=(1, 2.76, 4.1, 5.4), faster=0.8),
    "pad": lambda f, s: partials(f, s, (1, 0.6, 0.35, 0.25, 0.12), attack=0.7, release=0.7),
    "mallet": lambda f, s: partials(f, 0.6, (1, 0.25, 0.1), decay=9, attack=0.002, release=0.05, ratios=(1, 3.9, 9.2), faster=1.5),
    "harp": lambda f, s: string(f, 1.5, 0.45, 0.997),
    "pizz": lambda f, s: string(f, 0.4, 0.4, 0.97),
    "tuba": lambda f, s: partials(f, s, (1, 0.7, 0.45, 0.22, 0.1), decay=1.2, attack=0.035, release=0.08),
    "bassoon": lambda f, s: partials(f, s, (0.7, 1, 0.75, 0.4, 0.3, 0.12, 0.08), decay=1.0, attack=0.025, release=0.05, vibrato=0.002),
    "kazoo": lambda f, s: [math.tanh(2.2 * v) for v in partials(f, s, (1, 0.7, 0.6, 0.5, 0.35, 0.25), attack=0.03, release=0.05, vibrato=0.008)],
    "ocarina": lambda f, s: layer((partials(f, s, (1, 0.12, 0.05), attack=0.06, release=0.12, vibrato=0.003), 1), (hiss(s, 500, 1500, 5), 0.05)),
    "vibes": lambda f, s: partials(f, 2.0, (1, 0.12, 0.05), decay=2.4, attack=0.006, release=0.4, ratios=(1, 4.0, 9.9), faster=1.5),
    "nylon": lambda f, s: string(f, 1.3, 0.22, 0.994),
    "mute": lambda f, s: [math.tanh(1.4 * v) for v in partials(f, s, (0.7, 1, 0.55, 0.3, 0.12), attack=0.045, release=0.09, vibrato=0.004)],
    "cello": lambda f, s: partials(f, s, (1, 0.6, 0.42, 0.3, 0.2, 0.12, 0.08), decay=5, attack=0.012, release=0.05),
    "brass": lambda f, s: [math.tanh(1.8 * v) for v in partials(f, s, (1, 0.8, 0.62, 0.4, 0.25, 0.14), decay=0.6, attack=0.05, release=0.1)],
    "theremin": lambda f, s: partials(f, s, (1, 0.18, 0.05), attack=0.16, release=0.2, vibrato=0.012),
}
_notes = {}


def note(instrument, pitch, seconds):
    key = (instrument, round(pitch, 2), round(seconds, 3))
    if key not in _notes:
        _notes[key] = INSTRUMENTS[instrument](hz(pitch), seconds)
    return _notes[key]


class Track:
    """Une piste qui boucle : ce qui dépasse à la fin revient au début."""

    def __init__(self, bars, seed):
        self.data = [0.0] * (bars * BAR)
        self.rng = random.Random(seed)

    def put(self, samples, bar, beat, volume, sloppy=0.006):
        size = len(self.data)
        start = int(bar * BAR + beat * BEAT + self.rng.uniform(-sloppy, sloppy) * RATE)
        for i, v in enumerate(samples):
            self.data[(start + i) % size] += v * volume

    def play(self, instrument, pitch, bar, beat, beats, volume, sloppy=0.006):
        self.put(note(instrument, pitch, beats * BEAT / RATE), bar, beat, volume * self.rng.uniform(0.88, 1.06), sloppy)

    def tune(self, lines, instrument, first_bar, volume, shift=0, short=0.92):
        for bar, line in enumerate(lines):
            beat = 0.0
            for word in line.split():
                name, beats = word.split(":")
                if name != "-":
                    self.play(instrument, midi(name) + shift, first_bar + bar, beat, float(beats) * short, volume)
                beat += float(beats)


# --- Les pistes longues ------------------------------------------------------------

def bars():
    """Chaque mesure : numéro, section, basse, notes de l'accord."""
    for bar in range(GRID * SECTIONS):
        root, notes = chord(bar)
        yield bar, bar // GRID, root, notes


def fifth_of(root, bar):
    fifth = root + (7 if PROGRESSION[bar % GRID] != "E7" else 4)
    return fifth - (12 if fifth > 46 else 0)


def stand():
    """Le vide-garage : une valse de manège toute douce, guitare et basse rondes."""
    t = Track(GRID * SECTIONS, 1)
    for bar, section, root, notes in bars():
        t.play("bass", root if bar % 2 == 0 else fifth_of(root, bar), bar, 0, 1.6, 0.9)
        for beat in (1, 2):
            if section == 2 and beat == 2 and bar % 4 == 3:
                continue
            for k, n in enumerate(notes):
                t.play("nylon", n, bar, beat + 0.02 * k, 1, 0.4)
        if section in (1, 3):  # une nappe tiède en dessous
            for n in notes[:2]:
                t.play("pad", n, bar, 0, 3.6, 0.05)
    return t.data


def stand_tune():
    """La mélodie du manège, dans le grave : ocarina, clarinette, vibraphone."""
    t = Track(GRID * SECTIONS, 2)
    t.tune(THEME, "ocarina", 0, 0.42, shift=-12)
    t.tune(ANSWER, "clarinet", GRID, 0.34)
    t.tune(THEME, "vibes", 2 * GRID, 0.5, shift=-12)
    t.tune(ANSWER, "nylon", 2 * GRID, 0.4)
    t.tune(THEME, "clarinet", 3 * GRID, 0.3, shift=-12)
    t.tune(ANSWER, "vibes", 3 * GRID, 0.3)
    return t.data


def garage():
    """Le garage : contrebasse qui marche, balais sur la caisse claire, accords de fumée."""
    t = Track(GRID * SECTIONS, 4)
    swish = hiss(0.34, 700, 3600, 7, 2)
    swish = [v * min(i / 1500, 1.0) for i, v in enumerate(swish)]
    tick = hiss(0.06, 1500, 5000, 45, 4)
    for bar, section, root, notes in bars():
        third = notes[0] if notes[0] < 57 else notes[0] - 12
        steps = (root, fifth_of(root, bar), third - 12 if third - 12 > 38 else third) if bar % 2 == 0 else (root, root + 2, root + 3)
        for beat, n in enumerate(steps):
            if section == 2 and bar % 4 == 3 and beat:
                continue  # elle s'arrête, comme si quelqu'un écoutait
            t.play("bass", n, bar, beat, 1.0, 0.95 if beat == 0 else 0.7, 0.012)
        t.put(swish, bar, 1, 0.3)
        t.put(swish, bar, 2, 0.22)
        t.put(tick, bar, 1.66, 0.16)
        t.put(tick, bar, 2.66, 0.2)
        if bar % 2 == 0 or section == 3:
            for n in notes:
                t.play("vibes", n - 12 if n > 60 else n, bar, 1.66 if bar % 4 == 2 else 1, 2, 0.15)
        if section == 1 and bar % 4 == 1:  # une goutte dans un seau
            t.put(slide(520, 900, 0.09, 24, (1, 0.2)), bar, 2.33, 0.22)
    return t.data


def garage_tune():
    t = Track(GRID * SECTIONS, 5)
    t.tune(SHADY, "mute", 0, 0.24)
    t.tune(SHADY[8:], "bassoon", GRID + 8, 0.26, shift=-12)
    t.tune(SHADY, "vibes", 2 * GRID, 0.42)
    t.tune(SHADY[:8], "mute", 3 * GRID, 0.2, shift=-12)
    t.tune(SHADY[8:], "mute", 3 * GRID + 8, 0.22)
    return t.data


def greenhouse():
    """La serre : marimba qui goutte, nappes qui respirent, racines qui craquent."""
    t = Track(GRID * SECTIONS, 6)
    for bar, section, root, notes in bars():
        low, mid, high = notes
        for k, n in enumerate((low, high, mid, low, high - 12, mid)):
            if (bar * 5 + k * 3) % 7 != 6:
                t.play("mallet", n - 12 if section == 2 else n, bar, k * 0.5, 1, 0.5 if k % 3 == 0 else 0.34, 0.012)
        if bar % 2 == 0:
            for detune in (0, 0.1):
                t.play("pad", root + 12 + detune, bar, 0, 6.2, 0.13)
            t.play("pad", mid - 0.06, bar, 0.5, 5.6, 0.06)
        t.play("bass", root, bar, 0, 2.6, 0.5 if bar % 2 == 0 else 0.25)
        if bar % 4 == 2:  # des gouttes
            for k in range(3):
                t.put(slide(430 + 140 * ((bar + k) % 3), 760 + 160 * ((bar + k) % 3), 0.08, 26, (1, 0.15)), bar, 0.4 + 0.8 * k, 0.17)
        if section in (1, 3) and bar % 8 == 5:
            creak = [v * math.sin(i / 70.0) for i, v in enumerate(hiss(0.7, 120, 700, 3, bar))]
            t.put(creak, bar, 1, 0.55)
    return t.data


def greenhouse_tune():
    t = Track(GRID * SECTIONS, 7)
    t.tune(DAMP, "ocarina", 0, 0.32, short=1.02)
    t.tune(DAMP[8:], "theremin", GRID + 8, 0.2, shift=-12, short=1.05)
    t.tune(DAMP, "mallet", 2 * GRID, 0.5)
    t.tune(DAMP, "ocarina", 3 * GRID, 0.2, short=1.02)
    t.tune(DAMP, "clarinet", 3 * GRID, 0.14, shift=-12, short=1.02)
    return t.data


def cold_room():
    """La chambre froide : une boîte à musique grave et lente, le moteur qui ronronne,
    des glaçons qui tintent, et quelqu'un qui claque des dents."""
    t = Track(GRID * SECTIONS, 10)
    teeth = layer((slide(240, 190, 0.05, 60, (1, 0.3)), 0.7), (hiss(0.03, 300, 1800, 90, 11), 0.5))
    step = layer((hiss(0.22, 250, 1500, 16, 12), 0.8), (slide(80, 55, 0.2, 14, (1, 0.2)), 0.6))  # un pas dans la neige
    for bar, section, root, notes in bars():
        low, mid, high = notes
        t.play("bass", root, bar, 0, 2.6, 0.6)
        if bar % 2 == 0:  # le moteur : une quinte vide qui bat
            for n in (root + 0.0, root + 0.09, fifth_of(root, bar)):
                t.play("pad", n, bar, 0, 6.2, 0.13)
        steps = ((1, mid), (2, high)) if section != 2 else ((1, low), (1.5, mid), (2, high), (2.5, mid))
        for beat, n in steps:
            t.play("box", n - 12 if n > 62 else n, bar, beat, 1, 0.3, 0.014)
        t.put(step, bar, 0, 0.28, 0.01)
        if section in (1, 3):
            t.put(step, bar, 1.5, 0.16, 0.02)
        if bar % 4 == 1:  # deux glaçons au fond d'un verre
            t.play("vibes", high, bar, 1.5, 1, 0.13)
            t.play("vibes", high + 1, bar, 1.75, 1, 0.09)
        if bar % 8 == 6:  # les dents
            for k in range(8):
                t.put(teeth, bar, 1 + k * 0.17, 0.3 - 0.02 * k, 0.004)
    return t.data


def cold_room_tune():
    t = Track(GRID * SECTIONS, 11)
    t.tune(FROST, "vibes", 0, 0.42, shift=-12)
    t.tune(FROST[8:], "cello", GRID + 8, 0.26, shift=-12, short=1.05)
    t.tune(FROST, "ocarina", 2 * GRID, 0.26, shift=-12, short=1.02)
    t.tune(FROST, "vibes", 3 * GRID, 0.3, shift=-12)
    t.tune(FROST, "theremin", 3 * GRID, 0.1, shift=-12, short=1.05)
    return t.data


def attic():
    """Le grenier : une boîte à musique qui ralentit, une horloge, le plancher qui craque,
    et tout ce qui est joué revient une deuxième fois, plus loin."""
    t = Track(GRID * SECTIONS, 12)
    tick = layer((slide(520, 430, 0.04, 70, (1, 0.3)), 0.7), (hiss(0.02, 400, 1800, 120, 13), 0.4))
    tock = layer((slide(390, 330, 0.05, 60, (1, 0.3)), 0.8), (hiss(0.02, 300, 1500, 120, 14), 0.4))
    creak = [v * min(i / 2500, 1.0) for i, v in enumerate(slide(120, 175, 0.4, 5, (1, 0.6, 0.4, 0.3)))]
    for bar, section, root, notes in bars():
        low, mid, high = notes
        t.play("bass", root, bar, 0, 2.7, 0.55)
        steps = ((0, high), (1, mid), (2, low)) if section != 2 else ((0, low), (0.5, mid), (1, high), (2, mid))
        for beat, n in steps:
            t.play("box", n, bar, beat, 1, 0.3, 0.016)
            t.play("box", n, bar, beat + 0.75, 1, 0.1, 0.02)  # l'écho
        if bar % 2 == 0:
            t.play("pad", low, bar, 0, 6.2, 0.12)
            t.play("pad", high, bar, 0, 6.2, 0.09)
        for beat in range(3):
            t.put(tick if (bar * 3 + beat) % 2 == 0 else tock, bar, beat, 0.2, 0.002)
        if bar % 8 == 5:
            t.put(creak, bar, 1.2, 0.3)
        if section == 3 and bar % 4 == 3:
            t.play("vibes", high + 12, bar, 2, 1, 0.1)
    return t.data


def attic_tune():
    t = Track(GRID * SECTIONS, 13)
    t.tune(DUST, "vibes", 0, 0.38, shift=-12)
    t.tune(DUST, "cello", GRID, 0.24, shift=-12, short=1.05)
    t.tune(DUST[8:], "clarinet", 2 * GRID + 8, 0.26, shift=-12)
    t.tune(DUST, "nylon", 3 * GRID, 0.34, shift=-12)
    t.tune(DUST, "ocarina", 3 * GRID, 0.16, shift=-12, short=1.02)
    return t.data


def memories():
    """Le petit cinéma : un projecteur qui cliquette, un piano mécanique fatigué qui pleure un
    peu (deux notes presque justes), un violoncelle loin derrière."""
    t = Track(GRID * SECTIONS, 14)
    click = layer((slide(900, 640, 0.018, 160, (1, 0.4)), 0.6), (hiss(0.016, 700, 2600, 200, 15), 0.5))
    for bar, section, root, notes in bars():
        low, mid, high = notes
        t.play("bass", root, bar, 0, 2.8, 0.5)
        for beat, n in ((1, mid), (2, high)):
            if (bar * 3 + beat) % 11 != 7:  # une note manque de temps en temps
                t.play("box", n, bar, beat, 1.2, 0.2, 0.018)
                t.play("box", n + 0.13, bar, beat + 0.02, 1.2, 0.12, 0.018)
        if bar % 2 == 0:
            t.play("cello", root + 12, bar, 0, 6.0, 0.13)
            t.play("pad", mid, bar, 0, 6.2, 0.11)
        for k in range(12):  # la pellicule
            t.put(click, bar, k * 0.25, 0.1 if k % 4 else 0.17, 0.002)
        if section == 2 and bar % 4 == 2:
            t.play("theremin", high + 12, bar, 0, 2.6, 0.05)
    return t.data


def memories_tune():
    """La berceuse, puis la valse du vide-garage, tout au fond : on s'en souvient mal."""
    t = Track(GRID * SECTIONS, 15)
    t.tune(REEL, "vibes", 0, 0.36, shift=-12)
    t.tune(THEME, "box", GRID, 0.2, shift=-12, short=1.05)
    t.tune(REEL, "clarinet", 2 * GRID, 0.24, shift=-12, short=1.02)
    t.tune(REEL, "box", 2 * GRID, 0.14)
    t.tune(THEME, "cello", 3 * GRID, 0.22, shift=-24, short=1.05)
    t.tune(THEME, "vibes", 3 * GRID, 0.22, shift=-12)
    return t.data


def void():
    """Le vide blanc : presque rien. Une nappe qui respire, une note de boîte à musique de temps
    en temps, et le silence autour."""
    t = Track(GRID * SECTIONS, 16)
    for bar, section, root, notes in bars():
        low, mid, high = notes
        if bar % 2 == 0:
            t.play("pad", low, bar, 0, 6.4, 0.2)
            t.play("pad", high, bar, 0, 6.4, 0.13)
        if bar % 4 == 0:
            t.play("bass", root, bar, 0, 3.0, 0.3)
        if bar % 4 == 1:
            t.play("box", high, bar, 1, 1.4, 0.24, 0.02)
        if bar % 4 == 3 and section != 0:
            t.play("box", mid, bar, 0, 1.4, 0.18, 0.02)
            t.play("vibes", low + 12, bar, 2, 1.4, 0.1, 0.02)
        if section == 2 and bar % 4 == 2:
            t.play("cello", root + 12, bar, 0, 5.8, 0.1)
    return t.data


def void_tune():
    """Quelques notes de la berceuse, puis la valse du tout début, très loin, et plus rien."""
    t = Track(GRID * SECTIONS, 17)
    t.tune(BLANK, "vibes", 0, 0.36, shift=-12, short=1.3)
    t.tune(BLANK, "ocarina", GRID, 0.18, shift=-12, short=1.1)
    t.tune(BLANK, "vibes", GRID, 0.2, shift=-12, short=1.3)
    t.tune(THEME, "box", 2 * GRID, 0.24, shift=-12, short=1.1)
    t.tune(REEL[:8], "cello", 3 * GRID, 0.16, shift=-12, short=1.05)
    return t.data


def boss():
    """Les boss : gros tambours, violoncelles qui scient, cuivres très graves, chœur."""
    t = Track(GRID * SECTIONS, 8)
    drum = layer((slide(92, 41, 0.75, 6, (1, 0.45, 0.2)), 1.0), (hiss(0.2, 60, 900, 22, 6), 0.8))
    skin = layer((slide(150, 88, 0.26, 13, (1, 0.4)), 0.8), (hiss(0.12, 200, 2400, 30, 7), 0.6))
    for bar, section, root, notes in bars():
        t.put(drum, bar, 0, 1.0, 0.002)
        if section != 2 or bar % 2:
            t.put(drum, bar, 1.5, 0.55, 0.002)
        t.put(skin, bar, 2, 0.6, 0.003)
        t.put(skin, bar, 2.5, 0.45, 0.003)
        if bar % 4 == 3:  # roulement
            for k in range(6):
                t.put(skin, bar, 1.5 + k * 0.25, 0.3 + 0.08 * k, 0.003)
        for k in range(6):  # les violoncelles, en croches
            n = root + (12 if root < 40 else 0) + (0, 0, 12, 0, 1 if bar % 4 == 1 else 0, 7)[k]
            t.play("cello", n, bar, k * 0.5, 0.42, 0.5 if k % 3 == 0 else 0.34, 0.004)
        t.play("brass", root, bar, 0, 1.3, 0.3)
        t.play("brass", root, bar, 2, 0.6, 0.2)
        if section in (1, 3):
            for n in notes:
                t.play("pad", n, bar, 0, 3.6, 0.1)
                t.play("pad", n + 0.12, bar, 0, 3.6, 0.07)
        if bar % 8 == 0:
            t.play("bell", root + 12, bar, 0, 4, 0.4)
    return t.data


def boss_tune():
    t = Track(GRID * SECTIONS, 9)
    t.tune(HEAVY, "brass", 0, 0.3, shift=-12)
    t.tune(HEAVY, "brass", GRID, 0.24)
    t.tune(HEAVY, "cello", GRID, 0.3, shift=-12)
    t.tune(HEAVY[8:], "bassoon", 2 * GRID + 8, 0.34, shift=-12)
    t.tune(HEAVY, "brass", 3 * GRID, 0.26)
    t.tune(HEAVY, "brass", 3 * GRID, 0.24, shift=-12)
    return t.data


def defeat():
    """Défaite : une marche funèbre pour jouets. La valse du stand, au ralenti, jouée par un
    basson fatigué ; la boîte à musique n'arrive pas au bout de ses phrases."""
    t = Track(GRID, 21)
    for bar in range(GRID):
        root, (low, mid, high) = chord(bar)
        t.play("bass", root, bar, 0, 2.6, 0.55)
        t.play("pad", low, bar, 0, 3.1, 0.16)
        if bar % 2 == 0:
            t.play("cello", root + 12, bar, 0, 2.8, 0.2)
        t.play("cello", mid - 12, bar, 2, 0.8, 0.13)
    t.tune(FUNERAL, "clarinet", 0, 0.34, shift=-12, short=1.0)
    t.tune(FUNERAL, "cello", 0, 0.16, shift=-24, short=1.0)
    t.tune(BROKEN, "box", 0, 0.24, short=1.1)
    return t.data


def dark():
    """Le malaise : nappe grave qui bat, boîte à musique désaccordée, cloche, cœur."""
    t = Track(GRID * SECTIONS, 3)
    thump = slide(74, 38, 0.32, 9, (1, 0.2))
    for bar in range(GRID * SECTIONS):
        root, notes = chord(bar)
        section = bar // GRID
        for detune in (0, 0.13):
            t.play("pad", root - 12 + detune if root > 40 else root + detune, bar, 0, 4.0, 0.3)
        if section in (1, 3):
            t.play("pad", notes[0] + 0.1, bar, 0, 3.8, 0.13)
            t.play("pad", notes[1] - 0.12, bar, 0, 3.8, 0.1)
        if section in (0, 2, 3):
            t.put(thump, bar, 0, 0.5)
            t.put(thump, bar, 0.42, 0.32)
        if bar % 8 == 7:
            t.play("bell", root + 12 - 0.2, bar, 0, 3, 0.34)
        if bar % 8 == 4:  # un souffle qui passe derrière
            breath = hiss(2.6, 150, 700, 0, bar)
            t.put([v * math.sin(math.pi * i / len(breath)) for i, v in enumerate(breath)], bar, 0, 0.5)
    # La mélodie du début, deux fois plus lente, sur une boîte à musique fatiguée.
    for start in (GRID, 3 * GRID):  # (sections 2 et 4)
        for bar in range(GRID):
            _, notes = chord(bar)
            for beat, n in enumerate((notes[2], notes[1], notes[0])):
                if (bar + beat) % 4 != 3:
                    t.play("box", n + 12 - 0.18 - 0.02 * beat, start + bar, beat, 1, 0.3, 0.03)
    return t.data


# --- Un instrument par famille de cartes (16 mesures) -------------------------------

def card_track(name):
    t = Track(GRID, name)
    cans = [slide(f, f * 0.9, 0.16, 26, (1, 0.7, 0.4)) for f in (410, 530, 330)]
    for bar in range(GRID):
        root, notes = chord(bar)
        low, mid, high = notes
        if name == "pan":  # casserole : un « clang » grave sur le temps, un petit sur le 3
            clang = partials(233, 0.7, (1, 0.7, 0.5, 0.3), decay=7, attack=0.002, ratios=(1, 2.32, 3.87, 5.1), faster=0.5)
            t.put(clang, bar, 0, 0.55)
            if bar % 2:
                t.put(partials(311, 0.4, (1, 0.6, 0.4), decay=12, attack=0.002, ratios=(1, 2.32, 3.87)), bar, 2, 0.35)
        elif name == "chime":  # magie : arpège qui monte en triolets
            if bar % 2 == 0:
                for k, n in enumerate((low, mid, high, low + 12, mid + 12, high + 12)):
                    t.play("box", n, bar, k / 3, 1, 0.42)
        elif name == "pizzicato":  # pas de chat : croches à contretemps
            for k, n in enumerate((low, high, mid)):
                t.play("pizz", n + 12, bar, k + 0.5, 0.5, 0.75)
        elif name == "bassoon":  # quelqu'un marche sur la pointe des pieds
            for k, step in enumerate((0, 7, 3 if PROGRESSION[bar] in ("Am", "Dm") else 4)):
                t.play("bassoon", root + step + (0 if root > 40 else 12), bar, k, 0.4, 0.34)
        elif name == "harp":
            for k, n in enumerate((low - 12, mid - 12, high - 12, low, mid, high)):
                t.play("harp", n, bar, k * 0.5, 1, 0.55)
        elif name == "kazoo":  # réponse moqueuse
            if bar % 4 in (1, 3):
                for beat, beats, n in ((0.5, 0.4, high), (1, 0.4, high), (1.5, 0.9, mid if bar % 4 == 1 else low)):
                    t.play("kazoo", n + 12, bar, beat, beats, 0.13)
        elif name == "cans":  # vieilles boîtes de conserve
            for beat, which in ((0, 2), (1, 0), (1.5, 1), (2, 0), (2.5, 1)) if bar % 2 else ((0, 2), (1, 0), (2, 1)):
                t.put(cans[which], bar, beat, 0.4)
        elif name == "flute":  # l'hermine : une ligne haute, un peu hautaine
            if bar % 4 < 3:
                t.play("ocarina", high, bar, 0, 1.4, 0.36)
                t.play("ocarina", mid, bar, 1.5, 0.4, 0.3)
                t.play("ocarina", high if bar % 2 else low + 12, bar, 2, 0.9, 0.34)
        elif name == "march":  # tambour de petit soldat
            roll = layer((hiss(0.14, 300, 3200, 26, 5), 1.0), (slide(190, 150, 0.12, 24), 0.4))
            for beat, volume in ((0, 0.8), (1, 0.45), (1.5, 0.35), (2, 0.6), (2.25, 0.3), (2.5, 0.35), (2.75, 0.3)):
                t.put(roll, bar, beat, volume * (0.55 if bar % 2 and beat > 2 else 0.9), 0.003)
        elif name == "music_box":  # manège du stand
            for k, n in enumerate((high, mid, low, mid, high, low + 12)):
                t.play("box", n, bar, k * 0.5, 1, 0.36)
        elif name == "tuba":
            t.play("tuba", root if root >= 40 else root + 12, bar, 0, 0.8, 0.55)
            if bar % 2:
                t.play("tuba", (root if root >= 40 else root + 12) + 7, bar, 2, 0.6, 0.45)
        elif name == "anvil":  # outils : enclume et cliquet
            t.put(partials(415, 0.5, (1, 0.6, 0.35), decay=11, attack=0.001, ratios=(1, 2.71, 5.15)), bar, 1, 0.42)
            for k in range(5):
                t.put(hiss(0.03, 700, 3500, 90, k), bar, 2 + k * 0.17, 0.75)
        elif name == "rubber":  # « boing »
            t.put(slide(hz(low - 12), hz(high - 12), 0.4, 5, (1, 0.5, 0.25)), bar, 0.5 if bar % 2 else 0, 0.45)
            if bar % 2 == 0:
                t.put(slide(hz(high - 12), hz(low - 12), 0.35, 6, (1, 0.5, 0.25)), bar, 2, 0.4)
        elif name == "theremin":
            t.play("theremin", (high if bar % 2 else mid) + 12, bar, 0, 3.05, 0.2)
        elif name == "marimba":  # la serre : gouttes et bois
            for k, n in enumerate((low, high, mid, low + 12, mid, high)):
                if (bar + k) % 5 != 4:
                    t.play("mallet", n, bar, k * 0.5, 1, 0.6)
    return t.data


CARD_TRACKS = ["pan", "chime", "pizzicato", "bassoon", "harp", "kazoo", "cans", "flute", "march", "music_box",
    "tuba", "anvil", "rubber", "theremin", "marimba"]
LONG = {"stand": stand, "stand_tune": stand_tune, "garage": garage, "garage_tune": garage_tune,
    "greenhouse": greenhouse, "greenhouse_tune": greenhouse_tune, "cold_room": cold_room, "cold_room_tune": cold_room_tune,
    "attic": attic, "attic_tune": attic_tune,
    "memories": memories, "memories_tune": memories_tune,
    "void": void, "void_tune": void_tune,
    "boss": boss, "boss_tune": boss_tune, "dark": dark, "defeat": defeat}
# Au-dessus de cette fréquence, tout est adouci.
CUT = {"stand": 1300, "stand_tune": 1200, "garage": 1900, "garage_tune": 1800, "greenhouse": 2000, "greenhouse_tune": 1700,
    "cold_room": 1500, "cold_room_tune": 1500,
    "attic": 1500, "attic_tune": 1400,
    "memories": 1500, "memories_tune": 1400,
    "void": 1400, "void_tune": 1400,
    "boss": 2600, "boss_tune": 2000, "dark": 1100, "defeat": 1500}
# Niveau moyen voulu, sans dépasser PEAK : une nappe et un tambour s'entendent autant.
LOUD = {"stand": 0.062, "stand_tune": 0.044, "garage": 0.08, "garage_tune": 0.05, "greenhouse": 0.075, "greenhouse_tune": 0.05,
    "cold_room": 0.075, "cold_room_tune": 0.05,
    "attic": 0.07, "attic_tune": 0.05,
    "memories": 0.065, "memories_tune": 0.05,
    "void": 0.05, "void_tune": 0.045,
    "boss": 0.12, "boss_tune": 0.075, "dark": 0.08, "defeat": 0.085}
PEAK = 0.5
# Le début du jeu passe deux fois dans le filtre : aucun son pointu.
VELVET = ("stand", "stand_tune")
SQUASH = {"boss": 0.45, "garage": 0.3}


def make(name, folder):
    samples = LONG[name]() if name in LONG else card_track(name)
    # Deux tours de filtre pour que la boucle se referme sans clic.
    k, a, b = 1 - math.exp(-TAU * CUT.get(name, 2200) / RATE), 0.0, 0.0
    for v in samples[-4000:]:
        a += k * (v - a)
        b += k * (a - b)
    out = []
    for v in samples:
        a += k * (v - a)
        b += k * (a - b)
        out.append(b if name in VELVET else a)
    rms = math.sqrt(sum(v * v for v in out) / len(out))
    if name in SQUASH:  # les coups de tambour sont arrondis : tout le reste s'entend mieux
        out = [math.tanh(v * SQUASH[name] / rms) for v in out]
        rms = math.sqrt(sum(v * v for v in out) / len(out))
    volume = 32000 * min(LOUD.get(name, 0.042) / rms, PEAK / max(abs(v) for v in out))
    with wave.open(os.path.join(folder, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(array.array("h", [int(v * volume) for v in out]).tobytes())
    return "%-10s %6.1f s  niveau moyen %.3f" % (name, len(out) / RATE, rms * volume / 32000)


if __name__ == "__main__":
    folder = sys.argv[1]
    os.makedirs(folder, exist_ok=True)
    names = sys.argv[2:] or list(LONG) + CARD_TRACKS
    with Pool(max(2, (os.cpu_count() or 4) - 2)) as pool:
        for line in pool.starmap(make, [(n, folder) for n in names]):
            print(line)
