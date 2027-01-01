# Computer drivers and the main menu

January 1, 2027. Step 1 of races against computer drivers. **Trial, not in a release.** Since then cars touch and races can be run from the menu: see `docs/threads/driver-ai.md`. The figures below are from step 1, before contact.

## How a driver works

- `src/race/race_line.gd`: the line to follow on each track, and the room beside it. `tools/make_race_lines.gd` works the lines out in a few minutes and writes `data/race_lines.json`. Run it again after changing a layout.
- `src/race/computer_driver.gd`: steering, throttle, brake and reverse, sent to the same physics as the player's, with the car's own steering throw. It plans its speed from the car's grip, weight, downforce and motor, so it suits any car and setup.
- `src/race/race_car.gd`: a car with its setup, physics, lap clock and driver. A marshal turns it over after 1.4 s on its roof, as for the player, and puts it back on the line after 6 s without getting anywhere.

Skill is one number from 1 (smooth) to 0 (rough). Nobody gets a slower car or a lower speed target for it. A rough driver looks at the car less often, misjudges where to brake and turn in, and turns the wheel too far. After a spin or a roll, every driver takes it a little easier for a while.

## Alone on the track, 5 minutes

`tools/race_test.gd`, 50% sauce, one driver a level. Mean lap in seconds, then board hits a lap. The first lap is left out of the mean.

| Track, car | 1 | 0.75 | 0.5 | 0.25 | 0 |
|---|---|---|---|---|---|
| CARCAR A, M-07 | 13.56, 0.0 | 13.67, 0.7 | 13.92, 1.3 | 14.12, 0.9 | 14.70, 1.1 |
| CARCAR A, X1 (F1) | 12.42, 0.1 | 12.67, 1.4 | 13.02, 1.3 | 13.73, 1.2 | 14.79, 1.2 |
| CARCAR B, A800R | 9.82, 0.6 | 9.98, 2.0 | 10.27, 2.1 | 10.68, 2.0 | 11.17, 1.8 |
| CARCAR B, M-06 | 13.35, 0.1 | 13.47, 0.4 | 14.25, 1.4 | 14.44, 1.6 | 14.85, 1.0 |
| CARCAR C, M-05 | 13.61, 0.0 | 13.75, 0.5 | 14.73, 1.2 | 14.72, 1.0 | 15.37, 1.2 |
| CARCAR C, M-08 | 13.86, 0.0 | 13.99, 0.3 | 14.22, 0.2 | 14.77, 0.5 | 15.64, 0.5 |
| CARCAR D, TT-02SR | 8.93, 0.6 | 9.12, 1.1 | 9.61, 1.5 | 9.85, 1.1 | 10.48, 1.8 |
| CARCAR D, X4 (USGT) | 9.54, 0.3 | 10.13, 1.1 | 10.21, 1.4 | 10.62, 1.2 | 11.02, 1.3 |
| Flowing Carpet, touring FWD | 10.30, 0.0 | 10.42, 0.4 | 10.67, 0.7 | 10.96, 0.7 | 11.41, 0.6 |
| Flowing Carpet, X1 (F1) | 10.36, 0.0 | 10.53, 0.1 | 11.79, 0.3 | 12.38, 0.3 | 14.30, 0.6 |
| Flowing Asphalt, M-07 | 32.22 | 32.28 | 32.33 | 32.70 | 33.39 |
| Flowing Asphalt, Mi9 | 22.47 | 22.58 | 23.07 | 23.94 | 25.01 |
| Flowing Asphalt, X4 (USGT) | 23.94 | 24.04 | 24.23 | 24.95 | 27.21 |
| Flowing Asphalt, F104 (F1) | 25.27 | 25.47 | 26.07 | 33.22 | 36.80 |
| Dirt Lot A, XV-02 | 19.77, 0.1 | 20.10, 0.4 | 20.49, 0.7 | 21.03, 1.1 | 21.71, 1.5 |
| Dirt Lot B, TT-02 rally | 19.22, 0.0 | 19.34, 0.1 | 20.07, 0.2 | 21.07, 0.6 | 21.71, 0.5 |
| Dirt Lot C, XV-02 | 18.05, 0.0 | 18.16, 0.0 | 18.55, 0.0 | 18.84, 0.2 | 19.32, 0.1 |

- Smoother is faster, apart from ties such as the M-05 and M-06 in the middle, where a few rolls decide it. Laps vary by 0.01 to 0.34 s at the top (the 0.34 is an M-06 that rolled once) and mostly 0.2 to 1.3 s at the bottom.
- The M-05 and M-06 roll now and then; no other car did.
- No car needed a marshal to get going in these 85 runs.
- **Too slow at the bottom:** rough F1 drivers, 30 to 45% off the pace on the flowing tracks. They spin under power. Better not to offer that combination than to hide it.

## Put down anywhere

40 times on each track, facing any way, every fourth time on the roof: back up to speed and 4 m further on after 2 to 3 s typically, 14 s at worst. It took a marshal 0 to 3 times in 40.

## Five at once

One of each level, the slowest in front, 5 minutes, no contact between cars:

| Track, car | Passes | In the same place, total | Longest |
|---|---|---|---|
| CARCAR A, M-07 | 11 | 6.0 s | 0.8 s |
| CARCAR C, M-05 | 23 | 9.2 s | 0.9 s |
| CARCAR B, A800R | 24 | 11.5 s | 1.6 s |
| Flowing Carpet, X1 | 49 | 6.3 s | 0.8 s |
| Flowing Asphalt, X4 | 12 | 1.7 s | 0.7 s |
| Dirt Lot A, XV-02 | 13 | 15.2 s | 1.4 s |

They see each other, go round slower cars and stay beside each other through a corner. What is not good yet: the quickest driver loses 0.1 to 0.4 s a lap in traffic, and cars still overlap for 2 to 15 s in 5 minutes. With contact each of those would be a bump, most of all on the dirt lots and in the touring cars. The car being passed doesn't make room.

## Cost

Five cars with driving, walls and lap clocks: 2.6 to 3.0 ms a frame at 60 frames a second, on one core of the test machine, 11 ms at worst. About the same as the physics alone. On a PC that is fine. A phone may be three to five times slower, which would take most of a 16.7 ms frame: **to be measured on a real phone before step 2 settles on five cars there.** Drawing five cars was not measured.

## Main menu

`src/ui/main_menu.gd`. Practice, Race, Lap Records and Settings, with a computer driver going round behind it. Practice starts at once: everything is loaded already. Race is a page to fill in; starting one says it isn't ready. Pit Setup has a Main Menu button, which ends the practice run.

![Main menu](main-menu.jpg)
