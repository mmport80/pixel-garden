// Chiptune tunes: an original title tune, and traditional Irish jigs and reels for
// the seasons and the party, written as steps. A song has a tempo (bpm), steps per beat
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

// arpeggios, one bar per chord: eight steps, or six for a jig
const arp = (chords, bar) =>
  chords.flatMap((c) => {
    const [a, b, d] = triad(c)
    return (bar === 6 ? [a, b, d, b + 12, d, b] : [a, b, d, b + 12, d, b, a + 12, b]).map(name)
  })

// a bouncing bass below the arpeggio: root and fifth on the beats
const bass = (chords, bar) =>
  chords.flatMap((c) => {
    const [a, , d] = triad(c)
    return bar === 6
      ? [name(a - 12), '.', name(a), name(d - 12), '.', name(a)]
      : [a - 12, a, d - 12, a, a - 12, a, d - 12, d].map(name)
  })

// Tunes in ABC notation, the way traditional tunes are written down: C to B is
// octave 4, c to b octave 5, a number after a note is its length in steps, ^ _ =
// are sharp, flat and natural. The key gives the sharps.
const SHARPS = { G: 'F', Em: 'F', D: 'FC', Edor: 'FC' }

function abc(key, text) {
  const out = []
  const re = /([\^_=]?)([A-Ga-g])(\d?)/g
  let m
  while ((m = re.exec(text.replace(/[|:]/g, ' ')))) {
    const letter = m[2].toUpperCase()
    const acc = m[1] === '^' ? '#' : m[1] === '_' ? 'b' : m[1] === '=' ? '' : SHARPS[key].includes(letter) ? '#' : ''
    out.push(letter + acc + (m[2] === letter ? 4 : 5))
    for (let i = 1; i < Number(m[3] || 1); i++) out.push('.')
  }
  return out
}

const shift = (tokens, by) => tokens.map((t) => (midi(t) === null ? t : name(midi(t) + by)))

function song({ bpm, div = 2, bar = 8, chords, melody, tune, drums, duty = 0.25, harmony = true }) {
  return {
    bpm,
    div,
    duty,
    voices: {
      p1: tune || split(melody),
      ...(chords && harmony ? { p2: arp(chords, bar) } : {}),
      ...(chords ? { tri: bass(chords, bar) } : {}),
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
  // The Swallowtail Jig
  winter: song({
    bpm: 112,
    div: 3,
    bar: 6,
    chords: ['Em', 'Em', 'D', 'D', 'Em', 'Em', 'D', 'Em', 'Em', 'Em', 'Em', 'D', 'Em', 'Em', 'D', 'Em'],
    tune: abc('Edor', `GEE BEE|GEG BAG|FDD ADD|dcd AGF|GEE BEE|GEG B2c|dcd AGF|GEE E3|
                       Bcd e2f|e2f edB|Bcd e2f|edB d3|Bcd e2f|e2f edB|dcd AGF|GEE E3|`),
    drums: 'k - h s - h',
  }),
  // Haste to the Wedding
  spring: song({
    bpm: 116,
    div: 3,
    bar: 6,
    chords: ['D', 'D', 'D', 'A', 'D', 'D', 'G', 'D'],
    tune: abc('D', 'AFA Agf|ede fdB|AFA AGF|GFG EFG|AFA Agf|ede fdB|AFA dcB|AFD D3|'),
    drums: 'k - h s - h',
  }),
  // Drowsy Maggie, a reel
  summer: song({
    bpm: 120,
    duty: 0.5,
    chords: ['Em', 'D', 'Em', 'D', 'Em', 'D', 'Em', 'D', 'D', 'A', 'D', 'D', 'D', 'A', 'D', 'D'],
    tune: abc('Edor', `E2BE dEBE|E2BE AFDF|E2BE dEBE|BABc dAFD|E2BE dEBE|E2BE AFDF|E2BE dEBE|BABc dAFD|
                       d2fd c2ec|defg afge|d2fd c2ec|BABc dAFD|d2fd c2ec|defg afge|d2fd c2ec|BABc dAFD|`),
    drums: 'k - h - s - h h',
  }),
  // The Kesh Jig
  autumn: song({
    bpm: 112,
    div: 3,
    bar: 6,
    chords: ['G', 'D', 'C', 'G', 'G', 'D', 'C', 'D', 'G', 'C', 'G', 'D', 'G', 'C', 'Em', 'G'],
    tune: abc('G', `G3 GAB|A3 ABd|edd gdd|edB dBA|G3 GAB|A3 ABd|edd gdB|AGF G3|
                    BAB dBd|ege dBA|BAB dBG|ABA AGA|BAB dBd|ege dBd|gfg aga|bgf g3|`),
    drums: 'k - h s - h',
  }),
  // The Irish Washerwoman, quick for the party
  party: song({
    bpm: 132,
    div: 3,
    bar: 6,
    duty: 0.5,
    chords: ['G', 'G', 'D', 'D', 'G', 'G', 'D', 'G', 'G', 'G', 'D', 'D', 'G', 'G', 'D', 'G'],
    tune: abc('G', `BGG DGG|BGB dcB|cAA EAA|cBc edc|BGG DGG|BGB dcB|cBc Adc|BGG G3|
                    bgg dgg|bgb dgb|aff dff|afa dfa|bgg dgg|bgb dcB|cBc Adc|BGG G3|`),
    drums: 'k h s k h s',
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
