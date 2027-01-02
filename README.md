# MMSFLC Stylus (`mmsflc-stylus`)

Restore Nintendo DS stylus / mouse / touch controls and context-split PC Mouse & Keyboard keybinds for **Mega Man Star Force Legacy Collection** (《流星洛克人 完美合集》) via [REFramework](https://github.com/praydog/REFramework).

## Features (v0.7)

### 1. Dual-Modality Pointer Layer: Physical Mouse + Native Windows Touchscreen
Both **Mouse** and **Touchscreen** coexist cleanly in one unified pointer pipeline (Buxton 3-State model) — never dropping mouse ergonomics or forcing hover artifacts onto touchscreens:
- **Auto Coexistence Mode (Default)**:
  - **Mouse**: With **Show Stylus Pointer / Touch Ring** enabled, the crosshair stays visible throughout the focused game window, including card previews and empty space. It turns yellow over recognized targets and stays white elsewhere. Right-click cancels (`B`) and middle-click shows card info (`Y`).
  - **Touchscreen**: Reads native RE Engine touch (`ace.TouchInputManager` / `ace.cTouchInputInfo.onTouchEvent`) with **zero-hover direct actuation** (`State 0 ↔ State 2`), contact ring feedback only while touching, configurable **Touch Drag Slop** (px), and a **Mouse Promotion Guard** (suppresses Windows synthetic touch-to-mouse `M1` & move events so tapping never double-fires or triggers Battle Mega Buster!).
- **Selectable Modes**: `Auto (Mouse + Touch)`, `Direct Touch Only (Zero-Hover)`, or `Mouse Only`.

### 2. SF1/SF2 Field Touch Access & SF3 Universal SubScreens / Popups
- **SF1 & SF2 Field Touch Access (`app.cTouchAccessManager`)**: Click or tap interactive field Wave Holes, Transer/Star Carrier icons, Comps (`PLUG_IN`), and Warps directly on screen.
- **SF1 Main Menu and Items** — Click the Transer to open the menu, then click a button to enter its screen. Both Exit buttons work. In Items, use the arrows or footer shortcuts to switch tabs. Click a Sub Card to use it or a Key Item to read its description. Scroll Key Items with the wheel or drag the scrollbar.
- **SF1 Battle Cards** — Click a folder to open its actions. Choose Edit to browse cards, switch between the folder and Card Box with the green arrows, and click a card to confirm. The wheel, scrollbar and page buttons also work in the folder preview. Use the original controls inside the collection's separate Wave Battle Cards screen.
- **SF1 Library** — Switch between Standard, Mega and Giga with the green arrows. Hover over a card to preview it or click to select it. Scroll with the wheel, drag the scrollbar or click the page buttons.
- **SF1 Personal and Brothers** — Click Exit to leave the Personal status screen. To edit your profile, open Brothers, click the center portrait, view your profile and click Edit. Browse portraits with the wheel, scrollbar or page buttons. Click a side portrait to open that Brother's menu.
- **SF1 War Rock** — Click the green arrows to change pages. Choose Equip Weapon, then use the arrows or wheel over the weapon name to preview weapons. Click the name to confirm or right-click to go back. Scroll through battle records, click a row for its options and click anywhere on the rankings screen to close it.
- **SF3 Universal SubScreens & Field Popups (`app.rr3.cSubscrnPrmTouch` / `cSubscrn.getTouchResult`)**: Unified Z-order hitbox bridge covering SF3 bottom-screen menus, Hunter-VG popups, tabs, and buttons across `cSubControl`.
- **SF3 Battle Cards (`app.rr3.cSubFolder`)** supports folder selection, folder actions, card selection, sorting menus and Card Box filters. Use the wheel to scroll one row at a time, click the arrows to turn pages, or drag the scrollbar.
- **SF3 Library (`app.rr3.cSubLibrary`)** supports switching between Standard, MEGA and GIGA, selecting cards to view their details, scrolling with the wheel, paging with the arrows and dragging the scrollbar.
- **SF3 Message and Keywords** — Click a message or keyword to read it. Use Sort to change the keyword order. Scroll one row at a time with the wheel, click the page arrows or drag the scrollbar.
- **SF3 Item** — Select an item in either column to see its description. Use the top arrows to switch between Sub Cards and Key Items. The wheel moves one row at a time.
- **SF3 Rockman and defeat records** — Click a menu option on the left or scroll the parameters on the right. The defeat records list also supports the wheel, page arrows and scrollbar dragging. Click outside the Brother Ranking panel to return to the list.
- **SF3 Brother** — Click your portrait to open your profile or a Brother to open their menu. Use the arrows or wheel to turn profile pages. Your profile also has shortcuts to Rezon Cards and White Cards.
- **SF3 Abilities** — Click an ability in either list to equip or remove it. Scroll each column independently with the wheel, page arrows or scrollbar. The Info, Sort and Remove All buttons are also clickable.
- **SF3 Warrock** — Choose Change Equipment, then use the arrows or wheel to preview weapons. Click the weapon name and choose Yes to equip it or No to keep browsing. Click Exit to leave the preview.
- **SF3 Noise Cards** — Use the wheel to move through the list or click a card to select it.
- **SF3 Shop** — Choose normal shopping, then click an item to open the purchase prompt. Use Info to view details and click the detail panel to close it. Click Exit to leave the shop.
- **SF3 Card Trader** — Click a card to add it to the trade. Click the last card on the right or right-click to undo. Info and Sort are clickable. Both the shop and the trader support the wheel, page arrows and scrollbar dragging.
- **SF3 Fingerprint Scanner (`app.rr3.cSubscrnPopFinger`)**: Continuous hold-to-scan support for both Mouse hold and Touch hold.
- **SF3 10-Key Passcode Keypad (`app.rr3.cSubscrnPopNumkey`)**: Direct tap/click keypad support (`0–9`, `BS`, `OK`) reading live `TenkeyPopup._InputList` bounds with calibrated NDS fallback.

### 3. Context-Split Granular Keybinds with Full Mouse Support (SF1 / SF2 / SF3)
Separates overloaded Nintendo DS buttons into **3 independent gameplay contexts** (`Battle`, `Field`, `Menu/Custom/Dialog`), with full **Keyboard + Mouse Button** compatibility (`M1` Left, `M2` Right, `M3` Middle, `M4` Side 1, `M5` Side 2, `Wheel Up`, `Wheel Down`) and 2 customizable slots (Primary / Secondary) per action:
- **Battle (Active Combat)**: Separates **Fire Mega Buster (`B`)**, **Use Battle Card (`A`)**, **Shield / Lock-On (`Y`)**, **Open Custom Screen (`L` / `R`)**, and **Movement** from Menu Confirm/Cancel!
  - Default **Action MKB** preset: `WASD` Move, `M1` Fire Mega Buster (tap for rapid shot, hold to charge), `M2` Use Battle Card, `Space` / `M4` Shield & Lock-On, `Tab` / `Q` / `E` / `M3` Open Custom Screen, `R` / `M5` Special (`X`), `P` Pause.
- **Field (Overworld / Wave World)**: Separates **Dash / Run (`LShift`)** from Menu Cancel, with `WASD` Move, `F` / `Enter` Interact & Talk, `Tab` / `C` Menu, `V` / `R` Omega-Xis / Wave Scanner.
- **Menu / Custom / Dialog / Result**: `WASD` / Arrows Navigate, `Enter` / `F` Confirm, `Backspace` / `M2` Cancel, `Wheel Up` / `Wheel Down` (`Q` / `E`) Page Flip — seamlessly coordinated with Stylus Mouse clicks with zero double-triggering.
- **Game MKB Conflict Suppression & Anti-Misfire Guard**: Cleanly suppresses the game's built-in MKB ingame bindings while leaving **Gamepad** and the **Collection Launcher / Pause Overlay** 100% untouched. Includes a context-switch anti-misfire guard (e.g., clicking `OK` with `M1` on the Custom Screen won't misfire Mega Buster until `M1` is released).
- **In-Game Click-to-Rebind & Auto-Save**: Bind any keyboard key or mouse button interactively inside REFramework UI; settings persist to `reframework/data/mmsflc_stylus.json`.

