# Wildbound | First Bonds

Mira wakes to a silent valley. Choose a companion in Havenwood, then restore the Wildheart by befriending at least one Wildkin from each of five habitats. You can continue exploring after the story ends.

## Play

- Windows x64 — Extract the complete ZIP. Run FirstBonds.exe with FirstBonds.pck beside it. This is an unsigned development build.
- Godot 4.7.2 — Extract into a new folder, import project.godot, wait for the first import and press F5. No add-ons are required.
- Browser — Use a desktop keyboard, mouse and WebGL 2. Click the game to recapture the mouse and press Esc to release it. Saves are local to the browser. Use the native version for two-player mode.

## A first expedition

Press E to advance Mira’s story. Press 1 to 4 to highlight Mosskit, Cindlet, Bubbryn or Pebblit. Press E to confirm. You can also click a card and the confirmation button. The other three companions can all be found in the wild.

Follow the violet mushrooms north from Havenwood. Approach Shroomble and press E. Give your partner a command, watch both turns, then choose again. At or below 30% health, a wild creature will listen to Heartcall. Press E to bond. It joins your team immediately. Open T, select the companion and press E to deploy it.

| Explore | Action |
| --- | --- |
| WASD, Shift | Move, hold Shift to run |
| Mouse, left or right arrow | Turn the camera |
| H | Greet your companion |
| E | Challenge a nearby Wildkin, continue the story or dismiss the result |
| T | View your team. Click a partner, or use arrows and E |
| M | Track a species by clicking its name or map marker. The gold ring on the radar points to it |
| 1–5 on the map | Travel to a camp you have visited. Locked destinations point you toward that region |
| F2 | Open the earlier 2D campaign. Relaunch the game to return to the valley |

| Command | Action |
| --- | --- |
| 1 or Space | Pounce |
| 2 or F | Signature move. Use a different command to recharge |
| 3 or Q | Shelter. Recover 26 HP and block the reply |
| E or 4 | Heartcall. Guaranteed once an unowned species is calm |
| T | Switch to any conscious partner. Health is tracked individually |
| R | Withdraw between turns |

All partners recover after a battle. Capturing a new Wildkin or winning practice with a species already on your team raises the active partner by one level, up to level 20. Each new level adds 3 health and 1 base power. A full team knockout sends you back to Havenwood with your collection intact.

## Field notes

| Habitat | Element | Wildkin | Strong against |
| --- | --- | --- | --- |
| Sunmeadow | Grove | Shroomble, Mosskit, Thistleskip, Lantern Moth | Stone |
| Emberfall | Ember | Cindlet, Ashwing, Coalhorn, Sunplume | Grove |
| Silverstream | Tide | Bubbryn, Brookwhisk, Ripplefin, Reedwing | Ember |
| Stone Hollow | Stone | Pebblit, Crystmole, Stoneback, Cliffowl | Frost |
| Frostveil | Frost | Rimehorn, Snowdrop, Glintwing, Driftpaw | Tide |

The single-player 3D valley covers 130 by 105 world units before terrain and obstacles. The older Sunmeadow clearing measured 21 by 44. The map lists each species, habitat and signature move. A plus sign marks a bond. Your starter counts toward the five voices.

## Project notes

The main scene is grove/scene.tscn. See grove/atlas.gd for the roster and balance data, kin.gd and mushroom.gd for creature rigs, wood.gd for terrain and collision, play.gd for exploration and saving, duel.gd for turns and hud.gd for the interface. A fresh profile opens Mira’s story. The file user://first-bonds-v1.json autosaves your choice, collection, levels and location. The game also keeps the preceding save. Desktop and web saves are separate.

The 2D campaign and co-op hunt use the existing systems and their own progression. The ten overlapping species transfer from 3D to the campaign on victory or F2. The other ten, their levels and the five-voice quest stay in 3D. Bonding with Shroomble clears the 2D opening. This build uses the Windwake project based on GitHub Cinematic Edition 18469f4. It excludes unpublished Living Trails changes.

To run the valley test after importing the project, run the following from the project root.

```sh
godot --headless --fixed-fps 24 --script res://tests/grove_smoke.gd
```

## 2D campaign

Hold Ctrl while moving to walk in this mode. Release it to run. In the campaign the Wildkin attacks on your command.

## Campaign controls

| Input | Action |
| --- | --- |
| WASD or arrows | Move |
| E | Read tracks, investigate a den, recruit, interact, or use a marked exit |
| Space | Command your deployed Wildkin to attack |
| F | Use your deployed Wildkin’s signature move |
| Shift | Dodge |
| Q | Recover your companion during battle |
| V | Retreat from battle |
| C | Open the Moonwell Sanctuary to view, deploy, or evolve recruited Wildkin |
| J | Open the Field Guide to browse species, compare powers, and deploy bonded companions |
| T | Replay discovered story pages and expedition notes |
| E / Enter | Advance dialogue |
| M | Revisit previously discovered regions using the Atlas |
| N | Open Two-Player Hunt |

