# M-07, M-08 and M-06 trial

December 31, 2026. On top of main 0154cb9. **No car has been changed**; these are suggested starting setups for the owner to decide on. Reasons: the owner said the M-07 "doesnt seem to want to turn", and has heard that the two cars are very closely matched with a good driver.

## Suggested

- **M-07:** front diff oil 300,000 to **10,000 cSt**.
- **M-08:** **no front anti-roll bar** (from 0.45) and front sauce **inner 1/2** (from 1/4). Springs stay yellow.
- **M-06:** no change recommended yet. See below.

The first version of this page also gave the M-08 red front springs. That is 0.2 s quicker, but at Full width it spins from 74% throttle and nothing saves it. The owner wants a forgiving M-08, so the calmer setup is now the suggestion.

## Before and after

Both on 24T, 50% sauce, flat carpet. "Floored" is the corner radius 0.25 s after full throttle from a steady 1.3 m, 3 m/s corner. "Spins" is the throttle that spins it at 60% steering.

| | M-07 before | M-07 after | M-08 before | M-08 after | M-08 with red springs |
|---|---|---|---|---|---|
| Best lap | 13.34 s | 13.43 | 14.09 | 13.66 | 13.45 |
| Held g | 1.46 | 1.42 | 1.27 | 1.34 | 1.46 |
| Push | 6.4° | 6.4 | 7.2 | 6.8 | 5.6 |
| Floored | 2.64 m | 1.84 | 1.64 | 1.47 | 1.41 |
| Spins from | never | never | never | never; 98% throttle at Full width | never; 84% at 3/4, 74% at Full |
| Rolls, steady corner, own width | never | never | never | never | never |
| Rolls, steady corner, Full width | 80% sauce | 80% | 80% | 80% | 80% |

- **Gap between them:** 5.6% before, 1.7% after. At 100% sauce it is 1.9% (13.21 and 13.46 s).
- **Behind the X4 (10.75 s):** 25% and 27%. The club shows 24%.

## M-07 diff oil

| Oil, cSt | Lap | Held g | Floored |
|---|---|---|---|
| 300,000 (now) | 13.34 s | 1.46 | 2.64 m |
| 100,000 | 13.34 | 1.45 | 2.69 |
| 30,000 | 13.37 | 1.44 | 2.54 |
| 10,000 | 13.43 | 1.42 | 1.84 |

- Only 10,000 clearly helps on power. It costs 0.7% in lap time, which is within the test's noise (about 1%).
- It doesn't cure all the push: the steady corner is unchanged. It didn't change where the car rolls either, steady or on throttle at 60% steering.
- The MG EVO and CK-M07R copy the M-07's oil, so they need their own value if they should stay at 300,000.

## Why the M-08 was slow

1. **Unfair comparison, 0.16 s:** the M-08's 14.25 s was on 20T and the M-07's 13.34 s on 24T. On 24T the M-08 does 14.09. Both cars start on 20T in the game.
2. **The test driver isn't too cautious:** letting it slide the car as much as it likes changed nothing.
3. **The car, the rest:** it ran out of front grip first. It had inherited the front-wheel-drive M-07's anti-roll bars. A stiff front bar overworks the outside front tire, which suits a front-drive car and makes a rear-drive car push.

One change at a time, 24T, inner 1/2:

| Change | Lap |
|---|---|
| Inner 1/2 only | 13.98 s |
| Front bar 0.2 | 13.82 |
| No front bar | 13.66 |
| No front bar, red front springs | 13.45 |
| No front bar, rear bar 0.6 | 13.45 |

The last two are equal. Red springs need no extra part and the sim's M-06 already uses them. Weight split, toe, camber, diff oil and centre of gravity made little difference within believable ranges.

## Against the handling guide

- **Now matches:** a front bar calms it, and at Full width a greedy throttle spins it. Front width changes held grip more than before (1.31, 1.34 and 1.38 g at 1/4, 1/2 and 3/4).
- **Still doesn't:** at the inner 1/2 and 50% sauce it still doesn't snap loose at full throttle. With no sauce working it spins from 80% throttle.

## M-06: less forgiving than the M-08?

The owner has heard that the M-06's rear motor makes it much less forgiving than the mid-motor M-08. **The sim doesn't show this, and moving weight back doesn't bring it out.**

### Weight estimate

Distances are behind the front axle, 225 mm wheelbase, 1300 g. Part masses and positions are estimates.

| Part | g | mm |
|---|---|---|
| Motor | 165 | M-06 260 (behind the rear axle), M-08 187 |
| Gearbox | 110 | M-06 232, M-08 212 |
| Battery | 280 | 122 |
| Tub, body | 165, 120 | 112 |
| Servo, ESC, receiver and wires | 55, 40, 35 | 25, 150, 100 |
| Arms and shocks, each end | 90 | 0 and 225 |
| Wheels, each end | 75 | 0 and 225 |

| | Front weight | Yaw inertia |
|---|---|---|
| M-08 | 42.5% (owners measured 42 and 43%) | 0.0105 kg m² |
| M-06 | **37.6%** | 0.0130 kg m², 24% more |

The battery position was chosen to give the M-08's measured split, so only the difference between the cars is new. In the sim that is `front_weight_bias` 0.38 and a yaw `inertia_scale` of 1.17 (from 0.42 and 1.10).

### What it does

50% sauce. The slide test is 60% steering at 5 m/s, then full throttle. "Saved" means lifting off, or steering into the slide, 0.15 s after the tail passes 20°.

| | M-06 now | M-06, new weight | M-06, new weight, no front bar, white rear springs | M-08 suggested |
|---|---|---|---|---|
| Lap | 14.18 s | 14.29 | 14.07 | 13.66 |
| Held g | 1.26 | 1.25 | 1.28 | 1.34 |
| Floored | 1.73 m | 2.00 | 1.78 | 1.47 |
| Slide, own width | 1° | 1° | 1° | 2° |
| Spins from, own width | never | never | never | never |
| Spins from, Full width | never (16° slide) | never (27°) | 88 to 90% throttle | 98% |
| Saved by lifting, Full | no slide | yes | yes | yes |
| Saved by steering, Full | no slide | yes | yes | no at full throttle |
| Rolls, steady, Full | 60% sauce | 60% | 60% | 80% |

- **Only partly right:** with the new weight and softer front, the M-06 lets go a little earlier than the M-08 at Full width. But it is *easier* to catch.
- **Why:** more weight on the driven wheels gives more drive and lightens the front, so the car pushes wide first. The front tires give up before the rear can swing.
- **Lifting, flicks and steering thrown on at 6 and 8.5 m/s:** both cars stay under 4° of slide, and more yaw inertia changes nothing. Braking while turning spins both. One exception: at Full width with an even larger yaw inertia (1.39), a flick rolled the M-06.
- **What it would take:** the balance of front to rear tire grip on the Minis, the same open question as the M-05 swapping ends (`docs/physics-check.md`). Forcing it with an odd weight figure would hide that.
- A rear bar at 0.6 with no front bar and today's weight makes the M-06 quicker (13.43 s), but no less forgiving.

## Guesses

Bar settings, spring choice and the M-08's centre of gravity are guesses; none comes from a Tamiya setup sheet. The 10,000 oil is from the guide, which lists no sources; the spec document gives 100,000 as an owner's figure. Nobody has driven these.
