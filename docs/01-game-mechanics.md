# Pixel Garden: Game mechanics

Dec 20, 2026 · @John Orford

## Story arc and length

The game is one play-through of about an hour, from 1 November, when the garden is put to bed and next year begins, to 17 October (the sister’s birthday). It is a satisfying single year in the garden, not a long-term game.

- **Shape:** a start with quick, satisfying autumn jobs (garlic, bulbs, leaves), a short cosy winter with two birthdays, a busy spring and summer where her own autumn planting pays off, the Garden Show in late August, then a harvest and a birthday party in the garden as the ending.
- **Length:** about 56 minutes of garden time plus about 6 minutes of scenes. It works in sessions of 5 to 10 minutes, and autosave means she can stop at any point.
- **No failing:** nothing she does can end the game early or lose it. Bad luck costs meter points and a few plants, never the year.
- **The player is a gardener, not a gamer.** Controls stay to one tap; the depth comes from real gardening detail she will recognise, not from game systems.
- **After the ending:** a “Keep pottering” option lets her carry on in the garden with no story and no Show. It is a bonus, not a goal, so it needs no extra content.

## Calendar and pacing

Each game day is one real-world week of the gardening year, so the year runs 51 weeks from 1 November to 17 October, and plants grow at believable speeds (carrots take about 12 weeks).

| Season | Weeks | Dates | Real time per week | Growth multiplier | Real time in total |
| --- | --- | --- | --- | --- | --- |
| Late autumn | 1 to 5 | 1 Nov to 5 Dec | 40 s | 0.4 | 3.5 min |
| Winter | 6 to 18 | 6 Dec to 6 Mar | 15 s | 0.25 | 3.5 min |
| Early spring | 19 to 22 | 7 Mar to 3 Apr | 70 s | 0.6 | 4.5 min |
| Main sowing | 23 to 31 | 4 Apr to 5 Jun | 100 s | 1.0 | 15 min |
| Summer | 32 to 44 | 6 Jun to 4 Sep | 100 s | 1.2 | 21.5 min |
| Autumn | 45 to 51 | 5 Sep to 17 Oct | 80 s | 0.8 | 8 min |

- Week *n* starts on 1 November + 7 × (*n* − 1). The date reads “Week of 14 March”. During a birthday week it reads the birthday itself, such as “18 January”.
- Week 51 starts on 17 October and holds only the birthday ending.
- Short winter and late-autumn weeks keep the quiet stretch to about 7 minutes in all, and the winter birthdays break it up; the time saved goes to the busy sowing and summer weeks (changed after the first playtest). Weeks grow longer as the days lengthen, which matches the Irish daylight she knows.
- All weekly rules (growth, water, frost, cameos) run at the start of each week, with a short dawn fade.
- Time only passes while the game is open, and pausing stops it completely. Scenes pause the clock while they play.

## Story beats

Twenty short scripted moments carry the year; three are birthdays, and each one teaches or rewards something a gardener does at that time of year.

