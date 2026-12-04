# MMSFLC Stylus (`mmsflc-stylus`)

Restore Nintendo DS stylus / mouse / touch controls for **Mega Man Star Force Legacy Collection** (《流星洛克人 完美合集》) via [REFramework](https://github.com/praydog/REFramework).

## Features (v0.5)

### 1. Battle Custom Screen (SF1 / SF2 / SF3)
- **Mega Man Star Force 1 (`app.rr1.cCustom`)**: 6 Battle Cards, `OK`, and `CANCEL`
- **Mega Man Star Force 2 (`app.rr2.cCustom`)**: 6 Battle Cards, `OK`, and `CANCEL`
- **Mega Man Star Force 3 (`app.rr3.cBattleCustom`)**: Overlapping Battle Cards with Z-order (`mPrio`) hit-testing, `OK`, and Meteor Server

### 2. In-Game Choice Dialogs & Dialogue Windows (SF1 / SF2 / SF3)
- **Choice Popups (`cMsgSelect` / `SelectionWindow` / `TextWindow`)**: Pixel-accurate hover & click support for battle prompts (e.g., Support Use / Don't Use, Noise Change / Roulette) and story/menu Yes-No / multi-option choice windows across both Main (Top) and Sub (Bottom) screens.
- **Click Dialogue Box to Advance Text**: Left-click the dialogue box region (`waitKeyFunc_key` / `waitKeyFunc_key_nc`) to advance messages.

### 3. Dynamic Dual-Screen Layout Tracking
- Automatically adapts to any resolution, window size, screen layout preset, and custom screen scaling/position via `app.GUIIngameScreen`.

### Controls
- **Move Pointer**: Hover over cards or choice buttons to move cursor (can be switched to **Click-Only Stylus** mode in the REFramework menu)
- **Left Click**: Select card / Confirm choice / Click `OK` or `CANCEL` / Advance dialogue
- **Right Click**: Cancel last selected card / Back (`B`)
- **Middle Click**: View hovered card details on the Custom Screen (`Y`)

## Installation

1. Install **REFramework** (MMSFLC build, `dinput8.dll`) into your game root directory:
   ```
   <Steam>/steamapps/common/MegaMan StarForce LegacyCollection/
   ```
2. Copy `reframework/autorun/mmsflc_stylus.lua` into:
   ```
   <Steam>/steamapps/common/MegaMan StarForce LegacyCollection/reframework/autorun/mmsflc_stylus.lua
   ```
3. Launch the game. Press `Insert` to open REFramework → `Script Generated UI` → `MMSFLC Stylus` to customize options or toggle the debug hitbox overlay.

## Roadmap

- [x] Battle Custom Screen card selection (SF1 / SF2 / SF3)
- [x] In-game choice dialogs & dialogue windows (`app.RRTextManager` / `app.MessageDataPlayer` / `cMsgSelect`)
- [ ] SubScreen menus / Folder / BrotherBand / Transer / Star Carrier
- [ ] Field touch interactions & stylus-drag movement
- [ ] Touch-based minigames

## License

MIT