Explore each region on foot. The camera follows you past swaying trees, flowing water, and roaming Wildkin. Trees and rocks have solid bases. Use the lantern bridge to cross the river. Follow the tracks to unlock a story arena. Move near a den to discover it and take on a wild encounter. Some dens have rotating encounter pools when a trail is loaded. Weaken a recruitable Wildkin, approach it, then press **E** when prompted. In battle, use cover to block pulses, heal once at the spring, and activate the damage rune to open an attack window.

Every companion has a named signature move. Cindlet’s **Embertrail** burns enemies over three ticks, Shroomble’s **Drowsy Spores** slows enemy movement and pulses, and Stoneback’s **Granite Shell** absorbs the next pulse. Evolved companions have their own moves, such as Solcinder’s **Sunblade Wake**. Moves have individual ranges and cooldowns. The Field Guide shows what each discovered move does. Ember beats Grove, Grove beats Stone, Stone beats Frost, Frost beats Tide, and Tide beats Ember. The reverse matchups resist direct damage.

The four major bosses telegraph named attacks. For example, the Abyss Warden leaves a safe gap inside **Undertow Ring**, and the Severance Engine marks your position before **Fault Lock** lands.

Find Keeper Rowan’s camp in Sunmeadow and investigate story landmarks along the expedition. Eight chapters follow the Wildheart lights to the Severance Engine. Tracks reveal key clues and victories add journal pages you can revisit with **T**.

The Field Guide has 24 species records, including four guardians. See each creature’s habitat, battle stats, ability, and evolution family. All ten base companions unlock an evolved form after three victories as your active partner. The sanctuary allows you to deploy either form after evolution. Chapter checkpoints, tracks, roster order, bond, and active partner save locally.

## Two-Player Hunt

Open the hunt with **N** outside a battle or menu. One player selects **Host**. The second player enters the host's IP and chooses **Join**. Use 127.0.0.1 for two copies on the same computer, or the host's local IP on the same network. The game uses UDP port 27640 by default. A direct connection across the internet requires the host to be reachable on that port.

Your current campaign companion follows you into the hunt. Use **WASD** or the arrows to move, **Space** to attack, **F** to use your companion’s signature, and **E** to activate the shared ward. The host can reset a completed hunt with **R**. The hunt is a separate encounter with its own session state. Campaign saves are single-player and the game has no matchmaking service.

## Project layout

| Path | Contents |
| --- | --- |
| `sunmeadow.tscn` | Campaign entry scene |
| `sunmeadow.gd` and `scripts/expedition.gd` | Campaign, trails, combat, sanctuary, and HUD |
| `scripts/campaign.gd` and `scripts/wilderness.gd` | Chapters, encounters, species, and evolutions |
| `scripts/signatures.gd` | Move catalog, elemental matchups, and shared status effects |
| `scripts/trail_world.gd` | Walkable routes, depth sorting, collision, and scenery motion |
| `scripts/story.gd`, `scripts/story_panel.gd` | Chapter dialogue, witnesses, and the story journal |
| `scripts/field_guide.gd` | Creature catalogue, filters, powers, and evolution details |
| `art/anime/` | Original environment, ranger, and Cindlet sprite atlases |
| `actor.gd` | Sprite poses, movement, and hit animation |
| `coop.tscn` and `scripts/coop.gd` | Two-player hunt and ENet networking |
| `art/` | Paintings, sprites, and synthesized foley and ambience |

## Cinematic world

The original materials and sprite sheets in `art/cinematic/` were created with the built-in ImageGen tool. The art prompts called for overhead natural ground, dirt, stone, creek, and timber textures, transparent realistic foliage and ruins, a weathered bridge, detailed realm arenas, and painterly variations of the ranger and Cindlet. Godot draws roads on the actual walkable terrain. The river animates in place, lantern light flickers, and arena lighting sits behind the battle HUD.

## Animated art

The built-in ImageGen tool was used to create the atlases in `art/anime/`. The art briefs were a directional anime ranger with three rows of walking poses, an ember fox with separate gallop and attack cycles, six top-down cel-shaded biome textures, six inked landmarks with clean transparent silhouettes, Keeper Rowan’s illustrated portrait and matching field sprite, front and rear Cindlet trot poses, and four original evolved creatures. Godot crops the grid cells and animates them independently in the scene.

## Smoke tests

Use your Godot executable name or full path, from the repository root.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/campaign_smoke.gd
godot --headless --path . --script res://tests/signature_smoke.gd -- signature-test-save.json
godot --headless --path . --script res://tests/trail_smoke.gd
godot --headless --path . --script res://tests/story_guide_smoke.gd
```

Pass a new save path each time you run the signature test. Run the commands below in separate terminals to test a guest’s basic attack and signature move over ENet.

```sh
godot --headless --path . --script res://tests/coop_smoke.gd -- host 28792
godot --headless --path . --script res://tests/coop_smoke.gd -- client 28792
```