# Lantern Spirits · 千夜旅人 燈靈試玩版

Play the first night of *Thousand Nights Wanderer* as the white cat. Cross the broken forest path with your lantern, reach the stone gate, and bring down its guardian. The game keeps the project's Traditional Chinese dialogue and menus.

On macOS, double-click [Lantern Spirits.command](../Lantern%20Spirits.command) and choose **新的旅程** for a new journey or **繼續旅程** to continue. The launcher uses Godot on your Mac and reads the current project files. Set `GODOT_BIN` to select a particular Godot executable. In Godot 4.5, open [the project](../godot/project.godot), open [demo.tscn](../godot/demo.tscn), and press **F6**. F5 starts the regular campaign.

![The lantern moth rises above the white cat before diving at a straw doll](art/lantern-spirits.png)

## Play

| Action | Keyboard | Controller |
|---|---|---|
| Move and jump | A / D, Space | Left stick, A |
| Claw combo and starfire | X or J, C or K | X, Y |
| Dodge | Shift | LB |
| Hold up lantern | V or L | RT |
| Switch spirit, cast | Q, F | D-pad up, RB |
| Rest at a lamp | E | B |
| Advance dialogue | Enter | A |
| Map, pause | Tab, Esc | Back, Start |

The upper right shows the selected spirit and its remaining casts. On touchscreens use **換** to cycle and **靈** to cast.

- **燈蛾 · Lantern moth** rises above the lantern and pursues a nearby enemy. A manual cast deals 32 damage and costs one of five charges. A combo finisher releases a weaker moth for free, even with the other spirit selected. A cast in an empty room still spends a charge.
- **暖燈 · Warm light** restores up to 35 health after 600 ms standing still. Move to cancel. An interrupted cast or a full health bar costs no charge. There are two heals between rests.
- **燈臺 · Lamp** restores health, energy and spirit charges. Ordinary enemies return. Resting at a lamp updates the checkpoint. Death restores spirit charges at the checkpoint. Continuing starts with the first spirit selected and fresh charges.
- At the wide gap, hold the lantern up while jumping across the hidden platforms. During the guardian's second phase, stay close and hold the light on its chest until the shell breaks. Save some lantern energy for this.

## Gameplay study

The [official ENDER LILIES overview](https://www.enderlilies.com/) describes swapping spirits during combat, combining attacks and opening routes with new abilities. [Prima's combat guide](https://primagames.com/gaming/ender-lilies-beginners-guide-combat-bosses/2) describes limited skill uses and the tradeoff between replenishing resources and bringing back ordinary enemies. These are the public gameplay observations used here. All timing, health, damage and tuning values below belong to *Wanderer*.

| Player decision | Implementation in this demo | What to try |
|---|---|---|
| Attack now or hold a resource in reserve | Basic claws stay available. A successful combo sequence can trigger another attack. Each spirit has its own charges and cooldown. | Exhaust the moth, switch twice, then finish a claw combo. Only the bonus moth should appear. |
| Trade a safe opening for recovery | The heal completes only after an uninterrupted pause. | Start a heal and dash. Check that the charge stays available. |
| Rest or press on | The lamp restores supplies and recreates ordinary enemies from their spawn data. Story choices and the boss are separate. | Defeat the first doll, light a lamp, then backtrack. |
| Expend light or save it for exploration | Starfire, the concealed bridge and the guardian shell share the lantern's energy. | Compare crossing the gap with a full and depleted lantern. |

The playable slice uses the village, characters, creatures, sound effects and artwork already in this project. The moth uses the six-frame lantern moth sheet with an additive blue tint. Healing uses the cat's casting animation and star particles. No external game files are needed.

## Tune the demo

Edit [lantern.json](../godot/data/profiles/lantern.json), then relaunch. A profile is selected once per process so returning to the title keeps the same save slot. Durations use milliseconds, world distances use pixels, speeds use pixels per second, and phase thresholds use fractions of maximum health.

| Section | Effect |
|---|---|
| `id`, `end_after`, `subtitle`, `ending` | Give a variant its own ASCII identifier and choose the last playable night by ID. The profile includes all preceding nights in campaign order. Update the closing text when extending the route. |
| `action`, `feel` | Override individual [campaign defaults](../godot/scripts/data/tuning.gd) for movement, grace periods, attack windows, reach, projectile lifetime, dodge, lantern and boss hazards. Omitted fields inherit the defaults. |
| `encounters` | Apply scalar overrides to every matching enemy archetype or boss ID. Change layouts, spawn locations, phase patterns and per-attack arrays in [nights.json](../godot/data/nights.json) for shared changes. |
| `hints` | Replace a night's hint list. Each entry needs a world x coordinate and text. Optional `pad_text` and `touch_text` supply other control labels. |
| `spirits` | Ordered list. Duplicate an entry, give it a unique ID, and adjust its power, number of charges, cooldown, icon and hint. The two supported effects are `seek` and `heal`. |
| `combo_echo` | Choose a seeking spirit by ID and give its finisher attack a separate power. Omit this object to disable bonus attacks. |
| `rest` | `respawn_enemies` controls ordinary enemies and `refill_energy` controls energy on repeat visits. First lighting always fills the lantern. |

For example, to test a shorter recovery window, change `feel.combo_recovery_ms` to 150 and keep `feel.combo_chain_window_ms` at or below 150. To test a second night, set `end_after` to `quicksand-road`. Use a fresh profile ID when changing the route so old checkpoints keep their meaning.

The [profile loader](../godot/scripts/data/run_profile.gd) builds a copy, validates it, then activates it before the title reads saves. Bad fields, missing spirit art, unknown encounters, overlapping boss phases and unavailable combo animations stop loading with an error in the Godot output. Validation cannot prove that altered physics still allow every jump.

The demo uses `user://profile_lantern.json` and the campaign uses `user://save.json`. Display, audio and accessibility settings are shared. The demo clears its checkpoint after the final dialogue. Closing during the boss collapse preserves the pending ending. Use a new ID when duplicating the scene and profile.

## Extend and verify

[SpiritKit](../godot/scripts/systems/spirit_kit.gd) owns charge counts, cooldowns, channel completion and switching. [SpiritController](../godot/scripts/level/spirit_controller.gd) reads input, applies healing and coordinates [moth flight](../godot/scripts/level/lantern_spirit.gd). Hits go through existing enemy and boss damage handlers. To add another effect type, extend the kit's validation and activation, implement its world effect in the controller, and add tests for interruption and charge consumption. Input bindings live in the Godot Input Map.

Run these from the repository root using Godot 4.5.1.

```sh
godot --headless --path godot --import
godot --headless --path godot -s res://tests/run_tests.gd
godot --headless --path godot --fixed-fps 60 -s res://tests/lantern_playthrough.gd
godot --headless --path godot --fixed-fps 60 -s res://tests/lantern_playthrough.gd -- --touch-ui
```

The route test uses a temporary save, player actions and dialogue confirmations. It checks a heal, an actual spirit hit, a lamp refill, a reload at the gate, the boss shell, victory and return to title. Look for `LANTERN_RESUME` and `LANTERN_OK`. The route describes the shipped first-night layout. Update it deliberately when changing terrain or swapping the test loadout. The touch option displays touch controls while the test still supplies input actions.
