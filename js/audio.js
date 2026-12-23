// Plays what Elm asks for over the audio port: a looping track, one-off cues that
// duck it, short synthesized effects and rain or wind. It decides nothing about the
// game; it only remembers the sound switch on this phone.
import { songs, cues, midi } from './songs.js'

const KEY = 'pg-sound'
const LEVEL = { master: 0.5, music: 0.32, sfx: 0.55 }
const VOICE_GAIN = { p1: 0.5, p2: 0.16, tri: 0.55, noise: 0.35 }

export const soundOn = () => localStorage.getItem(KEY) !== '0'

let ctx = null
let buses = null
let pulses = {}
let noiseBuf = null
let on = soundOn()
let wanted = { track: '', rain: 0, wind: 0 }
let playing = null
let amb = null

const hz = (n) => 440 * Math.pow(2, (n - 69) / 12)
const jitter = () => 1 + (Math.random() * 0.08 - 0.04)

// a pulse wave of the given duty, from its Fourier series
function pulse(duty) {
  if (!pulses[duty]) {
    const n = 48
    const re = new Float32Array(n)
    const im = new Float32Array(n)
    for (let k = 1; k < n; k++) {
      re[k] = Math.sin(2 * Math.PI * k * duty) / (k * Math.PI)
      im[k] = (1 - Math.cos(2 * Math.PI * k * duty)) / (k * Math.PI)
    }
    pulses[duty] = ctx.createPeriodicWave(re, im)
  }
  return pulses[duty]
}

function start() {
  if (ctx) return
  const AC = window.AudioContext || window.webkitAudioContext
  if (!AC) return
  ctx = new AC()
  const master = ctx.createGain()
  master.gain.value = on ? LEVEL.master : 0
  master.connect(ctx.destination)
  const bus = (level) => {
    const g = ctx.createGain()
    g.gain.value = level
    g.connect(master)
    return g
  }
  buses = { master, music: bus(LEVEL.music), sfx: bus(LEVEL.sfx), amb: bus(1) }
  noiseBuf = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate)
  const d = noiseBuf.getChannelData(0)
  for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1
  setInterval(tick, 25)
  playTrack(wanted.track)
  setAmbience(wanted.rain, wanted.wind)
}

// Browsers keep audio silent until the player touches the page.
function unlock() {
  start()
  if (ctx && ctx.state === 'suspended' && !document.hidden) ctx.resume()
}
;['pointerdown', 'touchend', 'keydown'].forEach((e) => window.addEventListener(e, unlock, { passive: true }))

// ---- tones

function tone({ type = 'pulse', duty = 0.5, freq, to, at, dur, vol = 0.3, out, slide = dur }) {
  const o = ctx.createOscillator()
  if (type === 'pulse') o.setPeriodicWave(pulse(duty))
  else o.type = type
  o.frequency.setValueAtTime(freq, at)
  if (to) o.frequency.exponentialRampToValueAtTime(to, at + slide)
  const g = ctx.createGain()
  g.gain.setValueAtTime(0, at)
  g.gain.linearRampToValueAtTime(vol, at + 0.005)
  g.gain.setValueAtTime(vol, at + dur * 0.6)
  g.gain.linearRampToValueAtTime(0, at + dur)
  o.connect(g).connect(out)
  o.start(at)
  o.stop(at + dur + 0.02)
}

function noise({ at, dur, vol = 0.3, filter = 'lowpass', freq = 2000, to, q = 0.7, out }) {
  const s = ctx.createBufferSource()
  s.buffer = noiseBuf
  const f = ctx.createBiquadFilter()
  f.type = filter
  f.frequency.setValueAtTime(freq, at)
  if (to) f.frequency.exponentialRampToValueAtTime(to, at + dur)
  f.Q.value = q
  const g = ctx.createGain()
  g.gain.setValueAtTime(vol, at)
  g.gain.exponentialRampToValueAtTime(0.001, at + dur)
  s.connect(f).connect(g).connect(out)
  s.start(at, Math.random())
  s.stop(at + dur + 0.02)
}

function drum(kind, at, out) {
  const v = VOICE_GAIN.noise
  if (kind === 'k') tone({ type: 'sine', freq: 160, to: 45, at, dur: 0.14, vol: v * 1.6, out })
  if (kind === 's') noise({ at, dur: 0.12, vol: v, filter: 'bandpass', freq: 1800, q: 0.6, out })
  if (kind === 'h') noise({ at, dur: 0.04, vol: v * 0.5, filter: 'highpass', freq: 7000, out })
}

