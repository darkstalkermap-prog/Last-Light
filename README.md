# Last Light

**Play in the browser:** https://darkstalkermap-prog.github.io/Last-Light/

A single-screen 2D roguelite where you keep a lighthouse. The brighter you burn the lamp, the more ships you guide in for coin, and the more it draws up out of the sea.

Built in **Godot 4.3** (GDScript, Compatibility renderer), from the game design document.

## Play it

1. Install [Godot 4.3](https://godotengine.org/download/archive/4.3-stable/) (standard build, no .NET needed).
2. Open the Godot project manager, choose **Import**, and pick `project.godot` in this folder.
3. Press **F5**.

Or from a terminal:

```bash
godot --path .
```

To make a standalone build, use **Project → Export** in the editor (Windows, Linux, macOS, Steam Deck and Web all work with the Compatibility renderer).

## Controls

| Action | Mouse and keyboard | Gamepad |
| --- | --- | --- |
| Aim the beam | Move the mouse | Right stick |
| Focus (narrow, hotter, thirstier) | Hold left mouse button | Hold right trigger |
| Shutter (beam off, no fuel burned) | Hold right mouse button or Space | Hold left trigger |
| Cycle light colour | Mouse wheel, or Q and E | Bumpers |
| Use fitting 1, 2, 3 | 1, 2, 3 | X, Y, B |
| Pause | Esc | Start |
| Menus | Mouse, or WASD / arrows and Enter | Left stick and A |

## The game in one minute

A run is seven nights. Each one goes **Day → Dusk → Night → Dawn**.

- **Day.** Spend 3 action points (salvage wrecks, repair cracks, press kelp oil, tend the lamp), buy oil, fittings and lenses from the supply boat, and arrange the lamp room.
- **Dusk.** Read the forecast, then lock in the wick (Dim, Steady or Blazing), the light colour and which of two shipping lanes to light.
- **Night.** 180 seconds. The beam lags behind your cursor. Hold it on a ship to fill its Bearing before it reaches a reef; hold it on a creature to drain its Nerve before it reaches the door and drinks your oil. Fuel is your health, your ammunition and your main expense. If it hits zero, the light goes out and the run is over.
- **Dawn.** One line per ship, then coin, fuel and sea glass.

Night 7 has a boss, the Eye Below. Sea glass carries between runs and rebuilds the island, which widens your options rather than adding raw power.

## What is in the build

- 8 ship types, 8 creature types and the boss, with every special rule from the document
- 8 lenses and 12 fittings, with the starting pool, unlocks through salvage and blessings, and the shop
- Wick, light colour, lane, weather (clear, fog, storm, moonless), harbor trust, cracks
- The full day, dusk, night and dawn loop, with a run you can leave and continue at the start of a day
- Island restoration (9 buildings, each visible on the island), sea glass, the logbook with letters, the bestiary and the ship registry
- Long Watch (endless), 10 stacking Tides, and the daily run with a local results board
- Accessibility: aim assist, colour-blind beam patterns, screen shake off, flicker off, toggle instead of hold
- Mouse and keyboard, and gamepad
- All art drawn in code from flat shapes, and all audio synthesised by `tools/gen_audio.py`, so the project has no third-party assets

## Project layout

```
project.godot
scenes/            main, night, beam, day, dusk and hud scenes (thin; the scripts build the nodes)
scripts/
  main.gd            state machine: Title, Day, Dusk, Night, Dawn and the menus
  run_state.gd       autoload: fuel, coin, loadout, forecast, shop, day actions, dawn tally
  meta_state.gd      autoload: sea glass, buildings, unlock pool, logbook, settings, the save file
  db.gd              autoload: loads data/, palette, island geometry, input map
  audio.gd           autoload: panned sound cues and layered loops
  night.gd           one night: fuel drain, input, weather, endings
  night_director.gd  schedules spawns from the budget, wick and weather
  beam.gd            the beam: turning, lens shapes, the light test, drawing
  ship.gd            Bearing, reefs, hull, and each ship's special rule
  creature.gd        Nerve and every creature behaviour
  boss.gd            the Eye Below
  world.gd           sky, sea, island, lighthouse, buildings, reflections
  art.gd             painters for every ship, creature and icon
  day.gd dusk.gd dawn.gd title.gd run_setup.gd island.gd logbook.gd settings.gd hud.gd ui.gd
  data/              the Resource classes
data/
  balance.tres       every balancing number in the design document
  ships/ creatures/ lenses/ fittings/   one .tres per item
audio/             generated .wav files
shaders/           water ripple and vignette
tools/
  gen_data.py        rewrites data/*.tres from the design tables
  gen_audio.py       synthesises audio/*.wav
  dev.gd             development harness (screenshots, automated playtest)
```

### Balancing

Every number from the document is in `data/balance.tres` and the per-item `.tres` files, editable in the Godot inspector. Adding a ship or creature that reuses an existing behaviour is one new `.tres` file.

### Where the build differs from the document's technical notes

- The document suggests a `PointLight2D` for the beam and an `Area2D` cone for what is lit. Because lenses split, reflect and leave afterglow, the build tests cones with angle maths and draws them as additive polygons. The rules are the same, and it behaves identically on every renderer.
- Art is painted in code instead of sprite files, so "one .tres and one sprite" becomes "one .tres and one painter in `art.gd`" for a ship that needs a new look.

### Development harness

```bash
# play a whole run with a simple automated keeper, headless
godot --headless --path . -- --dev=run --autoplay

# walk every screen and save screenshots
godot --path . -- --dev=shots --out=/some/folder
```

The save file is `user://last_light_save.json`. The harness never writes to it.

## Screenshots

![Title](docs/01_title.jpg)
![Day](docs/03_day.jpg)
![Dusk](docs/04_dusk.jpg)
![Night](docs/06_night_busy.jpg)
![The Eye Below](docs/09_boss_gaze.jpg)

## Web build

The `docs/` folder holds the Godot web export served by GitHub Pages. To refresh it, export the `Web` preset to `build/web/index.html` and copy the files into `docs/`.
