# MMSFLC Mouse Control (`mmsflc-mouse`)

Restore Nintendo DS stylus / mouse controls for **Mega Man Star Force Legacy Collection** (《流星洛克人 完美合集》) via [REFramework](https://github.com/praydog/REFramework).

## Features (v0.2 MVP — Battle Custom Screen)

Restores direct mouse / stylus card selection on the Battle Custom Screen across all 3 games in the collection:

- **Mega Man Star Force 1 (`app.rr1.cCustom`)**: 6 Battle Cards, `OK`, and `CANCEL`
- **Mega Man Star Force 2 (`app.rr2.cCustom`)**: 6 Battle Cards, `OK`, and `CANCEL`
- **Mega Man Star Force 3 (`app.rr3.cBattleCustom`)**: Overlapping Battle Cards with Z-order (`mPrio`) hit-testing, `OK`, and Meteor Server
- **Dynamic Dual-Screen Layout Tracking**: Automatically adapts to any resolution, window size, screen layout preset, and custom screen scaling/position via `app.GUIIngameScreen`.

### Controls
- **Move Mouse**: Hover over cards/buttons to move cursor (can be switched to **Click-Only Stylus** mode in the REFramework menu)
- **Left Click**: Select card / Click `OK` / Click `CANCEL`
- **Right Click**: Cancel last selected card (`B`)
- **Middle Click**: View hovered card details (`Y`)

## Installation

1. Install **REFramework** (MMSFLC build, `dinput8.dll`) into your game root directory:
   ```
   <Steam>/steamapps/common/MegaMan StarForce LegacyCollection/
   ```
2. Copy `reframework/autorun/mmsflc_mouse.lua` into:
   ```
   <Steam>/steamapps/common/MegaMan StarForce LegacyCollection/reframework/autorun/mmsflc_mouse.lua
   ```
3. Launch the game. Press `Insert` to open REFramework → `Script Generated UI` → `MMSFLC Mouse Control` to customize options or enable the calibration overlay.

## Roadmap

- [x] Battle Custom Screen card selection (SF1 / SF2 / SF3)
- [ ] In-game choice dialogs & text windows (`app.RRTextManager` / `app.MessageDataPlayer` — Support Use, Noise Change, Escape, NPC choices, etc.)
- [ ] SubScreen menus / Folder / BrotherBand / Transer / Star Carrier
- [ ] Field touch interactions & stylus-drag movement
- [ ] Touch-based minigames

## License

MIT
