// Original chiptune tunes, written as steps. A song has a tempo (bpm), steps per beat
// (div), and up to four voices: p1 and p2 (pulse), tri (triangle) and noise.
// A note token is a name and octave ("F#4", "Bb3"); "." holds the note before it;
// "-" is a rest. Noise tokens are k (kick), s (snare), h (hat). Each voice loops on
// its own length; a cue plays once through its longest voice.

const ROOTS = { C: 0, 'C#': 1, Db: 1, D: 2, 'D#': 3, Eb: 3, E: 4, F: 5, 'F#': 6, Gb: 6, G: 7, 'G#': 8, Ab: 8, A: 9, 'A#': 10, Bb: 10, B: 11 }
const NAMES = ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B']

export function midi(token) {
  const m = /^([A-G][#b]?)(-?\d)$/.exec(token)
  return m ? ROOTS[m[1]] + 12 * (Number(m[2]) + 1) : null
}

const name = (n) => NAMES[n % 12] + (Math.floor(n / 12) - 1)

const split = (s) => s.trim().split(/\s+/)

// a triad from a chord name ("Am", "F#m", "Bb"), as midi notes around octave 3
function triad(chord) {
  const m = /^([A-G][#b]?)(m?)$/.exec(chord)
  const root = ROOTS[m[1]] + 48
  return [root, root + (m[2] ? 3 : 4), root + 7]
}

// eighth-note arpeggios, one bar of eight steps per chord
const arp = (chords) =>
  chords.flatMap((c) => {
    const [a, b, d] = triad(c)
    return [a, b, d, b + 12, d, b, a + 12, b].map(name)
  })

// a bouncing bass: root, octave, fifth, octave, an octave below the arpeggio
const bass = (chords) =>
  chords.flatMap((c) => {
    const [a, , d] = triad(c)
    return [a - 12, a, d - 12, a, a - 12, a, d - 12, d].map(name)
  })

const shift = (tokens, by) => tokens.map((t) => (midi(t) === null ? t : name(midi(t) + by)))

function song({ bpm, div = 2, chords, melody, drums, duty = 0.25, harmony = true }) {
  return {
    bpm,
    div,
    duty,
    voices: {
      p1: split(melody),
      ...(chords && harmony ? { p2: arp(chords) } : {}),
      ...(chords ? { tri: bass(chords) } : {}),
      ...(drums ? { noise: split(drums) } : {}),
    },
  }
}

export const songs = {
  title: song({
    bpm: 128,
    chords: ['G', 'C', 'Am', 'D', 'Em', 'C', 'G', 'G'],
    melody: `G4 . B4 . D5 . B4 .  C5 . . B4 A4 . G4 .  A4 . B4 . C5 . E5 .  D5 . . . - - - -
             E5 . D5 . B4 . G4 .  A4 . . G4 E4 . D4 .  G4 . A4 . B4 . A4 .  G4 . . . - - - -`,
    drums: 'k - h - s - h h',
  }),
  winter: song({
    bpm: 120,
    chords: ['C', 'Am', 'F', 'G', 'C', 'Am', 'F', 'G'],
    melody: `E4 . G4 . C5 . G4 .  A4 . G4 . E4 - C4 -  F4 . A4 . G4 . F4 .  E4 . D4 . . . G4 -
             E4 . G4 . C5 . B4 .  A4 . G4 . E4 . G4 .  F4 . E4 . D4 . G4 .  C4 . . . - - - -`,
    drums: 'k - h h s - h h',
  }),
  spring: song({
    bpm: 136,
    chords: ['D', 'G', 'Bm', 'A', 'D', 'G', 'A', 'D'],
    melody: `F#4 A4 D5 . A4 . F#4 .  G4 B4 D5 . B4 . G4 .  F#4 . D4 . F#4 B4 A4 .  E4 . . . - A4 C#5 E5
             D5 . C#5 D5 A4 . F#4 .  B4 . A4 B4 G4 . D5 .  C#5 . B4 . A4 . E4 .  D4 . . . - - - -`,
    drums: 'k - h - s - h -',
  }),
  summer: song({
    bpm: 144,
    duty: 0.5,
    chords: ['C', 'Am', 'F', 'G', 'C', 'Am', 'Dm', 'G'],
    melody: `E5 - E5 . G5 . E5 .  C5 . . . A4 . C5 .  F5 . E5 . D5 . C5 .  D5 . . . G4 - B4 -
             C5 - E5 . G5 . A5 .  G5 . E5 . C5 . A4 .  F4 . A4 . D5 . C5 .  B4 . . . G4 - - -`,
    drums: 'k - h k s - h -',
  }),
  autumn: song({
    bpm: 124,
    chords: ['G', 'C', 'G', 'D', 'G', 'Am', 'D', 'G'],
    melody: `D5 . B4 . G4 . B4 .  E5 . . D5 C5 . E5 .  D5 . B4 . G4 . D5 .  A4 . . . - - D5 -
             B4 . D5 . G5 . D5 .  E5 . C5 . A4 . C5 .  B4 . A4 . F#4 . A4 .  G4 . . . - - - -`,
    drums: 'k - h k s - h -',
  }),
  party: song({
    bpm: 152,
    duty: 0.5,
    chords: ['F', 'Bb', 'C', 'F', 'Dm', 'Bb', 'C', 'F'],
    melody: `F4 A4 C5 F5 . C5 A4 C5  D5 . Bb4 . D5 . F5 .  E5 . G5 . E5 . C5 .  F5 . . . - C5 D5 E5
             F5 . E5 . D5 . A4 .  Bb4 . D5 . F5 . D5 .  C5 . E5 . G5 . E5 .  F5 . . . - - - -`,
    drums: 'k h s h k k s h',
  }),
}

// The birthday song is a traditional tune, in sixteenth notes and 3/4 time.
const birthday = split(`C4 . . C4  D4 . . . C4 . . . F4 . . .  E4 . . . . . . . C4 . . C4
  D4 . . . C4 . . . G4 . . .  F4 . . . . . . . C4 . . C4  C5 . . . A4 . . . F4 . . .
  E4 . . . D4 . . . . . . . Bb4 . . Bb4  A4 . . . F4 . . . G4 . . .  F4 . . . . . . . . . . . - -`)

export const cues = {
  birthday: { bpm: 120, div: 4, duty: 0.25, voices: { p1: birthday, tri: shift(birthday, -12) } },
  show: {
    bpm: 132,
    div: 2,
    duty: 0.25,
    voices: {
      p1: split('C5 . G4 C5 E5 . G5 . . . E5 G5 C6 . . . . . - -'),
      p2: split('E4 . E4 E4 G4 . C5 . . . G4 C5 E5 . . . . . - -'),
      tri: split('C3 . . . C3 . . . G2 . . . C3 . . . . . - -'),
      noise: split('k - - - k - - - s - s - k - - - s - - -'),
    },
  },
}
