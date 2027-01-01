# Car data guide

What the car numbers are based on, how the cars should behave, and how to check a change. For anyone editing chassis, motors, tires, classes or bodies.

## Where things live

| What | File |
|---|---|
| Chassis specs, gearing, default setups | `data/chassis_presets.json` |
| Touring and formula kits | `data/chassis_touring.json`, `data/chassis_formula.json`, `data/chassis_rally.json`. Each kit names a `base` preset and lists only what differs. The newer Minis do the same with the M-05, M-06 or M-07 |
| Motors / tires | `data/motor_presets.json`, `data/tire_presets.json` |
| Class rules | `data/race_classes.json` (`banned_bodies`, `max_pinion`, `min_weight_g`, optional `min_ride_height_mm`, default 4, optional `body_kinds`, and optional `car_setups` for starting a car differently in one class, such as `"car_setups": {"x4": {"default_front_spring": "white"}}`). Open allows 800 g and 3 mm. `max_pinion` is for Tamiya gears; a chassis with `fixed_gears` (the MG EVO's 28/80) is exempt |
| Loading, saving and enforcing setups | `src/physics/chassis_config.gd` |
| Setup sheet | `src/ui/setup_sheet_ui.gd` |
| Bodies | `src/car/body_catalog.gd` (compact form) and `body_specs.gd` (full form). The format is explained at the top of each. Touring and GT shells are in `touring_bodies.gd`, rally bodies in `rally_bodies.gd`, open-wheel cars in `formula_body.gd` (wings) and `tools/car_bake/formula.py` (hulls). After changing a shape, bake it again with `tools/car_bake` |

Saved setups must keep loading: keep existing ids, and give new fields a default. When removing a car, add its nearest relative to `REPLACED_CHASSIS` in `chassis_config.gd`; without one, its setups load as the class's first car with default settings.

## How the M-chassis cars should behave

From the owner's experience at the club. This matters more than any single number.

- The M-07 is much more drivable. The M-05 is harder to set up, slips more and traction rolls more.
- The owner's M-05 either pushed a lot in corners or rolled. When the sauce worked well it rolled; when it didn't, it slid.
- Everyone glues sidewalls and typically uses sauce, so glue is on by default and sauce starts at 50%.
- The M-07, MG EVO and CK-M07R start with 10,000 cSt front diff oil, from a handling guide the owner supplied (it lists no sources). The M-08 starts with no front anti-roll bar, which is a judgement. Reasons and results: `docs/m07-m08-trial.md`. **M-07 and M-08 figures below are from before this.**
- The front tires are sauced over part of their width, from the inside edge. Starting widths come from the owner's ranges (`docs/sauce-width-cars.md`): M-05, M-06, M-07 and M-08 1/2, AWD touring and Formula 1 3/4. The owner thinks their M-05 rolled with the full width sauced. **Figures below without a width were measured at full width.**
- Published reports on M-05 against M-07 lap times are split, so the M-05 is not slowed artificially. It should be harder to drive, not simply slower.

**Touring, USGT and Formula 1** should not traction roll in normal hard driving. In the owner's words: "Traction roll should be a thing on the m chassis, but doesn't seem as common on the others." At the limit they should mostly push or slide; rolling should be rare, not impossible.

How the classes compare, also in the owner's words: "I think the reputation is that the m chassis are challenging because they're less sorted, with the m05 and m06 being far more likely to roll. The touring cars are fast but much more stable with much more grip. Due in no small part to the AWD. The F1 cars are twitchy and hard to drive, in spite of being fast. They're grippy but easy to spin."

The owner doesn't think anyone really runs the TT-02 in Touring Stock and wouldn't be surprised if it rolled more, so it isn't tuned to stop that.

Checked in the sim in December 2026, in a steady corner at 5 m/s:

| Car | Rolls from | Throttle floored mid-corner, 50% sauce |
|---|---|---|
| M-05, 20T | 60% sauce, 1.52 g | Holds, 7 degree slide |
| M-06, 20T | 60% sauce, 1.49 g | Spins |
| M-07, 24T | 80% sauce, 1.60 g | Holds, 2 degree slide |
| M-08, 24T | 80% sauce, 1.55 g | 12 degree slide; spins from 60% sauce |
| X4 | Doesn't roll | Holds, 5 degree slide |
| X4 with rear drive only (a test, not a real car) | Doesn't roll | Spins |
| F1 X1 | Doesn't roll | Spins |

So the order was right, but the M-05 and M-06 were only somewhat more likely to roll than the M-07 and M-08, not "far more". That changed in version 2.2: `docs/m05-m06-roll.md`. **M-05 and M-06 figures on this page are from before it**, unless they say otherwise. No car spun or rolled on lifting off the throttle.

## Where the numbers come from

| Number | Value | Basis |
|---|---|---|
| M-chassis track width | 138 mm | Tamiya's published tread. The 165 mm figure is overall width; using it as track width made the cars impossible to roll. |
| M-05 front weight | 57% | Owner builds at 55, 57 and 58% |
| M-07 front weight | 55% | An owner's estimate. One owner is reported to have measured both the M-05 and the M-07 at about 55:45 |
| M-06 front weight | 42% | **Estimate.** The only figure found was 31% on a modified long car |
| Centre of gravity, M-07 | 26 mm | **Estimate** from part placement. **Fits a measurement:** the owner's M-07 is 163 mm across the outside of the rear tires and balances at about 71°, so its weight sits about 28 mm up (25 to 33). The sim's is 27 mm with tires and ride height |
| Centre of gravity, M-05 / M-06 | 32 / 31 mm | **Judgement**, set together with the tire fold so that they can traction roll as the owner describes. Version 2.2 used 36 / 35 mm. See `docs/tire-combo.md` |
| M-06 gearing | 5.8:1 on 20T | Tamiya |
| M-08 | 42% front, 5.776:1 on 20T | Owners on rctech.net measured 43/57 and 42/58. Ratio published for the M-08R. Centre of gravity **assumed** the same as the M-07. Pinions 17T to 24T: Tamiya is reported to list eight ratios |
| MG EVO | 2:1 internal, 5.71:1 with 28/80 | 3Racing and the club rules. The rest is **assumed** the same as the M-07; a reviewer found it on par. Reported from the kit, not used yet: front and rear anti-roll bars of 1.1 and 1.2 mm (which end is which is unknown) and 500,000 cSt diff oil |
| Yeah Racing CK-M07R | 210, 225 or 239 mm | Shop listings. The carbon kit with a sealed gear diff; the CK-M07S is nylon, without the diff. The rest is the M-07's, so it drives identically at the same wheelbase |
| 21.5T motor | 2050 Kv at 7.8 V | Hobbywing's fixed-timing 21.5T, 115 W |
| 2200Kv 18R motor | 2200 Kv, about 5% more torque | Kv from the class rule; torque **estimated** from a similar 130 W motor |
| Touring and USGT tire grip and sidewall tuck | 1.84 and 1.44; 0.24 and 0.45 | **Judgement** from the trial in `grip-trial.md`: an X4 holds about 2.1 g. No measurement found |
| Sauce | up to +19% grip | **Estimate**, set to match the behaviour above |
| `fwd_tc` chassis, 17.5T, silver can, tire curves, springs | | **Never checked** against a source. The 17 mm centre of gravity on `fwd_tc` looks too low |

| Touring kit gearing | | Spur and internal ratio from sodialed.com, or the maker, where the kit's `notes` give them. The notes say which are **assumed** |
| Touring kit setups | | Reported kit or manual oils: shocks on the A800R (400 front, 500 rear), X4 (350) and MTC3 (400); 5,000 cSt rear diff on the A800R and Mi9. The other kits use shared defaults |
| BD12 | 450 cSt shock oil | Reported kit oil, front and rear |
| TT-02 Type-SR | front diff locked, no anti-roll bars | Reported kit parts. The kit gears are 70T with a published range of 11.38 to 7.28:1; the sim's 90T conversion reaches 4.68:1. A shop is reported to say 3.43:1 fits with Tamiya's High Speed gear set, not yet checked. The 251 mm wheelbase option is **unconfirmed** |
| F104 Pro II | 104T spur | Tamiya's listing, seen in a search summary. The kit's 25T pinion gives 4.16:1; the sim picks a taller one to suit the 25.5T motor |
| X1 | 80T spur | Reported. A parts list also shows an 88T |
| MTC3 | 90T spur | Reported as the largest it takes. The 1.9:1 internal ratio is still **assumed** |
| Touring and formula wheelbase and width | | Published for the Tamiyas, Xray X1 (2024 kit) and Icon 2. Other touring kits use the standard 257 x 187 mm; other formula kits are **estimates** unless noted |
| Touring and formula weight balance, centre of gravity, inertia, suspension | | **Estimates.** Similar kits therefore drive almost alike |
| 25.5T motor | 1600 Kv at 7.8 V | Hobbywing fixed-timing 25.5T; torque **estimated** |
| Starting gear ratios | 3.65 for 21.5T touring, 2.4 for 25.5T F1 | Published starting points (sodialed.com, Reedy) |
| USGT and F1 tire grip, body downforce | | **Estimates** |

- No source was found for centre of gravity, spring rates, steering angle or roll centres on any Mini.
- Reported, not used by the sim: the M-07 is 332 mm long and the M-08 319 mm, and one M-08 owner needed about 113 g of ballast to reach 1200 g.
- Reported for touring cars, not used by the sim: an owner's MTC3 weighed about 1260 to 1270 g before ballast, with a 17.5T. Mugen suggests 48.5 to 51.5% front weight, 5.0 to 5.5 mm ride height, 1 to 2° camber, 1 to 1.5° front toe-out and 2 to 4° rear toe-in, and says its 1.5 mm chassis sits the centre of gravity 0.5 mm lower than a 2.0 mm aluminium one. The Mi9's kit bars are 1.3 mm front and 1.2 mm rear, with 60 and 59 mm lower arms. Xray and Schumacher rate springs on their own "C" scale, so those can't be converted.
- "Reported" means the figure came from the owner's research document (December 2026) and the original page has not been opened here.
- The owner once measured a car close to 50-50 front to rear; which car isn't known. The Front Weight slider covers it.
- Bodies affect handling through the wheelbase they fit and the drag and downforce of their kind (`BODY_AERO`). Individual shapes and weights are not modelled.
- 4WD cars turn both axles at the same average speed, each with its own diff or spool. Formula cars have a rigid rear axle and brake with the rear wheels only, so their ESC brake strength starts at 40%; at 50% they spin when braking in a turn.
- Body wheelbases come from the owner's list, except NSU TT and Fiat Abarth 1000 TCR, which shop and Tamiya listings put at 239 mm. The Abarth is sold on an MB-01 chassis, so it is less certain.
- Body shapes are from general knowledge of the real cars, not drawings. The Porsche 911, Citroën DS and 2CV are the loosest likenesses.

## CARCAR rules

| Class | Motor | Min. weight | Min. ride height | Other |
|---|---|---|---|---|
| Vintage Mini | 2200 Kv (Blue Orca / Orange Leopard), blinky | 1200 g | | M-03, M-04, M-05, M-06, 3Racing MG EVO, Yeah Racing M-07 conversion. Max 20T pinion |
| Modern Mini | 21.5T fixed timing, blinky | 1200 g | | M-07, M-08, 3Racing MG EVO, Yeah Racing M-07 conversion. Max 24T pinion |
| Touring Stock | 21.5T blinky | 1300 g | 5 mm | Rubber tires |
| Touring Modified | No limit, boost and turbo allowed | 1300 g | 5 mm | Rubber tires |
| Touring Front Wheel Drive | 21.5T blinky | 1200 g | 5 mm | USGT tires, scale hatchback front-drive bodies only |
| Scale Spec Grand Touring | 21.5T blinky | 1350 g | 5 mm | USGT tires, scale bodies only |
| Formula 1 | 25.5T blinky | 1050 g | 4 mm | |
| 1/12 Stock | 13.5T blinky | 730 g | 3 mm | Purple/blue stripe tires |
| 1/12 Modified | No limit, blinky | 730 g | 3 mm | |

The owner confirmed 1300 g for Touring Stock and 1350 g for Scale Spec GT in December 2026. Touring Modified uses the 1300 g in the rules the owner pasted.

Both Mini classes: open 55 or 60 series M-chassis tires, any body except touring cars, Tamiya gear sets only (no speed gears; 28/80 for the MG EVO), an idler-gear transmission (no direct drive), and 8.4 V maximum. The track is 84 x 36 ft of black CRC carpet.

**Left out on purpose:** the M-03 and M-04 are legal in Vintage, but the owner says the M-05 and M-06 are the oldest cars anyone runs, and little data exists for them. Both were built and then removed, so their data is in the git history (5792093). Setups saved with them load as the M-05 and M-06. Every other chassis the Mini rules list is in the sim. Touring Modified and 1/12 are out of scope: the owner wants Touring Stock, USGT, M-chassis and Formula 1. Touring Modified was built and then removed, so its class and motors are in the git history.

**Kits removed in December 2026:** 21 touring and 8 formula kits, at the owner's request, leaving the cars there is good data for plus the generic front-wheel-drive touring car. Most of the others were built on estimates and drove almost alike. Their data is in the git history (056b462).

| Removed | Saved setups load as |
|---|---|
| Awesomatix A800MMX | A800R |
| Mugen MTC2R | MTC3 |
| Schumacher Mi8 | Mi9 |
| Yokomo BD11, MS1.0, RS1.0 | BD12 |
| Xray T4 '21; RC Maker SP1, SP2; Xpress XQ11, XQ10, XQ3S, XQ2S; 3Racing Cero Ultra, Cero Sport, S64; Associated TC8, TC7.2; Tamiya TRF421, TRF420X, TA08 | X4 |
| Tamiya TRF103 | F104 Pro II |
| Awesomatix A12F; Exotek F1 Ultra, F1 Ultra CW; Roche Rapide Evo3, Evo2; Yokomo YR-10F, RS F1 | X1 |

A loaded setup gets the pinion nearest its old overall gearing, because the spurs and internal ratios differ (`REPLACED_CHASSIS` in `chassis_config.gd`).

## Rally cars

Two shaft-drive 4WD Tamiyas for dirt, in a class of our own: CARCAR has no rally class. The figures come from search summaries of the pages named; the pages themselves could not be opened from here.

| Number | Value | Basis |
|---|---|---|
| XV-02 Pro size | 257 mm wheelbase, 180 mm wide, 368 mm long | Tamiya. The sim uses 184 mm over the tires, an **estimate** |
| XV-02 Pro gearing | 70T spur, 2.6:1 internal, 19T kit pinion = 9.58:1 | Tamiya and sodialed.com. Tamiya lists 10.71 to 6.28:1 |
| XV-02 Pro diffs | gear diff at each end | Reported kit parts. Oil (5,000 front, 3,000 rear) is an **estimate**: RC Car Action found light oil a good start on loose gravel |
| TT-02 Rally gearing | 9.58:1, taken as the same 70T, 2.6:1 and 19T | Tamiya's Impreza Monte-Carlo '99 listing gives the 9.58:1 |
| Front weight | XV-02 53%, TT-02 49% | **Estimates.** The XV-02's motor sits ahead of the middle |
| Weight, centre of gravity, ride height (13 mm), droop (9 mm), track width, springs, oils, steering | | **Estimates.** The TT-02 is set softer, taller, looser and with a lighter front bar |
| Starting gear ratio | 7.3 for 21.5T, 8.3 silver can, 8.7 for 17.5T | **Judgement**: about 23 to 28 km/h |
| Rally block tire | 66 x 26 mm | Tamiya's fits 26 mm touring wheels. A 1.9 inch soft rally tire is listed at 70 mm; 66 is an **estimate**, and so are grip and curve |

The user chose the 2002 WRX STI, Stratos and RS200 bodies. The RS200 is the Mini body at touring size. The Stratos wheelbase (2180 mm for real) is stretched to fit.

The tire is marked `no_prep`, so it is never sauced or glued and the setup sheet hides those rows. On loose dirt only its `loose_grip` (1.45) counts, with the curve coming from the surface. The value is **judgement**: the owner drove it at 1.1 and found it "pretty slippery and spinny".

How the two cars behave on the sim's loose dirt, with a rough test driver who gives no counter-steer:

| At 5 m/s, then at 7 m/s | Trial 1 (grip 1.1) XV-02 | XV-02 now | TT-02 now |
|---|---|---|---|
| Throttle that spins it at full lock | 50%, 20% | none, 90% | none, 90% |
| Largest slide, half lock and full throttle | 45°, 71° | 20°, 29° | 21°, 31° |
| Lift in mid-corner at 60% lock (5.5 and 7 m/s) | 52°, 82° | 23°, 36° | 25°, 38° |

The extra grip did most of this. Steering lock (25 degrees), rear toe-in and the front bars did the rest. The longer travel and thicker oil let the cars land a 6 cm drop without touching the chassis down. All are **estimates**.

On asphalt the tire uses `grip_multiplier` (1.35, an **estimate**). A car then corners about 20% harder than on dirt but less hard than on touring slicks, and it slides about 15 degrees at half lock and full throttle where slicks slide 4. The value is a compromise for tracks that mix the two: at 1.0 the car spun with its front wheels on dirt and its rears on asphalt, and at 1.5 it spun the other way round.

## Checking a change

    godot --headless --path . --import      # once, and after adding a class_name script
    godot --headless --path . -s tools/lap_test.gd -- class=vintage_mini chassis=m05 pinion=20 sauce=1 speed=1.15
    godot --path . --resolution 480x290 -s tools/body_sheet.gd -- out=bodies.png chassis=m05

    godot --headless --path . -s tools/spin_test.gd -- class=formula1 chassis=x1 steer=0.6 speed=5 throttle=1.0

Godot 4.3. The body sheet needs a display or `xvfb-run`. Runs are repeatable: the same data gives the same lap.

Reference at normal pace (sauce 50%, `speed=1.0`), all clean:

| Car | Lap |
|---|---|
| M-07, 24T, Modern | 15.79 s |
| M-07, 20T, Modern | 15.99 s |
| M-05, 20T, Vintage | 15.87 s |
| FWD touring, 26T | 15.61 s |
| Touring Stock, X4 | 15.60 s |
| USGT, X4 | 15.63 s |
| Formula 1, X1 | 14.21 s |
| M-06, 20T, Vintage, `speed=0.9` | 17.63 s |
| M-08, 24T, Modern | 15.82 s |
| MG EVO, 28/80, Modern / Vintage (`line=20t`) | 15.98 / 15.90 s |
| Yeah Racing conversion, 24T Modern / 20T Vintage | 15.79 / 15.90 s |

The driver is tuned for front-wheel drive. The rear-drive Minis lap cleanly at normal pace but hit the walls at `speed=1.15` with 0% or 50% sauce (M-08 and M-06), so don't judge them by pushed runs.

Here the driver follows planned speeds, so these laps show the cars are drivable, not which class is quicker. At `speed=1.15`: Touring Stock (X4) 13.58 s, USGT (X4) 13.62 s, FWD touring (26T) 13.57 s. The 22T FWD car brushes a wall at 1.1 and 1.15; it laps cleanly in `pace_test.gd`. The Mi9 brushes the same slow hairpin once at 1.0. In both, the driver cuts 13 to 15 cm inside its line there; the car isn't sliding. The formula car overshoots the planned speeds on the straights.

All the touring and formula kits lap cleanly with their default setups. At normal pace the six touring kits run 15.55 to 15.72 s in Touring Stock and the three formula kits 14.20 to 14.21 s. Pushed, touring at `speed=1.15` runs 13.54 to 13.76 s. The formula cars get stuck on a wall at `speed=1.1`, so judge them by `pace_test.gd`. The scripted driver hides most small differences between kits, so these runs catch bad data but don't rank the cars.

Each Mini's own quickest clean lap (`tools/pace_test.gd`, sauce 50%), before any tuning to the club's results in `docs/club-lap-times.md`:

| Modern | Lap | Vintage | Lap |
|---|---|---|---|
| M-07, 24T | 13.08 s | MG EVO, 28/80 | 13.12 s |
| Yeah Racing conversion, 24T | 13.08 s | Yeah Racing conversion, 20T | 13.13 s |
| MG EVO, 28/80 | 13.24 s | M-05, 20T | 13.24 s |
| M-08, 24T | 13.66 s | M-06, 20T | 13.77 s |
| M-08, 22T | 13.74 s | | |
| M-08, 20T | 13.86 s | | |

The rear-drive cars are 4 to 5% slower than the quickest front-drive car in their class. Whether that is true at the club isn't known.

Reference when pushed. These lap times only compare one setup with another; the behaviour is what to keep:

| Sauce | `speed` | M-05, 20T | M-07, 24T |
|---|---|---|---|
| 0% | 1.15 | 14.44 s, clean | 14.41 s, clean |
| 0% | 1.4 | pushes 1.7 m wide, never rolls | pushes 1.9 m wide, never rolls |
| 50% | 1.15 | 14.11 s, lifts onto two wheels | 13.99 s, stays flat |
| 100% | 1.15 | **rolls** | 13.87 s, briefly on two wheels |
| 100% | 1.22 | **rolls** | **rolls** |

The MG EVO and the Yeah Racing conversion behave like the M-07. The M-08 rolls only where the M-07 does.

Opening the throttle in a steady 5 m/s corner (`tools/spin_test.gd`, 60% steering, sauce 50%), largest slide angle:

| Car | 40% | 60% | 80% | 100% throttle |
|---|---|---|---|---|
| Touring Stock, X4 | 3° | 3° | 3° | 3° |
| Formula 1, X1 | 1° | 2° | 2° | **spins** |
| Vintage Mini, M-06 | 3° | 9° | 17° | **spins** |
| Modern Mini, M-08, 20T | 1° | 1° | 1° | 2° |

Losing grip there is expected with that power, or with only the rear wheels driven: drive and cornering force together pass the grip limit, the wheels spin up and side grip goes. The sudden step from almost no slide to a full spin is not a solver error (time steps ten times finer give the same angles within 1°). How sharply real tires let go on this carpet has not been measured, so treat that step as **unverified**.