// ---- tracks: one step clock per playing song

function player(song, loop, out) {
  const p = { song, loop, out, step: 0, next: ctx.currentTime + 0.08, len: 0 }
  p.dt = 60 / song.bpm / song.div
  p.len = Math.max(...Object.values(song.voices).map((v) => v.length))
  return p
}

function schedule(p) {
  const horizon = ctx.currentTime + 0.15
  if (p.next < ctx.currentTime - 0.3) p.next = ctx.currentTime + 0.05
  while (p.next < horizon && !p.done) {
    if (!p.loop && p.step >= p.len) {
      p.done = true
      break
    }
    for (const [voice, tokens] of Object.entries(p.song.voices)) {
      const i = p.step % tokens.length
      const t = tokens[i]
      if (voice === 'noise') {
        if ('ksh'.includes(t)) drum(t, p.next, p.out)
        continue
      }
      const n = midi(t)
      if (n === null) continue
      let hold = 1
      while (hold < tokens.length && tokens[(i + hold) % tokens.length] === '.') hold++
      tone({
        type: voice === 'tri' ? 'triangle' : 'pulse',
        duty: voice === 'p1' ? p.song.duty : 0.5,
        freq: hz(n),
        at: p.next,
        dur: hold * p.dt * 0.92,
        vol: VOICE_GAIN[voice],
        out: p.out,
      })
    }
    p.step++
    p.next += p.dt
  }
}

let cue = null
let fading = []

function tick() {
  if (!ctx || ctx.state !== 'running') return
  if (playing) schedule(playing)
  fading = fading.filter((f) => ctx.currentTime < f.until)
  fading.forEach((f) => schedule(f.p))
  if (cue) {
    schedule(cue)
    if (cue.done && ctx.currentTime > cue.next + 0.3) {
      cue = null
      buses.music.gain.setTargetAtTime(LEVEL.music, ctx.currentTime, 0.4)
    }
  }
}

function playTrack(name) {
  wanted.track = name
  if (!ctx) return
  const now = ctx.currentTime
  if (playing) {
    playing.out.gain.setTargetAtTime(0, now, 0.4)
    fading.push({ p: playing, until: now + 2 })
    playing = null
  }
  if (!songs[name]) return
  const out = ctx.createGain()
  out.gain.setValueAtTime(0, now)
  out.gain.setTargetAtTime(1, now, 0.5)
  out.connect(buses.music)
  playing = player(songs[name], true, out)
}

function playCue(name) {
  if (!ctx || !cues[name]) return
  buses.music.gain.setTargetAtTime(LEVEL.music * 0.15, ctx.currentTime, 0.1)
  const out = ctx.createGain()
  out.gain.value = 1.4
  out.connect(buses.master)
  cue = player(cues[name], false, out)
}

// ---- rain and wind

function loop(filter, freq, q) {
  const s = ctx.createBufferSource()
  s.buffer = noiseBuf
  s.loop = true
  const f = ctx.createBiquadFilter()
  f.type = filter
  f.frequency.value = freq
  f.Q.value = q
  const g = ctx.createGain()
  g.gain.value = 0
  s.connect(f).connect(g).connect(buses.amb)
  s.start()
  return { f, g }
}

function setAmbience(rain, wind) {
  wanted.rain = rain
  wanted.wind = wind
  if (!ctx) return
  if (!amb) {
    amb = { rain: loop('lowpass', 1400, 0.4), wind: loop('bandpass', 420, 1.2) }
    const lfo = ctx.createOscillator()
    lfo.frequency.value = 0.15
    const depth = ctx.createGain()
    depth.gain.value = 220
    lfo.connect(depth).connect(amb.wind.f.frequency)
    lfo.start()
  }
  const now = ctx.currentTime
  amb.rain.g.gain.setTargetAtTime(rain * 0.12, now, 0.8)
  amb.wind.g.gain.setTargetAtTime(wind * 0.22, now, 0.8)
}

// ---- effects, each under half a second

const notes = (out, at, list, step, opts) =>
  list.forEach((n, i) => tone({ freq: hz(n) * opts.j, at: at + i * step, dur: step * 1.1, ...opts, out }))