| Week | Date | Beat | What happens |
| --- | --- | --- | --- |
| 1 | 1 November | **Putting the garden to bed** (opening) | A damp grey morning, the son’s Halloween pumpkin going soft on the patio step. She plants garlic cloves (the tutorial for sowing), then tulip bulbs along the wall. |
| 2 | 8 November | Compost | She spreads compost over the empty beds. The robin follows the spade, looking for worms. |
| 3 | 15 November | Leaves | Leaves are raked into a leaf-mould bag behind the shed. Fleece goes over the kale. |
| 7 | 13 December | Seed catalogues | Indoors by the window, she circles what to grow next year. This picks the crops that appear in her seed pouch. |
| 8 | 20 December | Christmas | A holly wreath on the back door, and the robin on the spade handle like a Christmas card. |
| 9 | 1 January | **Son’s birthday** | A frosty morning, bunting on the shed with a big “6”, the son in new wellies for his 6th birthday. He sows a cress head (an eggshell with a drawn face) on the windowsill. They pick the kale she covered in November for the birthday dinner. |
| 10 | 3 January | Cress hair | The cress head sprouts “hair”. The son laughs and gives it a name. |
| 12 | 18 January | **Husband’s birthday** | Cake and coffee on the bench. His present is a bird feeder; blue tits start visiting. Snowdrops are out along the wall. |
| 15 | 7 February | Chitting | Seed potatoes go into egg boxes on the windowsill. Tomatoes and chillies are sown in the greenhouse. |
| 17 | 21 February | First bee | The crocuses open and a bumblebee visits. |
| 20 | 17 March | St Patrick’s Day | The neighbour: “Paddy’s Day, spuds in.” The chitted potatoes go into the bed. The son wears a shamrock. |
| 21 | 21 March | Daffodils | The daffodils along the wall flower. |
| 24 | 11 April | Her tulips | The tulips she planted in November come into flower. |
| 27 | 2 May | Hardening off | Tender seedlings go out by day and back in at night for a week (tap the tray to carry it). |
| 30 | 23 May | Last frost | The neighbour: “That’s the last of the frost.” Time to plant out tomatoes and courgettes, and earth up the potatoes. |
| 34 | 20 June | First earlies | The first new potatoes are dug. The son finds them like buried treasure. |
| 37 | 11 July | Her garlic | The garlic she planted in November is lifted, plaited and hung in the shed. |
| 39 | 25 July | Blight warning | A blight warning comes on the radio: damp, mild weather ahead. |
| 43 | 22 August | **Garden Show** | She picks one item from the year’s harvest to enter. The rosette depends on the meter (see meter section). |
| 51 | 17 October | **Sister’s birthday** (ending) | A garden party at dusk with bunting and the whole family. The neighbour leans on the wall and the cat sits on the shed. The year’s scrapbook plays, then a closing message from her brother, then credits over the garden. |

- A beat fires at the start of its week, plays for 10 to 30 seconds, and can be skipped with a tap.
- Beats that ask for an action (plant the garlic, sow the cress, plant the potatoes) wait for it, with the hint arrow pointing.
- The garden at the start already holds what a real garden would in November: kale and leeks in one bed, herbs at the bed edges, and snowdrops, crocus and daffodils along the wall.

Open question: the wording of the closing message.

## Player actions

The player has four tools and a hint button; every action is one tap and costs nothing, and watering is light because Irish rain does most of it.

| Tool | Tap on | Effect |
| --- | --- | --- |
| Seed pouch | An empty slot | Opens the seed picker (the crops she chose in December, plus bulbs and garlic), then sows at the Seed stage |
| Watering can | Any bed | Waters the whole bed (+1 moisture, max 4) |
| Watering can | The greenhouse | Waters all 4 greenhouse slots at once |
| Hands | A Ready plant | Harvest it |
| Hands | A plant showing a job icon | Does the job (see below) |
| Hands | A dead plant | Clears it to the compost bin |
| Hands | A seedling in the greenhouse or on the windowsill | Pick it up; the next tap on an empty slot plants it there |
| Fleece | A bed | Toggles the cover on or off |
| Hint | (button) | The nearest cameo says the most useful thing to do now |

**Gardener’s jobs.** At the right moment a plant shows a small job icon. Doing it is optional and gives +1 meter and a small growth or harvest bonus; ignoring it costs nothing.

| Job | Plant | When | Bonus |
| --- | --- | --- | --- |
| Earth up | Potatoes | Growing stage, after the last frost | Harvest +1, no green potatoes |
| Pinch out side shoots | Tomatoes | Mature stage, once | Ready 1 week sooner |
| Tie in | Sweet peas, tomatoes, sunflowers | Growing stage | Gale damage chance halved |
| Cut for the house | Sweet peas | In bloom | More blooms (the more you cut, the more they flower) |
| Thin out | Carrots, beetroot | Sprout stage | Harvest +1 |
| Plait and hang | Garlic | On harvest | Garlic plait appears on the shed wall |

There is no energy, money or shop, seeds never run out, and a growing plant can’t be pulled up by mistake.

## Beds, soil and water

The garden has 5 outdoor beds of 3 slots (15 slots), 4 greenhouse slots and 3 windowsill slots; each bed tracks one moisture value from 0 to 4, and outside summer the rain keeps it topped up.

