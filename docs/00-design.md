# Pixel Garden: Irish Edition, Design Doc

A retro pixel-art gardening game set in an Irish garden. The garden changes with the seasons and the Irish climate, and family members appear as cameos. It is one play-through of about an hour, from 1 November to the sister’s birthday on 17 October.

## 1. Goals

- A cosy, nerdy simulation of an Irish back garden through one year, full of real gardening detail a gardener will recognise.
- Family members appear as recognisable pixel cameos.
- Simple feedback: good things lift the meter, bad things lower it.
- A small game that’s easy to play on a phone: one satisfying year with a clear ending, like a demo.

## 2. Non-goals

- No accounts, servers or multiplayer, and no long-term play: the game ends on 17 October, with free play as an optional extra.
- No live weather feeds. The seasons follow the game’s own calendar.
- No exact horticultural advice. The timing is believable, but the game is not a planting calendar.

## 3. Core loop

The loop is simple: plant, tend and gather. Seeds go into open beds and need watering to grow. Crops are picked when ready, flowers are cut or enjoyed when they bloom, and bulbs planted in autumn flower in spring. Twenty short story moments, including three family birthdays, carry the year.

## 4. Calendar and seasons

A game year runs from 1 November to 17 October, about an hour of play. Each game day is one week, so crops grow at believable speeds.

Seasons, loosely based on the Irish gardening year:

- **Winter:** Beds are dormant. Frost can wipe out tender seedlings, and short days slow everything down.
- **Early spring:** Seeds start indoors on windowsills. Chitting potatoes (sprouting them before planting) is the spring ritual, and the potatoes go in on St Patrick’s Day.
- **Main sowing:** Frost risk falls and most outdoor sowing begins. Tender crops go out once the frost is gone.
- **Summer:** Fast growth and the peak harvest. Watering matters, and damp weather brings blight risk.
- **Autumn:** Main crops come in. The game ends on 17 October with a birthday party in the garden.
- **Late autumn:** The game starts here, on 1 November. Garlic and tulips go in, beds are composted and covered, and leaves are raked for leaf mould.

Seasonal cues appear as the year turns, as hints rather than hard rules.

## 5. Climate model

Ireland is mild, wet, and changeable. The game reflects this with:

- **Rain:** Frequent and mild. Waterlogging can rot beds.
- **Frost:** Possible from late autumn to spring. Seedlings can be lost.
- **Wind:** Coastal gusts can knock down sunflowers and tomatoes.
- **Sun:** Lower than continental Europe, so some crops grow slower.
- **Blight:** Damp summers raise the risk on potatoes and tomatoes.
- **Weather events** are random but weighted to the season.

## 6. Plant selection

A short, flexible set of examples, grouped by season and use.

- **Potatoes:** Chitting and planting dates matter. Blight risk in damp summers.
- **Tomatoes and chillies:** Need warmth and shelter. Chillies are a hard-mode crop outdoors and do best under glass.
- **Carrots, peas, beetroot:** Hardy outdoor sowings from spring.
- **Garlic:** Planted in November, lifted in July.
- **Sunflowers:** Tall, and at risk from wind.
- **Leafy greens:** Lettuce, kale and chard. Quick wins across the seasons.
- **Herbs:** Parsley, mint and thyme. Low-key plants that suit the edges of beds.
- **Flowers:** Marigolds, cosmos, nasturtiums and sweet peas. Bright, good for pollinators, and lovely to look at.
- **Spring bulbs:** Tulips are planted in November and flower in April. Daffodils are already in the garden.
- **Early bloomers:** Snowdrops and crocus, among the first flowers of the year in late winter.

Tender crops (tomatoes, courgettes, chillies) are the high-value, high-risk tier.

## 7. Garden layout

- **Patio:** A small patio at the near end, beside the house.
- **Beds:** Soil plots along the length of the garden.
- **Greenhouse:** A small greenhouse on the side, warmer than the open beds. Good for early sowing, tender crops and seedlings before they go outside.
- **Sheds:** Two sheds fill the far end.
- **Paths:** Gravel between beds.
- **Walls:** Walls on either side of the garden.
- **Decor:** Optional touches such as a bench, a water butt or a robin.

