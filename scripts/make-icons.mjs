// Writes the app icons in public/icons/ from a 16 x 16 pixel map, scaled up by
// whole pixels (nearest-neighbour), so they follow the art rules. Placeholder
// until a real icon is drawn. Run: node scripts/make-icons.mjs
import { writeFileSync } from 'node:fs'
import { deflateSync, crc32 } from 'node:zlib'

const map = [
  '................',
  '................',
  '................',
  '....GGG..GGG....',
  '...GLLLGGLLLG...',
  '...GLLLLLLLLG...',
  '....GGLLLLGG....',
  '......GLLG......',
  '.......GG.......',
  '.......GG.......',
  '.......GG.......',
  '...SSSSSSSSSS...',
  '..SDDSDDDDSDDS..',
  '..SSSSSSSSSSSS..',
  '................',
  '................',
]
const colours = {
  '.': [0x2f, 0x3b, 0x2a],
  G: [0x3c, 0x6e, 0x2e],
  L: [0x6d, 0xba, 0x45],
  S: [0x7a, 0x52, 0x30],
  D: [0x4a, 0x30, 0x20],
}

function chunk(type, data) {
  const len = Buffer.alloc(4)
  len.writeUInt32BE(data.length)
  const body = Buffer.concat([Buffer.from(type, 'ascii'), data])
  const crc = Buffer.alloc(4)
  crc.writeUInt32BE(crc32(body) >>> 0)
  return Buffer.concat([len, body, crc])
}

function png(size) {
  const scale = size / 16
  const rows = []
  for (let y = 0; y < size; y++) {
    const row = Buffer.alloc(1 + size * 3) // filter byte 0, then RGB
    for (let x = 0; x < size; x++) {
      const c = colours[map[Math.floor(y / scale)][Math.floor(x / scale)]]
      row.set(c, 1 + x * 3)
    }
    rows.push(row)
  }
  const ihdr = Buffer.alloc(13)
  ihdr.writeUInt32BE(size, 0)
  ihdr.writeUInt32BE(size, 4)
  ihdr[8] = 8 // bit depth
  ihdr[9] = 2 // truecolour
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk('IHDR', ihdr),
    chunk('IDAT', deflateSync(Buffer.concat(rows))),
    chunk('IEND', Buffer.alloc(0)),
  ])
}

for (const size of [192, 512]) {
  writeFileSync(`public/icons/icon-${size}.png`, png(size))
}
// iOS wants 180 x 180, which is not a whole multiple of 16; 176 is, centred by the OS.
writeFileSync('public/icons/apple-touch-icon.png', png(176))
console.log('wrote public/icons/')
