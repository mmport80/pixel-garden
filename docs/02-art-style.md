# Pixel Garden: Art style

Dec 20, 2026 · @John Orford

## Visual pillars

The game looks like a 16-bit handheld game from the late 1990s: chunky 16×16 tiles, a small shared palette, and a garden that visibly changes with the season.

- **Readable at a glance.** On a phone, a player must see which beds are dry, which crops are ready and what the weather is doing without zooming.
- **Cosy, not cute.** Soft, slightly muted colours and a damp Irish light. Nothing neon, nothing glossy.
- **The season is the star.** The same garden is redrawn four ways through palette and overlay changes, not new maps.
- **Small life everywhere.** A robin hopping, rain on the water butt, a cat on the wall. Motion is sparse but constant.
- **Family first.** Cameos are the most detailed sprites in the game and must be recognisable at 16×24 pixels.

Touchstones for mood (not to copy): top-down 16-bit farming and adventure games, the Game Boy Color’s limited palettes, and Irish back gardens on an overcast day.

## Resolution, grid and scaling

The game renders to a fixed 180×320 pixel canvas in portrait, then scales up by a whole number to fit the phone.

| Item | Value | Notes |
| --- | --- | --- |
| Internal canvas | 180 × 320 px, portrait | 9:16, fits most phones with small letterbox bars |
| Tile size | 16 × 16 px | Garden area is 11 × 16 tiles (176 × 256 px); 2 px margin each side |
| Bed size | 2 × 1 tiles per plot slot | One plant per slot; a bed holds 3 slots |
| Character sprites | 16 × 24 px | Head takes the top 10 px so hair and glasses read |
| Small critters | 8 × 8 px | Robin, butterflies, slugs |
| HUD band | Top 24 px and bottom 40 px | Meter and date at top, tool bar at bottom |
| Scaling | Integer only (×3 to ×6) | Nearest-neighbour, no smoothing, no sub-pixel movement |
| Font | 5 × 7 px bitmap font | Also a 3 × 5 px font for small numbers |

All art is drawn at 1×. Sprites sit on whole-pixel positions every frame, so nothing shimmers when it moves.

## Palette and seasonal colour shifts

One 32-colour master palette covers the whole game; seasons are made by remapping colour ramps, not by drawing new tiles.

- Art is drawn with **indexed ramps**: foliage (5 shades), soil (4), stone and gravel (4), wood (4), sky (4), skin (4), hair red (3), hair dark (3), flowers (6 accents), UI (4).
- Each season has a **ramp map**: a lookup that swaps, say, foliage shade 3 from spring green to autumn ochre. The tech side applies it as a palette swap at draw time.
- Time of day is a light **tint overlay** on top (warm at dawn and dusk, blue-grey at night), never a palette change.

| Season | Foliage | Sky | Ground | Overlay mood |
| --- | --- | --- | --- | --- |
| Winter | Dark olive, grey-green | Pale grey-blue `#C8D3DC` | Dark wet soil, frost white tips | Cool blue tint, frost sparkle |
| Early spring | Fresh yellow-green buds | Soft blue-grey `#B9CCD9` | Damp brown, first green | Neutral, light drizzle |
| Main sowing | Bright spring green `#7FBF5A` | Washed blue `#A9C9E2` | Rich brown, raked rows | Bright, clean |
| Summer | Deep green `#4E8F3A`, full | Warm blue `#8FBCE0` | Dry light-brown patches | Slight warm tint |
| Autumn | Ochre, rust, deep red | Grey-gold `#C9C2A8` | Leaf litter on gravel | Warm amber tint, falling leaves |
| Late autumn | Brown, bare stems | Heavy grey `#9AA3A8` | Covered beds, puddles | Desaturated, rain |

Hex values are starting points for the artist; final colours are tuned on a real phone screen outdoors and indoors.

## Garden environment tiles

The garden is viewed top-down at a slight three-quarter angle, so walls, sheds and the greenhouse show a front face. The house and patio sit at the bottom of the screen, the sheds at the top.

