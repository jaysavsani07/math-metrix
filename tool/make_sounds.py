"""Creates every sound of the game in assets/sounds from plain maths.

No samples or recordings are used, so the sounds are free of any licence.
Needs numpy. Run from the project folder: python3 tool/make_sounds.py
"""
import wave

import numpy as np

RATE = 44100


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def bell(freq, seconds, decay=9.0):
    """A soft marimba-like note: the high partials fade first."""
    t = time(seconds)
    return (np.sin(2 * np.pi * freq * t) * np.exp(-decay * t)
            + .35 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-decay * 1.8 * t)
            + .18 * np.sin(2 * np.pi * freq * 4 * t) * np.exp(-decay * 4 * t))


def slide(start, end, seconds, decay):
    """A tone that glides from one pitch to another."""
    t = time(seconds)
    freq = end + (start - end) * np.exp(-t * 5 / seconds)
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.exp(-decay * t)


def mix(*parts):
    """Adds (start in seconds, volume, sound) parts together."""
    length = max(int(RATE * at) + len(s) for at, _, s in parts)
    out = np.zeros(length)
    for at, volume, sound in parts:
        i = int(RATE * at)
        out[i:i + len(sound)] += volume * sound
    return out


def noise(seconds, decay, smooth):
    raw = np.random.default_rng(7).standard_normal(int(RATE * seconds))
    soft = np.convolve(raw, np.ones(smooth) / smooth, 'same')
    return soft / np.abs(soft).max() * np.exp(-decay * time(seconds))


def save(name, sound, peak):
    sound = sound / np.abs(sound).max() * peak
    edge = int(RATE * .002)
    sound[:edge] *= np.linspace(0, 1, edge)
    tail = int(RATE * .02)
    sound[-tail:] *= np.linspace(1, 0, tail)
    with wave.open(f'assets/sounds/{name}.wav', 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((sound * 32767).astype('<i2').tobytes())


C5, E5, G5, C6 = 523.25, 659.25, 783.99, 1046.5

save('tap', mix((0, 1, slide(900, 520, .07, 45)), (0, .2, noise(.02, 200, 4))), .35)
save('letter', bell(C5, .4, 11), .5)
save('land', mix((0, 1, slide(210, 75, .24, 17)), (0, .35, noise(.06, 70, 14))), .7)
save('open', mix((0, .5, slide(260, 900, .3, 7)), (.10, .7, bell(C5, .5)),
                 (.18, .7, bell(E5, .5)), (.26, .8, bell(G5, .6))), .6)
save('back', mix((0, .5, slide(720, 210, .26, 9)), (.03, .7, bell(G5, .4, 11)),
                 (.12, .8, bell(C5, .5, 9))), .5)
save('correct', mix((0, .8, bell(C5, .3, 12)), (.07, 1, bell(G5, .45, 9))), .6)
save('wrong', mix((0, 1, slide(240, 170, .16, 13)),
                  (.13, 1, slide(190, 110, .26, 11))), .6)
save('over', mix((0, .9, bell(G5 / 2, .5, 6)), (.2, .9, bell(E5 / 2, .5, 6)),
                 (.4, 1, bell(C5 / 2, .9, 4))), .6)


# Background music: 16 bars that repeat without a gap. Every note that rings
# past the end is added to the start, so the loop point cannot be heard.
MUSIC_RATE = 22050
BEAT = 13230  # samples, 100 beats a minute
BARS = 16


def hertz(note):
    return 440 * 2 ** ((note - 69) / 12)


def music():
    out = np.zeros(BEAT * 4 * BARS)

    def add(beat, note, beats, volume, decay, partials, attack=.006):
        t = np.arange(int(BEAT * beats)) / MUSIC_RATE
        sound = sum(level * np.sin(2 * np.pi * hertz(note) * k * t)
                    * np.exp(-decay * k ** .7 * t) for k, level in partials)
        sound *= np.minimum(1, t / attack)
        sound *= np.minimum(1, (t[-1] - t) / .04)
        at = (int(beat * BEAT) + np.arange(len(sound))) % len(out)
        out[at] += volume * sound

    chords = {'C': (48, 60, 64, 67), 'Am': (45, 57, 60, 64),
              'F': (41, 57, 60, 65), 'G': (43, 59, 62, 67),
              'Em': (40, 59, 64, 67), 'Dm': (38, 57, 62, 65)}
    order = ['C', 'Am', 'F', 'G', 'C', 'Em', 'F', 'G',
             'Am', 'F', 'C', 'G', 'Dm', 'F', 'G', 'G']
    # Notes of the tune as (beat in the bar, note); 0 bars leave it to rest.
    tune = [
        [(0, 76), (1.5, 79), (2.5, 76)], [(0, 72), (1.5, 76)],
        [(0, 77), (1.5, 76), (2.5, 72)], [(0, 74)],
        [(0, 76), (1.5, 79), (2.5, 84)], [(0, 83), (1.5, 79)],
        [(0, 81), (1.5, 77), (2.5, 72)], [(0, 74), (2, 79)],
        [(0, 72), (1, 76), (2, 81)], [(0, 81), (1.5, 77)],
        [(0, 79), (1.5, 76), (2.5, 72)], [(0, 74)],
        [(0, 77), (1.5, 74), (2.5, 77)], [(0, 81), (2, 77)],
        [(0, 79), (1.5, 74)], [],
    ]
    soft = [(1, 1), (2, .25)]
    marimba = [(1, 1), (4, .16)]
    for bar, name in enumerate(order):
        bass, *notes = chords[name]
        start = bar * 4
        add(start, bass, 1.8, .55, 2.2, [(1, 1), (2, .4), (3, .12)])
        add(start + 2, bass + 7, 1.6, .38, 2.6, [(1, 1), (2, .4), (3, .12)])
        for note in notes:
            add(start, note, 4.4, .07, .35, soft, attack=.35)
        for i, step in enumerate((0, 1, 2, 1, 0, 1, 2, 1)):
            add(start + i / 2, notes[step], 1.2, .15 if i % 2 else .2, 6,
                marimba)
        for beat, note in tune[bar]:
            add(start + beat, note, 2.5, .34, 3.2, marimba)
    return out


loop = music()
loop = loop / np.abs(loop).max() * .7
with wave.open('assets/sounds/music.wav', 'wb') as f:
    f.setnchannels(1)
    f.setsampwidth(2)
    f.setframerate(MUSIC_RATE)
    f.writeframes((loop * 32767).astype('<i2').tobytes())