| Moisture | State | Effect on plants |
| --- | --- | --- |
| 0 | Dry | Plants with water need 1 or 2 are thirsty and don’t grow |
| 1 | Damp | Plants with water need 1 grow |
| 2 to 3 | Moist | All plants grow |
| 4 | Waterlogged | Plants grow; after 2 waterlogged weeks in a row, each Seed or Sprout plant has a 25% chance a week to rot. Garlic and bulbs don’t mind |

**Weekly moisture change**, in this order:

1. Evaporation: −1 in summer (−2 in a sunny summer week), 0 in every other season.
2. Rain from last week’s weather: drizzle +1, heavy rain +2, snow +1 (capped at 4).
3. Thirst check, then growth (see plant model).

In practice, she waters only in summer dry spells and in the greenhouse. A thirsty plant droops for one week as a warning and dies only if it is still dry the week after.

**Compost:** a bed she composts in November grows 10% faster all year and shows darker soil. This is the first payoff of the prep work.

**Fleece cover:** a covered bed gets no rain, ignores frost and gale damage, and grows at 0.9×. After 2 sunny weeks under fleece in spring or summer, the plants get thirsty (it gets hot under there), which teaches her to take it off.

**Windowsill:** indoors, no weather, growth fixed at 0.7×, moisture drops by 1 a week. Plants there stop at the Growing stage until moved out.

## Plant model

Each plant moves through Seed, Sprout, Growing, Mature and Ready by collecting growth points once a week; the four numbers in `stageWeeks` are the points needed for each step.

**Weekly growth** (if the plant is not thirsty):

```latex
\text{growth} = \text{season multiplier} \times \text{place modifier} \times \text{plant modifier}
```

- Place modifier: open bed 1.0 (1.1 if composted), under fleece 0.9, greenhouse (see greenhouse), windowsill fixed 0.7.
- Plant modifier: 1.0 normally; 0.3 if sown well out of season; 0.75 for potatoes that weren’t chitted; 0.5 for chillies outdoors.
- Points carry over between stages.

**Thirst:** a plant is thirsty when bed moisture is below its water need. It droops and doesn’t grow; still thirsty the next week, it dies.

**Ready and after:** a Ready vegetable waits for harvest as long as it would in a real garden (`keepsWeeks` in plants.json, 3 if unset), then goes over (dies): peas, lettuce and courgettes 2 weeks; tomatoes and tulips 3; garlic and sunflowers 4; beetroot 5; earlies, chard and chillies 6; carrots and maincrop potatoes 8. Exceptions:

- **Leafy greens and herbs** (cut and come again): harvesting drops them back to Mature, and they can be picked 3 times.
- **Flowers** stay in bloom until the end of the game unless frost takes them. Cutting gives a harvest and drops them to Mature; they re-bloom after 2 points.
- **Bulbs and early bloomers** flower once, then die back to a dormant marker for the rest of the year.

**Hardiness:** hardy plants survive frost from Growing onwards; at Seed or Sprout, frost kills 50% of them. Tender plants die from any frost outdoors unless covered. Garlic, kale, leeks and bulbs ignore frost (kale is said to taste sweeter after a frost, and the son says so).

**Chitting:** a seed potato on the windowsill is chitted after 3 weeks. Planted out, it keeps the chitted bonus.

## Plant data table

Starting values for `plants.json`, tuned so each crop is ready when an Irish gardener would expect it, assuming the sowing week shown; stage points are Seed→Sprout, Sprout→Growing, Growing→Mature, Mature→Ready.