### 4. Battle Custom Screen (SF1 / SF2 / SF3)
- **Mega Man Star Force 1 (`app.rr1.cCustom`)**: 6 Battle Cards, `OK`, and `CANCEL`
- **Mega Man Star Force 2 (`app.rr2.cCustom`)**: 6 Battle Cards, `OK`, and `CANCEL`
- **Mega Man Star Force 3 (`app.rr3.cBattleCustom`)**: Overlapping Battle Cards with Z-order (`mPrio`) hit-testing, `OK`, and Meteor Server

### 5. In-Game Choice Dialogs & Dialogue Windows (SF1 / SF2 / SF3)
- **Choice Popups (`cMsgSelect` / `SelectionWindow` / `TextWindow`)**: Pixel-accurate hover & click support for battle prompts (e.g., Support Use / Don't Use, Noise Change / Roulette) and story/menu Yes-No / multi-option choice windows across both Main (Top) and Sub (Bottom) screens.
- **Click/Tap Dialogue Box to Advance Text**: Left-click or tap the dialogue box region (`waitKeyFunc_key` / `waitKeyFunc_key_nc`) to advance messages.

### 6. Dynamic Dual-Screen Layout Tracking
- Automatically adapts to any resolution, window size, screen layout preset, and custom screen scaling/position via `app.GUIIngameScreen`.

### 7. SF1 story minigames
With **Show Stylus Pointer / Touch Ring** enabled, the white mouse pointer turns yellow over clickable targets. The touch ring appears only during contact.

- **Taurus** — Click the directional prompt during the rodeo.
- **Cygnus** — Click the lower rocket panel when ready to launch.
- **Lyra** — Click the arrow or its key label in time with the music.
- **Gemini** — Click the radar above Mega Man or the key prompt below it to scan with the Rescue Sonar.
- **Final stage** — Click a visible star, then a second star to connect them. You can also hold and drag from one star to another. Use two clicks if a fast drag only selects the endpoint. Click **Cancel**, **Restart** or **OK** on the right to exit, clear the board or check the pattern.

### 8. SF2 menus and stone monuments

- **Star Carrier** — Tap the icon in the field, then tap a tile on the main menu. The game still checks which tiles are unlocked.
- **Scrolling** — Roll the wheel over a list to move one row per notch, drag its scrollbar to jump through the list, or tap the arrows to move a page. This works in Items, the Card Library, Mail, folder preview, folder editing, the Card Box, Abilities and defeat records. In Abilities, each column scrolls independently. Outside a list, the wheel keeps its normal bindings.
- **Items** — Tap an entry to select it or a tab to switch between Material Waves, Sub Cards and Key Items. Tap Exit or right-click to go back.
- **Card Library** — Tap a card row to see its artwork and details. Use the top arrows to change categories.
- **Battle Cards** — Choose a folder and open its menu. In the editor, use the top arrow to switch between the folder and Card Box. Both lists support card selection and the Sort menu. Dragging cards between lists is still unsupported.
- **Other menus** — Tap profile panels, Brother portraits, Mega's menu options, ability rows, defeat records and mail entries. Use the on-screen Exit button or right-click to go back.
- **Stone monuments** — Select a grid on the four-grid screen. Tap two dots to draw a line, or hold the first dot and release on the second. The timed puzzle uses one larger grid. The pointer turns yellow over targets when **Show Stylus Pointer / Touch Ring** is enabled. If a quick drag only registers one dot, use two taps.
- **Four-grid controls** — Tap Cancel or right-click to return to grid selection after drawing. Once all four grids have strokes, tap OK from grid selection to submit. Reset clears only the selected grid. Tap Cancel again from grid selection to leave the puzzle.
- **Timed puzzle** — Tap Reset to clear your lines or OK to submit directly.

### Stylus Controls (Custom Screen / Choice / Dialog)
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
3. Launch the game. Press `Insert` to open REFramework → `Script Generated UI` → `MMSFLC Stylus (v0.7)` to customize keybinds, input modality (Mouse / Touchscreen), presets, or toggle the debug overlay.

### Optional SF1 story testing

The [SF1 Minigame QA script](tools/sf1_minigame_qa.lua) changes story flags, character form, location and, for Gemini, the Rescue Sonar inventory. **Use a backed-up test save. The game can autosave these changes.**

1. Copy `tools/sf1_minigame_qa.lua` to the game's `reframework/autorun/` folder. Launch SF1 and stand still in the field.
2. Press `Insert`, expand **Script Generated UI → SF1 Minigame QA**, choose a destination, then close the overlay with `Insert` to warp.
3. For **Lyra / Music** or **Final / Stars**, reopen the same menu after arriving. Select **Start Music** or **Start Stars** and close the overlay to begin.

**Stop monitoring** hides the test readout. It does not restore the save. Remove the QA script from the game's autorun folder when finished testing.

### Optional SF2 story testing

The [SF2 Monument QA script](tools/sf2_monument_qa.lua) opens the game's puzzle screens directly without editing story flags. **Use a backed-up test save. The game can autosave.**

1. Copy `tools/sf2_monument_qa.lua` to the game's `reframework/autorun/` folder. Launch SF2 and stand still in the field with the menu closed.
2. Press `Insert`, expand **Script Generated UI → SF2 Monument QA**, select **Denpa / Four grids** or **Fire / Timed grid**, then close the overlay with `Insert`.
3. Starting Fire outside its story event can leave the main screen black after the puzzle ends. Open **Denpa / Four grids** from the same panel and tap Cancel to restore the field display.

Remove the QA script from the game's autorun folder when finished testing.

## Research & Original NDS Touch Audit

A full clean-room audit of all original Nintendo DS touchscreen interactions across *Mega Man Star Force 1/2/3* (with IL2CPP cross-mapping) is published at:
- [masuexe/rockmanexe-reverse — `docs/research/starforce/starforce-touch-audit.md`](https://github.com/masuexe/rockmanexe-reverse/blob/main/docs/research/starforce/starforce-touch-audit.md)

## Roadmap

- [x] Battle Custom Screen card selection (SF1 / SF2 / SF3)
- [x] In-game choice dialogs & dialogue windows (`app.RRTextManager` / `app.MessageDataPlayer` / `cMsgSelect`)
- [x] Context-split granular keybinds (Battle / Field / Menu) with Mouse Button support (`M1`-`M5`, Wheel) & JSON persistence
- [x] Dual-modality Pointer Layer (Mouse + Native Windows Touchscreen with Mouse Promotion Guard & Touch Slop)
- [x] SF1/SF2 Field Touch Access (`app.cTouchAccessManager`)
- [x] SF3 Universal SubScreens, Field Popups, Fingerprint Hold & 10-Key Numkey (`app.rr3.cSubscrnPrmTouch` / `PopFinger` / `PopNumkey`)
- [x] SF2 main menu, Items tabs and stone monument puzzles
- [x] SF2 Card Library, folder navigation, list scrolling and common submenu buttons
- [x] SF1 Main Menu, Personal, War Rock, Brothers, Items, Battle Cards and Library
- [ ] Remaining SF1/SF2 SubScreen menus, Title screen & soft keyboards (`cTitle`, `cSubMenu`, `cSubWarrock`, `cShop`, `cInputscrn` / `cSubInput`)
- [ ] SF1/SF2 Field stylus-drag movement (`SYS_TOUCH_MOVE_FLAG`)
- [x] SF1 story minigame controls (Rodeo, Duck Drop, Music, Rescue Wave, Constellation)
- [ ] Review remaining Star Carrier and Card Force interactions

## License

MIT
