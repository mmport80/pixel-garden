# Pixel Garden: Core loop, second pass

Dec 21, 2026. Written after the first playtest; agreed with John.

This doc replaces the real-time clock, the tool bar and the pacing table in
`01-game-mechanics.md`. Where the two disagree, this one wins. The growth, weather,
frost, blight, story, cameos, Show and ending rules in 01 still stand.

## Why a second pass

The first build played itself. Weeks ticked by in real time, and her taps were
corrections: water the dry one, clear the dead one. The action happened the instant
she tapped, and C walked over afterwards for show. Feedback was text and a meter.
The reward, a harvest, was weeks away, with nothing in between.

A cosy game needs three loops that each feel good on their own:

| Timescale | Loop | What makes it feel good |
| --- | --- | --- |
| Seconds | A job: she taps a plant, C walks over and does it | The world changes because of her: soil darkens, a plant perks up, a crop hops into the basket |
| A minute | A week: a few jobs, then the night passes | Small needs to fix every week; the week ends with the garden visibly growing |
| The year | Requests from the family, the story, the Show, the birthday | People she loves ask for things, and react when she grows them |

## The week is a turn

Time no longer passes on a clock. Each week is a turn.

1. **Dawn.** The weekly rules run, as before: the weather arrives, the soil dries or
   soaks, plants grow, frost and blight strike. New small needs appear (see below).
2. **The day.** She has a few hours of **daylight**, the week's job budget. Each job
   takes one hour. The budget follows the Irish light:

   | Season | Daylight (jobs a week) |
   | --- | --- |
   | Late autumn | 3 |
   | Winter | 2 |
   | Early spring | 4 |
   | Main sowing | 6 |
   | Summer | 7 |
   | Autumn | 5 |

   Winter is short because there is little light, not because the clock runs fast.
   She sees the day go by in the light, not a counter running out: clear in the
   morning, golden in the afternoon, low and rosy for the last hour.
3. **Evening.** When C finishes the last job of the day, dusk settles over the garden
   and the night comes by itself. She can also tap **Next week** whenever she likes.
   Jobs she taps once the light has gone are not refused: C does them first thing
   the next morning, out of that day's daylight. The night passes as a short time-lapse (about 3 seconds): the sky
   darkens, the weather rolls through, plants grow a stage with a little pop, and
   any visitor arrives at dawn.

Nothing happens while she is not tapping, so she can take her time, put the phone
down mid-week, or read the story without missing anything. The whole year should
still take about an hour; with about 51 weeks that is a little over a minute a week.

## Jobs, not tools

The tool bar goes. She taps a plant or a bed, and C walks over and does **the job
that plant needs most**. The job happens when C gets there, with its own animation,
and only then does the garden change.

The order, most urgent first:

1. **Harvest** a ready crop.
2. **Clear** a dead plant.
3. **Pick off slugs.**
4. **Pull weeds.**
5. **Tend**: earth up, thin out or tie in, when that is due.
6. **Cover** a bed with fleece, when frost is forecast and the bed holds tender plants;
   **uncover** it when the frost has passed.
7. **Water**, when the soil is below what the plant needs.
8. **Sow**, on an empty slot (opens the seed picker).

Before she taps, each slot shows a small icon for its next job, so she can plan her
daylight. Several taps queue: C works through them in order. A job she can't do
(nothing to do there) says so kindly instead of doing nothing; one tapped after dark
waits for the morning.

## Small needs between sowing and harvest

Every week a few small, quick problems appear, so there is always something to
fix and an instant payoff for fixing it:

- **Weeds** come up beside crops in the growing months. A weedy plant grows at half
  speed until weeded.
- **Slugs** come out after wet weeks on leafy crops (lettuce, chard, beetroot,
  courgette) and on seedlings. They nibble a little growth each week until picked
  off.
- **Thirst** (as before): a dry plant droops, and dies if left a second week.

None of these is a disaster; each is a chance to do something that visibly helps.

## Juice: every job is a small performance

Each job gets at least an animation, a sound and a visible change in the garden.

| Job | What she sees |
| --- | --- |
| Water | C tips the can, water arcs out in droplets, the soil darkens, a drooping plant straightens |
| Sow | C kneels, a puff of soil, the seed marker pops up |
| Harvest | The crop hops out in an arc into the basket, which bounces; "+5" floats up |
| Weed | C tugs, the weed flies over her shoulder |
| Slugs | C picks them off one by one into a bucket |
| Tend | A tie, a mound of earth, or a pinch, with a sparkle |
| Week end | Night falls, stars, dawn; each plant that grew pops up a stage |

## Her impact and the family

**Requests.** A few times a year a family member asks for something, in a speech
bubble and then pinned as a note: "T: Can we grow a sunflower taller than me?",
"E: Tomatoes for a salad, please." Meeting one brings a reaction (T measures himself
against the sunflower) and a scrapbook moment. Missing one costs nothing; the game
still can't be lost.

**The family reacts.** When she harvests, someone notices: T eats peas off the
plant, E carries the basket in.

**The garden comes alive.** The Garden Health meter stays, small, but it now shows
in the garden itself: the healthier the garden, the more bees, butterflies and
birds visit, and the more flowers open in the grass.

## Building it

Prove the loop before converting everything. The first build is a slice that starts
in main sowing (week 23) with the whole garden, and adds:

1. the turn-based week and its daylight;
2. jobs by tap, with the queue, the icons and C doing each job before it happens;
3. full juice for water, sow and harvest, and the week-end time-lapse;
4. weeds and slugs;
5. one request from T.

John plays it for ten minutes. If it is fun, the rest is content and polish; if not,
we change the loop before spending more on art.

All numbers here (daylight, weed and slug chances, growth penalties) live in
`content/*.json` and will be tuned by playing.