## 8. Feedback meter

- A Garden Health meter that rises and falls with the garden’s fortunes.
- Good things lift it: a seed sprouts, a crop ripens, a harvest, a family cameo visit.
- Bad things lower it: a plant dries out, a frost or storm hits, a crop fails.
- Feedback is shown on screen with a short message, so the player knows why the meter moved.
- When the meter is high, small presents appear in the garden, such as pots of flowers on the patio, a cake on the bench or a gnome by the shed.
- The Garden Show is on 22 August, and the meter sets the rosette, from first prize to highly commended. The meter never empties and the game can’t be lost.
- No coins or shop. Seeds are free.

## 9. Family cameos

- Recognisable family cameos, drawn as pixel characters. The main character is the sister, with red hair. Her son (6) also has red hair. Her husband has dark hair and glasses. Birthdays: the son on 1 January, the husband on 18 January and the sister on 17 October. Each is a story moment, and hers is the ending.
- A neighbour’s cat drops in now and then.
- An old next-door neighbour sometimes pops his head over the wall.
- Cameos wander through the garden now and then.
- Seasonal lines, e.g. “Frost tonight, cover those seedlings!” in winter.

## 10. Visual and audio

- A title screen in the style of classic retro games, with the garden as its backdrop.
- Pixel-art look, with colours that shift through the seasons, such as fresh greens in spring and frosty blues in winter.
- Small weather touches, such as falling leaves in autumn or frost sparkle in winter.
- Flower beds in full bloom, bright in summer and bare in winter.
- Sound is part of the experience: chiptune-style music and short effects, as in classic retro games, that change with the season.

## 14. Sources for timing

Seasonal detail is loosely based on Irish gardening guidance: Irish Times and Irish Examiner month-by-month pieces, Sonairte’s Leinster sowing guide, and Charles Dowding’s sowing timeline.

## Appendix: Background references

Notes on cozy design and game feel, gathered for context. They describe what other games and writers have observed. They are not requirements for this game.

- **Cozy design:** Cozy games make players feel safe, unhurried and satisfied, built around a loop of growing, harvesting or decorating. Feedback matters, such as a sound when a plant is watered or a small animation when an item is placed. ([A Plus Games Studio, Cozy Game Design](https://aplusgamesstudio.com/blog/cozy-game-design))
- **Cozy farming:** Progress can feel calm rather than stressful, and small routines feel meaningful when the game gives them their own reward. ([G2A, Best Cozy Games With Farming](https://www.g2a.com/news/features/best-cozy-games-with-farming-planting-crops-upgrading-tools-and-decorating-a-home/))
- **Game feel:** Juice describes the small effects that make a game feel responsive. Pichlmair and Johansen’s survey covers how interactivity is intensified through it. ([Designing Game Feel: A Survey](https://arxiv.org/pdf/2011.09201))
- **Feedback layers:** One common rule of thumb is that an action with feedback from at least two of visual, audio and interface channels feels more alive. ([P11 Polish & Juice Checklist](https://cdn.jsdelivr.net/npm/gamecodex@2.0.1/docs/core/project-management/P11_polish_checklist.md))
- **Sound:** Each interaction benefits from clear, full-sounding audio. Gameplay sounds are central to sound design. ([GameAnalytics, Squeezing more juice out of your game design](https://www.gameanalytics.com/blog/squeezing-more-juice-out-of-your-game-design))
- **Visible growth:** One farming devlog describes crops moving through visible growth stages, with sound for planting, watering and harvesting. ([Flora & Familiars devlog](https://amilovescake.itch.io/flora-familiars/devlog/1624017/getting-creative-in-the-dirt-the-farming-loop-is-fully-alive))
- **Juice toolkit:** Common techniques include squash and stretch, screen shake, particles, colour flashes and small pitch variation in repeated sounds. ([itch.io, Making a game feel juicy with simple effects](https://itch.io/blog/1059831/making-a-game-feel-juicy-with-simple-effects))
- **Fit:** Juice works best when it echoes the core gameplay, so effects are chosen to suit the mood rather than applied everywhere. ([GameAnalytics](https://www.gameanalytics.com/blog/squeezing-more-juice-out-of-your-game-design))