| Plant | Typical sowing | Stage points | Ready around | Tender | Water need | Risks | Harvest meter |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Garlic | Planted 1 Nov (week 1) | 3, 6, 7, 8; ready by week 36 | Early July (week 36) | No | 1 | None | +3 |
| Tulips | Planted 1 Nov (week 1) | 2, 2, 3, 2.5; in bud by week 22, in flower by week 24 | Mid-April (week 24) | No | 1 | None | +3 on bloom |
| First early potatoes (Home Guard) | Chitted Feb, planted 17 Mar | 2, 2, 4, 3 | Early June (week 32) | No | 1 | Frost on shoots, blight | +3 |
| Maincrop potatoes (Rooster) | Planted mid-April | 3, 4, 8, 7 | Early September (week 45) | No | 1 | Blight | +3 |
| Tomatoes | Greenhouse, March; out late May | 3, 4, 7, 7 | Late July (week 38) | Yes | 2 | Frost, gale, blight | +4 |
| Chillies | Greenhouse, early Feb; stay in | 3, 6, 10, 10 | Mid-August (week 41) | Yes | 2 | Frost; 0.5× outdoors | +5 |
| Courgettes | Greenhouse, late April; out late May | 2, 2, 3, 3 | Early July (week 36), then every week | Yes | 2 | Frost | +2 per pick |
| Peas | Late March outdoors | 2, 3, 3, 3 | Mid-June (week 33) | No | 1 | Frost on seedlings | +2 |
| Carrots | Mid-April outdoors | 2, 3, 4, 2 | Early July (week 36) | No | 1 | Frost on seedlings | +2 |
| Beetroot | April to June | 2, 3, 3, 3 | 10 to 11 weeks after sowing | No | 1 | Frost on seedlings | +2 |
| Lettuce | March to August | 1, 2, 2, 2 | About 7 weeks after sowing | No | 2 | Frost on seedlings | +1 per pick |
| Chard | April to July | 2, 3, 3, 3 | About 10 weeks after sowing | No | 1 | None after Growing | +1 per pick |
| Sunflowers | Early May outdoors | 2, 3, 5, 5 | Mid-August (week 42), in time for the Show | No | 2 | Gale | +3 on bloom |
| Sweet peas | Greenhouse, early Feb; out in April | 3, 4, 5, 6 | Late June onwards | No | 2 | Frost on seedlings | +2 on bloom, +1 per cut |
| Marigolds, cosmos, nasturtiums | May | 2, 2, 4, 4 | July onwards | Marigold, nasturtium: yes | 1 | Frost | +2 on bloom, +1 per cut |
| Cress head | Week 9 on the windowsill | 1, 0, 0, 0 | The week after | No | 1 | None | Story only |

**Already in the garden at the start:** kale and leeks (Mature, pickable through winter, +1 per pick), parsley, mint and thyme at the bed edges (cut and come again from April), and snowdrops, crocus and daffodils along the wall, which flower on their story weeks (12, 17 and 21).

**Courgette glut:** each pick returns the plant to Mature and it is Ready again a week later, until frost. By August the harvest basket overflows, which the neighbour comments on.

The headless simulation checks every “ready around” week against these numbers before the art for later stages is drawn.

## Gardener’s details

Small true-to-life touches a gardener will spot without being told; most are visual only, and a few give a tiny bonus so noticing them feels rewarded.

| Detail | When it shows | Effect |
| --- | --- | --- |
| The robin follows the spade, waiting for worms | Any dig, sow or plant-out | Visual |
| Seed packets on sticks mark each row | After sowing | Visual; tap to read the crop and variety |
| Egg boxes of chitting potatoes on the windowsill | February to March | Visual |
| The water butt fills when it rains | Rain weeks | Visual |
| The compost bin steams on cold mornings | Winter | Visual |
| Washing on the line | Dry, breezy weeks (“a grand drying day”) | Visual |
| Slime trails and a nibbled lettuce leaf | The morning after a wet week | Visual; the son goes on slug patrol with a torch once in June |
| Marigolds planted next to tomatoes | Any time both are in one bed | +1 meter once: “the hoverflies like those” |
| Cabbage white caterpillars on the nasturtiums | July | Visual; leaves look nibbled, flowers are fine |
| A blackbird singing from the wall at dusk | Spring and summer | Sound |
| The radio on the windowsill | Forecast weeks and the blight warning | The weather forecast is read out in the toast |
| The leaf-mould bag | From week 3 | Label reads “ready in two years” |
| His coffee mug left on the wall | After any husband visit | Visual, gone the next week |
| The garlic plait on the shed wall | After the July harvest | Visual, stays to the end |

Hint lines carry real tips in plain words, such as “Plant bulbs three times their own depth” or “Don’t water the potatoes when it’s this wet”. Each tip appears once.

## Weather

Each week’s weather is rolled a week ahead from the season’s table and shown as a forecast icon by the date, so she can always prepare for frost or wind.

