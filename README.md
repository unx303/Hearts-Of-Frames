# Hearts of Frames V

A performance mod for Hearts of Iron IV 1.20. It cuts simulation, map drawing and stutter costs without
changing combat or economy numbers. The AI does re-plan less often and builds slightly smaller late-game armies. Full list of values: [docs/CHANGES.md](docs/CHANGES.md).

## Install

Close the game and launcher, then run from this folder in PowerShell:

    powershell -ExecutionPolicy Bypass -File .\tools\HOF-Setup.ps1 -Install

Enable **Hearts of Frames V** in your playset. Order does not matter, because the file sorts itself last.

Strongly recommended: HOI4 has a hidden 75 FPS cap (`max_refresh_rate=75` in `settings.txt`) that no mod can change. This removes it and also sets vsync, anti-aliasing, resolution and refresh rate. Your old settings are backed up, and `-Restore` brings them back.

    powershell -ExecutionPolicy Bypass -File .\tools\HOF-Setup.ps1 -Settings -Resolution 2560x1440 -RefreshRate 240

For the highest frame rate, add `-MaxFps` to that command. The map gets plainer: no trees, city sprawl, weather, bloom or shadows.

## Tune

Open the `.lua` file in `hearts_of_frames/common/defines`. The settings are at the top:

| Setting | Default | What it does |
| --- | --- | --- |
| `AI_LEVEL` | 3 | How often the AI re-thinks economy, research, designs and supply. |
| `COMBAT_AI_LEVEL` | 2 | How often the AI re-thinks battles. Higher makes it fight worse. |
| `MAP_LEVEL` | 3 | What the map draws, and from how far away. |
| `LOG_LEVEL` | 3 | How much old combat history is kept. |
| `AI_DIVISION_CAP` | 300 | Most divisions one AI country plans for. Vanilla is 500. 0 leaves it alone. |
| `SPEED_2_SECONDS` | 0.2 | Seconds per game hour on speed 2. Vanilla is 0.5. 0 leaves it alone. |
| `SPEED_3_SECONDS` | 0.07 | The same for speed 3. Vanilla is 0.2. Use this gear for smooth fast play in heavy mods. |
| `SPEED_4_SECONDS` | 0.03 | The same for speed 4. Vanilla is 0.1. High frame rate gear for the war years. |
| `SPEED_5_SECONDS` | 0.016 | Caps speed 5, so the engine can draw more than one frame per game hour. Tested in vanilla 1937: 81 to 85 FPS became 160 to 200, at about 70% of the pace. 0 makes it uncapped again, as in vanilla. |
| `SUPPLY_CUTOFF` | 0 | Off. Supply weaker than this counts as none. 0.2 showed no measurable gain in testing. |
| `RESPECT_AI_MODS` | true | Keeps AI values that another mod made sharper than vanilla. |
| `FAST_PEACE` | false | Quicker AI turns in huge peace conferences, but simpler AI choices. Matters for Kaiserreich. |

Levels run from 0 (off) through 1 (light) and 2 (balanced) to 3 (maximum).

## Good to know

- Built to work with any mod: it only changes a value when that makes it cheaper, keeps the tuning of AI mods, and skips anything missing or broken.
- Safe to add to or remove from a running save.
- It changes the checksum. Ironman achievements will not work, and everyone in multiplayer needs the same copy, with the same settings at the top.

## Get past one frame per hour

On an uncapped speed the engine draws one frame per simulated hour, so plainer graphics barely help. Capping the speed leaves time for extra frames:

- Speed 5 suits peacetime and the early war.
- Drop to speed 4, then 3, as each hour takes longer to simulate. Use speed 3 in Millennium Dawn.
- Do not use the undocumented `-render_thread` launch option. The game crashed twice in one evening with it on, both times in the same background-thread code (1.20.2).

## Measure

`tools/HOF-Bench.ps1` reads the game's log and reports days per second plus the weekly and monthly freezes.
Run it after quitting and before starting the game again, because the game wipes the log.

Baseline without the mod (Millennium Dawn, 2000 to 2003): 1.06 days per second, 0.31 s weekly freeze, 0.92 s monthly freeze.

## After a game patch

    pip install lupa
    python tests/validate_defines.py --game "<HOI4 folder>" --workshop "<workshop>/content/394360"