| Element | Tiles | Look | Seasonal variants |
| --- | --- | --- | --- |
| Patio | 11 × 2 at the bottom | Grey concrete slabs, a back door and window of the house | Wet sheen in rain, leaves in autumn |
| Beds | 5 beds of 6 × 1, along the length, plus 3 windowsill slots on the house | Timber edging, dark soil | Dry, moist, waterlogged, frosted, covered with fleece |
| Gravel paths | Between beds | Speckled grey-beige, 2-tile autotile | Puddles, leaf litter |
| Greenhouse | 3 × 3 on the right side | Pale glass panes with a white frame, staging inside | Condensation in winter, open vent in summer |
| Sheds | Two, 3 × 3 and 2 × 3, at the top | Weathered green and creosote brown | Snow line on roof, wet streaks |
| Walls | One tile wide, both sides | Rendered block with a capping stone, ivy in places | Ivy colour follows the season ramp |
| Decor | Single tiles | Bench, water butt, bird table, gnome, pots | Each has a rain and frost frame |

**Bed states must read without colour alone.** Dry soil shows light cracks, moist soil is dark and plain, waterlogged soil has small puddle highlights, frost adds white crystal dots. This also helps colour-blind players.

## Plants and growth stages

Every plant has the same five stages, drawn in a 24×40 cell that fills its 24×24 soil tile (the soil line is row 37; short crops stay in the bottom 24 px, tall ones may reach 8 px over the bed behind), so the player learns one visual language for all crops. Each crop has its own silhouette, every plant has a dark coloured outline, and a ready crop shows its produce and the same twinkle star.

1. **Seed:** a small mound with a marker stick showing the crop icon.
2. **Sprout:** two leaves, the same for every crop except bulbs (a green spear).
3. **Growing:** the plant’s own shape appears, about half height.
4. **Mature:** full shape, no produce yet.
5. **Ready:** produce or flowers visible, plus a one-pixel sparkle every 2 seconds.

Extra frames per plant:

- **Thirsty:** leaves droop by 1 to 2 px, colour one ramp step paler.
- **Damaged:** frost (blue-white edges), wind (stem bent, for sunflowers and tomatoes), blight (brown spots).
- **Dead:** a grey-brown husk. Cleared with one tap.
- **Sway:** a 2-frame idle sway for tall plants, triggered by wind.

Distinct silhouettes at the Mature stage: potato (bushy mound), tomato (staked, with a cane), chilli (small bush in a pot), carrot (feathery tops), pea (climbing a net), beetroot (red-veined leaves), garlic (straight strappy leaves), sunflower (tall stem, 16×32), lettuce, kale and chard (rosettes with different leaf edges), herbs (low clumps), and flowers (each with its own bloom colour). Harvested items get a separate 8×8 icon for the toast message and the harvest basket.

## Characters and cameos

Recognition comes from two or three strong features per person: hair colour and shape, glasses, one signature item of clothing. Faces are two eye pixels and an optional mouth pixel.

| Character | Sprite | Key features | Animations |
| --- | --- | --- | --- |
| Sister (player) | 16 × 24 | Red hair in a ponytail (her silhouette feature), the brightest red in the palette; olive jacket; yellow gardening gloves; wellies | Walk (4 directions, 4 frames), water, dig, harvest, wave, cheer |
| Her son, 6 | 12 × 14 | Red hair, half her height (his silhouette feature); bright blue jumper; yellow wellies | Walk, run, jump in puddle (in new wellies from 1 January), point at robin, slug patrol with a torch, wave |
| Her husband | 16 × 24 | Dark hair, thin-framed glasses, navy jumper; always holding a mug of coffee (his silhouette feature) | Walk, sip coffee (with a 2-frame steam wisp), wave, sit on bench |
| Neighbour’s cat | 12 × 8 | One distinct coat pattern | Walk, sit, sleep on wall, stretch |
| Sean, the old neighbour | Head and shoulders, 16 × 12 | Pops up over the wall: cap, white eyebrows | Pop up, nod, talk, duck down |

- Each person gets **seasonal outfits**: a coat and hat in winter, a rain jacket in wet weather, short sleeves in summer.
- A **portrait** of 32×32 px for each person appears beside their speech bubble.
- The palette reserves the red-hair ramp for the sister and her son only, so they are always easy to spot.