| Season | Sunny | Drizzle | Heavy rain | Frost | Gale | Snow |
| --- | --- | --- | --- | --- | --- | --- |
| Late autumn | 15% | 35% | 25% | 15% | 10% | 0% |
| Winter | 15% | 35% | 20% | 20% | 7% | 3% |
| Early spring | 20% | 35% | 15% | 20% | 10% | 0% |
| Main sowing | 30% | 35% | 15% | 5% | 15% | 0% |
| Summer | 40% | 35% | 15% | 0% | 10% | 0% |
| Autumn | 25% | 35% | 20% | 5% | 15% | 0% |

**Effects:**

- **Sunny:** an extra −1 moisture in summer only. The husband may sit on the bench, and the washing goes out.
- **Drizzle / heavy rain:** moisture +1 / +2 on uncovered beds. Heavy rain fills puddles on the patio for the son.
- **Frost:** kills tender plants in open beds and 50% of hardy Seed and Sprout plants. Fleece and the greenhouse protect.
- **Gale:** tall plants at Mature or Ready in open beds have a 40% chance to be flattened (20% if tied in). A flattened plant keeps growing at half harvest value. In winter, one gale is read out on the radio as a named storm.
- **Snow:** acts as frost plus moisture +1.
- **Blight:** in summer, after 2 or more rain weeks in a row, a mist and the radio warning appear. The next week, each outdoor potato and tomato has a 40% chance of blight (10% in the greenhouse). Blighted plants die the week after unless harvested first, at half value.

**Fixed weather:** no frost after the “last frost” beat (week 30), no gale in the week of the Garden Show, and a dry, still evening for the birthday party. The roll is repeated if it would break these, or if it would make 3 frosts or 3 gales in a row.

## Greenhouse and windowsill

The greenhouse is the warm, safe place for early sowing and tender crops: 4 slots that never get frost, gales or rain, watered all together with one tap.

- **Growth:** season multiplier + 0.3, with a floor of 0.6 and a cap of 1.2. Chillies grow at full speed here.
- **Water:** the greenhouse holds one moisture value for all 4 slots. It drops by 1 a week (2 in a sunny summer week). Watering fills it to 4 in summer and to 3 otherwise, so a sunny week never leaves a watered tomato thirsty and the cold months never waterlog it. The water job comes up when the soil is low or when the forecast week will dry it below what a plant needs.
- **Protection:** immune to frost, snow and gales. Blight chance drops to 10%.
- **Hot weeks:** the roof vent opens on sunny summer weeks as a cue to water.

**Windowsill:** three slots inside the kitchen window, used for the cress head and chitting potatoes, and as overflow for seedlings. It grows at a fixed 0.7× and plants stop at the Growing stage until moved out.

**The intended rhythm:** sow tomatoes, chillies and sweet peas in the greenhouse in February; move the sweet peas out in April; harden off the tomatoes in early May and plant them out after the last frost; keep the chillies inside as the prize crop. Courgettes go in the greenhouse in late April and out with the tomatoes.

## Garden Health meter and the Show

The meter runs from 10 to 100 and starts at 50; it shows how the garden is doing and sets the rosette at the Garden Show, but it can never end the game.

| Event | Change | Toast example |
| --- | --- | --- |
| Seed sprouts | +1 | “The peas are up!” |
| Harvest | Plant’s value (+1 to +5) | “+4 Tomatoes!” |
| First harvest of a crop | +2 extra | “First spuds of the year!” |
| Flowers come into bloom | +2 | “The sweet peas are out” |
| Gardener’s job done | +1 | “Earthed up nicely” |
| Story beat completed | +2 | “Garlic’s in for next year” |
| Family cameo visit | +2 | “A visit from the young lad” |
| Cat or neighbour visit | +1 | “The cat’s on the wall again” |
| Plant thirsty (per plant, per week) | −1 | “The lettuce is wilting” |
| Plant dies (thirst, frost, blight, rot, gone over) | −3 | “Frost got the courgettes” |
| Gale flattens a plant | −2 | “The wind knocked the sunflowers” |

- The meter never drops below 10, and by at most 10 in one week.
- Several changes at once show as one toast with the net amount and up to three reasons.

