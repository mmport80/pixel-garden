// Writes tests/RealContent.elm from content/*.json, so the tests can decode the
// real numbers. Run `npm run gen:content` after changing any file in content/.
import { readFileSync, writeFileSync } from 'node:fs'

const files = ['plants', 'seasons', 'meter', 'rules', 'palettes', 'weather', 'story', 'cameos', 'hints', 'show', 'requests']
const obj = {}
for (const f of files) {
  obj[f] = JSON.parse(readFileSync(`content/${f}.json`, 'utf8'))
}
const json = JSON.stringify(obj, null, 2)
if (json.includes('"""')) throw new Error('content contains a triple quote')

writeFileSync(
  'tests/RealContent.elm',
  `module RealContent exposing (json)

{-| Generated from content/*.json by scripts/gen-real-content.mjs. Do not edit.
-}


json : String
json =
    """${json}"""
`,
)
console.log('wrote tests/RealContent.elm')
