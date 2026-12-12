# Wildbound

Wildbound is a 2D creature-collecting RPG for Godot 4.5. Follow tracks through the wilderness, recruit Wildkin, and battle across eight story chapters, including the Crown Trial.

## Run or import from GitHub

1. Open Godot 4.5.1 or newer in the 4.x series.
2. In the Project Manager, choose **Import** and select **project.godot**.
3. Press **F5** to play.

To publish the source on GitHub, put the contents of this folder at the repository root. Clone or download the repository and import its project file on each computer. The art, sound, and scripts are included. Godot builds its import cache locally.

## Campaign controls

| Input | Action |
| --- | --- |
| WASD or arrows | Move |
| E | Read tracks, investigate a den, recruit, interact, or use a marked exit |
| Space | Command your deployed Wildkin to attack |
| Shift | Dodge |
| Q | Recover your companion during battle |
| V | Retreat from battle |
| C | Open the Moonwell Sanctuary to view, deploy, or evolve recruited Wildkin |
| J | Open the Field Guide |
| M | Revisit previously discovered regions using the Atlas |
| N | Open Two-Player Hunt |

Follow the tracks to unlock a story arena. Move near a den to discover it and take on a wild encounter. Some dens have rotating encounter pools when a trail is loaded. Weaken a recruitable Wildkin, approach it, then press **E** when prompted. In battle, use cover to block pulses, heal once at the spring, and activate the damage rune to open an attack window.

Twenty entries populate the Field Guide, including foes. Six companions unlock evolutions after three victories as your deployed partner. The sanctuary lets you deploy either form after evolution. Chapter checkpoints, tracks, roster order, bond, and active partner save locally.

## Two-Player Hunt

Open the hunt with **N** outside a battle or menu. One player selects **Host**. The second player enters the host's IP and chooses **Join**. Use 127.0.0.1 for two copies on the same computer, or the host's local IP on the same network. The game uses UDP port 27640 by default. A direct connection across the internet requires the host to be reachable on that port.

Your current campaign companion follows you into the hunt. Use **WASD** or the arrows to move, **Space** to order your companion to attack, and **E** to activate the shared ward. The host can reset a completed hunt with **R**. The hunt is a separate encounter with its own session state. Campaign saves are single-player and the game has no matchmaking service.

## Project layout

| Path | Contents |
| --- | --- |
| `sunmeadow.tscn` | Campaign entry scene |
| `sunmeadow.gd` and `scripts/expedition.gd` | Campaign, trails, combat, sanctuary, and HUD |
| `scripts/campaign.gd` and `scripts/wilderness.gd` | Chapters, encounters, species, and evolutions |
| `actor.gd` | Sprite poses, movement, and hit animation |
| `coop.tscn` and `scripts/coop.gd` | Two-player hunt and ENet networking |
| `art/` | Paintings, sprites, and synthesized foley and ambience |

## Smoke tests

Use your Godot executable name or full path, from the repository root.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/campaign_smoke.gd
```

Run these in separate terminals to verify that the host registers a guest attack.

```sh
godot --headless --path . --script res://tests/coop_smoke.gd -- host 28792
godot --headless --path . --script res://tests/coop_smoke.gd -- client 28792
```