**Garden Show (week 43, 22 August).** She picks one item from the harvest basket to enter. Her score is the meter plus the entry’s bonus: chillies +8, tomatoes or a sunflower +6, sweet peas +5, anything else +3.

| Score | Rosette | Judge’s line |
| --- | --- | --- |
| 90 or more | First prize, red | “Best in show, no question.” |
| 75 to 89 | Second prize, blue | “Lovely work. Very close.” |
| 60 to 74 | Third prize, yellow | “A fine garden.” |
| Under 60 | Highly commended, green | “Plenty to be proud of.” |

The rosette is pinned to the shed door for the rest of the game and appears at the birthday party.

**Presents** appear when the meter is high, alongside the story’s own gifts (the bird feeder on 18 January):

| Present | Meter needed | Stays |
| --- | --- | --- |
| Pots of flowers on the patio | 70, first time | To the end |
| Gnome by the shed | 85, first time | To the end |
| Cake on the bench | 70 or more, 20% chance a week | That week only |

## Cameos and hints

Outside the story beats, cameos are rolled each week and bring the hints, so advice always comes from a familiar face.

| Cameo | Weekly chance | Special behaviour |
| --- | --- | --- |
| Son | 35% | Jumps in puddles in rain weeks, points at the robin, cheers at harvests, sizes himself against the sunflowers |
| Husband | 25% | Coffee on the bench in sunny weeks, helps carry the harvest basket |
| Neighbour’s cat | 20% | Walks the wall, naps on the shed roof, sits in a freshly raked bed |
| Sean, the old neighbour | 15%, or 100% when an urgent hint is due | Pops up over the wall with a line, then ducks down |

- The same person never visits two weeks running, and at most two visitors on screen at once.
- A cameo stays 12 to 18 real seconds. Tapping one plays a wave and a line.

**Hints** are checked each week; the most urgent one is spoken by the next cameo, or by the neighbour at once if urgent.

| Priority | Trigger | Example line |
| --- | --- | --- |
| Urgent | Frost forecast and a tender plant or seedling is uncovered outdoors | “Frost tonight, cover those seedlings!” |
| Urgent | Gale forecast and a tall plant is uncovered and not tied in | “Big wind coming. Throw a fleece over those sunflowers.” |
| Urgent | Blight mist is showing | “That’s blight weather. Lift what you can.” |
| High | A plant drooped last week | “Those carrots look parched.” |
| High | A ripe crop has one week left before it goes over | “Get those peas picked before they go over.” |
| Normal | A gardener’s job is waiting | “Them spuds want earthing up.” |
| Flavour | Nothing else | A seasonal line, such as “Grand soft day” or “Great drying out today” |

The hint button asks for the top hint at any time. Hints never block the game and never repeat a line in the same week.

## Ending and tuning

The game ends on 17 October with the birthday party, whatever happened during the year; the meter only changes how full and bright the ending is.

**The birthday ending (week 51):**

1. Dusk, bunting from the shed to the house, lights in the greenhouse.
2. The family gathers on the patio, the neighbour leans on the wall, the cat sits on the shed roof. The Show rosette is on the shed door.
3. The harvest table shows the year’s best produce, drawn from what she actually grew.
4. The scrapbook plays: one snapshot for each “first” of the year (first sprout, first harvest, each birthday, the tulips, the Show), about 2 seconds each.
5. A closing card with a message from her brother, then credits scrolling over the garden.
6. Two options: “Keep pottering” (free play, no story) or “Start a new year” (a fresh garden on 1 November).

**Tuning targets** for the headless simulation (CI fails outside these bands):

| Metric | Attentive player bot | Casual player bot |
| --- | --- | --- |
| Total play time to the ending | 55 to 65 min | 55 to 65 min |
| Meter on Show day | 80 to 100 | 55 to 75 |
| Rosette | First or second | Second or third |
| Plants lost in the year | Under 15% | Under 35% |
| Harvests in the year | 35 to 50 | 20 to 35 |
| Longest gap with nothing to do | Under 60 s | Under 60 s |

The attentive bot follows every hint and does every job. The casual bot plays one random useful action every 5 seconds and follows half the urgent hints.