Open question: reference photos of each person, so the artist can pick the right features.

## Weather and effects

Weather is drawn as a full-screen particle layer plus a palette tint, and each event has a short warning visual so the player can react.

| Effect | Visual | Warning cue |
| --- | --- | --- |
| Drizzle | Sparse 1 px diagonal streaks, light grey tint | None, it is normal |
| Heavy rain | Dense 2 px streaks, splashes on patio and water butt, puddles grow | Dark cloud shadow drifts across the garden |
| Frost | White crystal dots on soil and leaves, breath puffs from characters | Sky turns clear and pale at dusk; a snowflake icon on the date |
| Wind | Leaves and petals blow across, tall plants sway, the shed door bangs | Clouds move fast; a wind-sock icon |
| Sun | Brighter palette step, small light motes, a long shadow per sprite | None |
| Blight conditions | A faint low mist over beds | Mist appears a day before damage |
| Falling leaves | 3 × 3 px leaves in autumn ramp colours, settle on gravel | Seasonal only |
| Snow (rare) | 2 px flakes, white caps on walls and sheds | Heavy grey sky |

**Juice on actions** (each action gets at least two of visual, sound and interface feedback):

- Watering: a can-tilt animation, 4 to 6 droplets, the soil darkens over 300 ms.
- Planting: soil puff of 3 particles, the marker stick pops up with a 1 px squash.
- Harvest: the item hops out in an arc to the basket icon, the basket bounces.
- Meter up: the bar fills with a light sweep; meter down: a short red flash on the bar, never a screen shake.

## UI, HUD and title screen

The HUD is two thin bands, so the garden fills most of the screen; all UI is drawn in the same pixel style, never native phone widgets.

**Top band (24 px):**

- Garden Health meter on the left: a 64 × 6 px bar in a wooden frame, with a small leaf icon. Colour runs from brown (low) through amber to green (high).
- Date and season in the centre: “Week of 14 March” (or the birthday itself during a birthday week), with a weather icon.
- A pause button on the right.

**Bottom band (40 px):** the tool bar, five 32 × 32 px buttons: seed pouch, watering can, hands (harvest and clear), fleece (cover), and a hint button. The selected tool gets a raised frame and a 1 px bounce.

**Messages:** a speech-bubble toast above the action point for meter changes (“+3 First sprout!”), and a portrait dialogue box at the bottom for cameos. Text uses the 5 × 7 px font, dark ink on parchment.

**Seed picker:** a pop-up grid of 16 × 16 crop icons, with in-season crops shown in full colour and out-of-season ones greyed but still selectable.

**Title screen:** the garden at dawn as a backdrop, slowly cycling through the seasons. A chunky pixel logo reading “Pixel Garden” with a smaller “Irish Edition” ribbon beneath, a blinking “Tap to start”, and the sister waving by the shed. The logo is an original design.

## Audio direction

Music and effects are chiptune, limited to four voices (two pulse, one triangle, one noise) like classic handheld sound chips, so the score feels of a piece with the art.

| Track | Mood | Tempo | Instrumentation notes |
| --- | --- | --- | --- |
| Title | Bright, welcoming, a hint of a reel | 112 BPM | Pulse melody in a lilting 6/8 |
| Winter | Quiet, sparse, hopeful | 72 BPM | Triangle bass, slow arpeggios, long gaps |
| Spring (early and sowing) | Fresh, stirring | 96 BPM | Pulse lead enters, light noise hi-hat |
| Summer | Warm, busy | 120 BPM | Full four voices, a jig-like bridge |
| Autumn (both) | Mellow, reflective | 88 BPM | Lower register lead, minor turns |
| Garden Show | Celebratory fanfare | 132 BPM | 20-second sting, then loops the season track |

Two story cues join the tracks: a short **birthday tune** (8 seconds, played at each of the three birthdays) and a slow, warm **party and credits** piece for the 17 October ending, which builds on the title melody.

**Effects (each under 0.5 s, with 3 to 5% random pitch variation on repeats):** water pour, seed plant, soil dig, harvest pop, sprout chime, meter up arpeggio, meter down soft thud, frost crackle, rain loop, wind loop, robin chirp, cat meow, wall-pop “hup” for the neighbour, menu tick.

