# Wildbound

Wildbound is a standalone 2D creature-collecting RPG built in Godot 4.5. Start in Sunmeadow, recruit Wildkin, earn the regional sigils, and restore the Wildheart. The Crown Trial opens after the finale.

## Run locally

1. Use **Godot 4.5.1 or newer in the 4.x series**. The standard editor is enough.
2. In Godot's Project Manager, choose **Import** and select the root `project.godot`.
3. Open the imported project and press **F5**.

For GitHub, put the contents of this folder at the repository root. After cloning the repository, import its `project.godot` in Godot. The code and art are included in the repository. Godot generates its import cache locally.

## Controls

| Input | Action |
| --- | --- |
| WASD or arrows | Move |
| E | Bond, approach, recruit, or follow the gold route marker |
| Space | Command your active Wildkin to attack |
| Shift | Dodge |
| Q | Recover your partner's HP during combat |
| J | Open or close the Field Guide |
| 1–4 in the Field Guide | Deploy a recruited Wildkin outside battle |

The game saves your roster, active partner, discoveries, and chapter checkpoints locally. An unfinished encounter restarts when you reload. After clearing a chapter, follow the gold marker on the right side of the map.

## Project layout

- `sunmeadow.tscn` is the main scene for all regions.
- `sunmeadow.gd` controls movement, encounters, effects, and the interface.
- `actor.gd` handles sprite poses, movement animation, and hit reactions.
- `scripts/campaign.gd` defines the species, regions, chapters, and boss phases.
- `scripts/checkpoint.gd` handles local saves and recovery.
- `art/` contains the moonlit environment art and character sprites.

## Smoke test

Run from the project root after importing. Use your Godot executable name or its full path.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/campaign_smoke.gd
```

The test uses a separate save file and checks all eight chapters, encounter progression, partner deployment, and reloads. This project is a local single-player Godot build. The Roblox multiplayer systems and expanded side content have not been ported.