import 'elm-canvas'
import { Elm } from '../src/Main.elm'
import plants from '../content/plants.json'
import seasons from '../content/seasons.json'
import meter from '../content/meter.json'
import rules from '../content/rules.json'
import palettes from '../content/palettes.json'
import weather from '../content/weather.json'
import story from '../content/story.json'
import cameos from '../content/cameos.json'
import hints from '../content/hints.json'
import show from '../content/show.json'
import requests from '../content/requests.json'
import { load, save, requestPersistence } from './save.js'
import { handle as playAudio, soundOn } from './audio.js'

// The spec wants a true 180 x 320 backing canvas that CSS scales by a whole
// number with nearest-neighbour. elm-canvas multiplies its backing store by
// devicePixelRatio, so keep the real value for layout and hide it from the component.
const realDpr = window.devicePixelRatio || 1
Object.defineProperty(window, 'devicePixelRatio', { get: () => 1 })

async function boot() {
  const params = new URLSearchParams(location.search)
  const dev = import.meta.env.DEV
  const saves = params.has('new') ? [] : await load()

  const app = Elm.Main.init({
    node: document.getElementById('app'),
    flags: {
      plants, seasons, meter, rules, palettes, weather, story, cameos, hints, show, requests,
      saves,
      seed: (Math.random() * 0x7fffffff) | 0,
      startWeek: dev && params.has('week') ? Number(params.get('week')) : 1,
      width: window.innerWidth,
      height: window.innerHeight,
      dpr: realDpr,
      dev,
      soundOn: soundOn(),
    },
  })

  app.ports.saveGame.subscribe(save)
  app.ports.audio.subscribe(playAudio)
  app.ports.vibrate.subscribe((ms) => {
    if (navigator.vibrate) navigator.vibrate(ms)
  })
  requestPersistence()
}

boot()