Weather loops are noise-channel ambiences mixed under the music. A mute toggle and separate music and effects volumes sit in the pause menu.

## Drawing guidelines

Every asset follows the same few rules, gathered from working pixel artists; consistency across the set matters more than any one sprite being perfect.

**Light and shading**

- **One light, top-left, for every asset.** A sprite lit from one side beside a shed lit from the other looks pasted in ([Adobe](https://www.adobe.com/uk/products/firefly/discover/pixel-art-colour-palette.html)).
- **No pillow shading.** Shade by the object’s form, not its outline: no dark rim all round with a light centre ([Pixel Grimoire](https://medium.com/pixel-grimoire/how-to-start-making-pixel-art-4-f57f51dcfa02)).
- **Hue-shift the ramps.** Shadows lean cool (blue or purple), highlights lean warm (yellow). No pure black shadows and no pure white highlights ([Pixel Art Professional](https://skills.sh/willibrandon/pixel-plugin/pixel-art-professional)).

**Clusters and lines**

- **Clusters, not sprinkles.** Avoid single “orphan” pixels; they read as noise. Merge them into small clusters or remove them ([Pixel Grimoire](https://medium.com/pixel-grimoire/how-to-start-making-pixel-art-2-bcd705cb04d7)).
- **Smooth the jaggies.** Watch for accidental steps and doubled pixels in outlines and stems.
- **Foliage as bundles.** Not every leaf needs drawing. Build bushes from a few bundles of consistent size and shape in light, mid and dark, layered by the light ([Slynyrd: plants](https://slynyrd.com/blog/2019/3/7/pixelblog-15-plant-life), [Slynyrd: trees](https://slynyrd.com/blog/2023/5/22/pixelblog-44-top-down-trees)).

**Characters**

- **Silhouette test.** Fill each character solid black: it should still read, and still differ from the others ([pixnote](https://pixnote.net/en/learn/character)).
- **Colour budget.** About 5 to 6 colours for a small character, each with a job ([Sprite AI guide](https://www.sprite-ai.art/guides/how-to-create-16x16-pixel-art)).
- **The face does the work.** Light skin with dark eyes for contrast; moving an eye by one pixel changes the expression, so faces are tested one pixel at a time ([Pixel Joint](https://pixeljoint.com/Forum/printer_friendly_posts.asp?TID=26937)).
- **Readability over ornament.** A strong silhouette and a simple face carry a character ([gamedev.net](https://gamedev.net/news/6529/)).

**Tiles**

- **Hide the repetition.** Spread visual weight evenly, avoid one standout cluster or a patch of high contrast, and keep key clusters from touching ([Slynyrd: top-down tiles](https://www.slynyrd.com/blog/2019/8/27/pixelblog-20-top-down-tiles)).
- **One or two variants** of soil and gravel tiles are enough to break the pattern ([Slynyrd: side-view tiles](https://slynyrd.com/blog/2020/5/21/pixelblog-28-side-view-tiles)).
- **Draw in tile mode.** Use Aseprite’s tile mode so seams show while drawing; drop shadows seat sheds, walls and the greenhouse into the ground ([Slynyrd: tiles part 2](https://www.slynyrd.com/blog/2023/3/26/pixelblog-43-top-down-tiles-part-2)).

**Animation**

- **Four-frame walks.** At 16 × 24, a 4-frame walk played 1, 2, 3, 4, 3, 2 is enough ([OpenGameArt template](https://opengameart.org/content/walk-animation-template)). Frames need clearly different silhouettes or the motion won’t read ([Pixel Joint](https://pixeljoint.com/Forum/forum_posts.asp?TID=25611)).
- **Check at real size.** Zoom out often and judge every sprite at phone size, not at 800% ([ModDB](https://www.moddb.com/tutorials/through-the-magnifying-glass-part-three)).

**Fixes for the first test sheet**

1. The potato bush is lit round its rim; re-shade it from the top-left with darker leaves at the bottom right.
2. The soil speckles are single pixels; replace them with 2 to 3 pixel clusters.
3. The outline is near-black everywhere; use a dark coloured outline per material (dark brown for soil and wood, dark green for plants, dark red-brown for hair).
4. Shift the foliage ramp: shadows toward blue-green, highlights toward yellow-green.
5. Silhouette test passed in the family test sheet: her ponytail, his coffee mug and the son’s half height tell the three apart in solid black.

## Story props and gardener’s details

The story beats and the small real-garden touches need their own props; each is a single 16 × 16 tile or small sprite unless noted, drawn in the same palette ramps.

| Beat or detail | Props |
| --- | --- |
| Opening, 1 November | Soft Halloween pumpkin on the patio step, garlic cloves, tulip bulbs, a trowel |
| Prep weeks | Compost bin (with steam frames), leaf-mould bag labelled “ready in two years”, a rake |
| Seed catalogues, December | A 64 × 48 px indoor close-up: catalogue, pen circles, a mug |
| Christmas | Holly wreath on the back door, the robin on a spade handle |
| Son’s birthday, 1 January | Bunting across the shed, new wellies, the cress head (an eggshell with a drawn face and three growth frames) |
| Husband’s birthday, 18 January | Cake and two mugs on the bench, a hanging bird feeder, blue tits (8 × 8) |
| Chitting | Egg boxes of sprouting potatoes on the windowsill |
| St Patrick’s Day | A shamrock badge on the son |
| Hardening off | A seed tray the sister carries in and out |
| Gardener’s details | Seed packets on sticks, washing line with laundry (3 wind frames), water butt with level frames, slime trails, nibbled lettuce, caterpillars, a radio on the windowsill |
| Garlic | A garlic plait hanging on the shed wall |
| Garden Show | Rosettes in red, blue, yellow and green, a judge (16 × 24, clipboard and hat) |
| Birthday ending | Bunting from shed to house, fairy lights in the greenhouse, a harvest table that shows her real crops |
| Scrapbook | A photo frame with a handwritten-style caption strip, sized for a 176 × 256 snapshot scaled to half |

## Asset list

The full game needs 15 sprite sheets and one palette file; priority 1 is enough for the first playable build.

| Sheet | Contents | Size | Priority |
| --- | --- | --- | --- |
| `tiles_garden.png` | Soil states, gravel autotile, walls, patio, house edge | 16 × 16 tiles | 1 |
| `plants_veg.png` | 5 stages + thirsty, damaged, dead for each vegetable | 16 × 16 (sunflower 16 × 32) | 1 |
| `ui_hud.png` | Meter frame, tool buttons, icons, bubbles | Mixed | 1 |
| `font_5x7.png`, `font_3x5.png` | Bitmap fonts, Latin-1 including á é í ó ú | Glyph grid | 1 |
| `char_sister.png` | All animations, 3 outfits | 16 × 24 | 1 |
| `buildings.png` | Greenhouse, two sheds, seasonal roofs | 48 × 48 and 32 × 48 | 2 |
| `plants_flowers.png` | Flowers, bulbs, early bloomers, herbs | 16 × 16 | 2 |
| `fx_weather.png` | Rain, snow, leaves, sparkles, mist | 1 to 4 px particles | 2 |
| `char_family.png` | Son, husband, outfits | 12 × 14, 16 × 24 | 2 |
| `char_extras.png` | Cat, Sean (the old neighbour), robin, butterflies | Mixed | 3 |
| `decor_presents.png` | Bird table, cake on bench, gnome, pots, water butt | 16 × 16 | 3 |
| `portraits.png` | One 32 × 32 portrait per character | 32 × 32 | 3 |
| `title.png` | Logo and ribbon | 160 × 64 | 3 |
| `palettes.json` | Master palette + ramp maps per season | Data | 1 |
| props\_story.png | Story props and gardener’s details (see story props) | 16 × 16, catalogue scene 64 × 48 | 2 |
| ui\_scrapbook.png | Photo frame, caption strip, page background, rosettes | Mixed | 3 |

**Conventions:** PNG, indexed colour, transparent index 0, sheets laid out on a 16 px grid, file names in snake case, animation frames left to right. Each sheet ships with an Aseprite source file and a JSON frame map.