const SFX = {
  tick: (o, t, j) => tone({ duty: 0.25, freq: 1400 * j, at: t, dur: 0.03, vol: 0.15, out: o }),
  water: (o, t, j) => {
    noise({ at: t, dur: 0.35, vol: 0.25, freq: 3200 * j, to: 700, out: o })
    tone({ type: 'sine', freq: 1500 * j, to: 900, at: t + 0.2, dur: 0.06, vol: 0.12, out: o })
  },
  harvest: (o, t, j) => notes(o, t, [72, 76, 79], 0.06, { duty: 0.25, vol: 0.22, j }),
  weed: (o, t, j) => {
    noise({ at: t, dur: 0.12, vol: 0.3, filter: 'bandpass', freq: 1300 * j, q: 1.5, out: o })
    tone({ type: 'triangle', freq: 500 * j, to: 180, at: t + 0.05, dur: 0.15, vol: 0.3, out: o })
  },
  slug: (o, t, j) => tone({ duty: 0.25, freq: 300 * j, to: 1000, at: t, dur: 0.22, vol: 0.18, out: o }),
  sow: (o, t, j) => {
    noise({ at: t, dur: 0.05, vol: 0.2, freq: 1200, out: o })
    noise({ at: t + 0.1, dur: 0.05, vol: 0.2, freq: 1000, out: o })
    tone({ type: 'triangle', freq: 880 * j, at: t + 0.18, dur: 0.07, vol: 0.2, out: o })
  },
  dig: (o, t, j) => {
    noise({ at: t, dur: 0.16, vol: 0.4, freq: 700 * j, out: o })
    noise({ at: t + 0.2, dur: 0.14, vol: 0.3, freq: 600 * j, out: o })
  },
  cover: (o, t, j) => noise({ at: t, dur: 0.3, vol: 0.18, filter: 'bandpass', freq: 800 * j, to: 3000, q: 0.8, out: o }),
  tend: (o, t, j) => notes(o, t, [76, 81], 0.07, { type: 'triangle', vol: 0.3, j }),
  sprout: (o, t, j) => tone({ type: 'triangle', freq: 400 * j, to: 1300, at: t, dur: 0.14, vol: 0.25, out: o }),
  droop: (o, t, j) => tone({ duty: 0.5, freq: 520 * j, to: 260, at: t, dur: 0.35, vol: 0.12, out: o }),
  frost: (o, t, j) => {
    tone({ type: 'sine', freq: 2100 * j, at: t, dur: 0.4, vol: 0.12, out: o })
    tone({ type: 'sine', freq: 2790 * j, at: t + 0.05, dur: 0.35, vol: 0.08, out: o })
  },
  thud: (o, t, j) => {
    tone({ type: 'sine', freq: 130 * j, to: 50, at: t, dur: 0.2, vol: 0.5, out: o })
    noise({ at: t, dur: 0.1, vol: 0.2, freq: 500, out: o })
  },
  nope: (o, t, j) => notes(o, t, [50, 47], 0.07, { duty: 0.5, vol: 0.12, j }),
  cheer: (o, t, j) => notes(o, t, [72, 76, 79, 84], 0.07, { duty: 0.25, vol: 0.2, j }),
  meow: (o, t, j) => {
    tone({ duty: 0.25, freq: 650 * j, to: 900, at: t, dur: 0.4, slide: 0.15, vol: 0.12, out: o })
  },
  hup: (o, t, j) => tone({ type: 'triangle', freq: 300 * j, to: 440, at: t, dur: 0.14, vol: 0.3, out: o }),
  robin: (o, t) => {
    for (let i = 0; i < 3 + Math.floor(Math.random() * 3); i++) {
      const f = 3000 + Math.random() * 1500
      tone({ type: 'sine', freq: f, to: f * (Math.random() < 0.5 ? 0.8 : 1.2), at: t + i * 0.09, dur: 0.07, vol: 0.05, out: o })
    }
  },
}

function playSfx(name) {
  if (!ctx || ctx.state !== 'running' || !on || !SFX[name]) return
  SFX[name](buses.sfx, ctx.currentTime + 0.01, jitter())
}

// ---- the port

export function handle(msg) {
  switch (msg.kind) {
    case 'sfx':
      return playSfx(msg.name)
    case 'music':
      return playTrack(msg.name)
    case 'cue':
      return playCue(msg.name)
    case 'ambience':
      return setAmbience(msg.rain, msg.wind)
    case 'enabled':
      on = msg.on
      localStorage.setItem(KEY, on ? '1' : '0')
      if (on) unlock()
      if (buses) buses.master.gain.setTargetAtTime(on ? LEVEL.master : 0, ctx.currentTime, 0.05)
      return
    case 'suspend':
      if (!ctx) return
      return msg.on ? ctx.suspend() : ctx.resume()
  }
}
