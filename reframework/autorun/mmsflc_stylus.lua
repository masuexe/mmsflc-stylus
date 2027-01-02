-- mmsflc_stylus.lua
-- MMSFLC Stylus - Nintendo DS Stylus / Mouse / Touch Control & Context-Split Keybind Mod
-- for Mega Man Star Force Legacy Collection (v0.7)
-- Features:
--   1. Dual-Modality Unified Pointer (Mouse + Native Touchscreen with Mouse Promotion Guard & Touch Slop)
--   2. Battle Custom Screen card selection (SF1 / SF2 / SF3)
--   3. In-game Choice Dialogs & Dialogue Windows (SF1 / SF2 / SF3)
--   4. SF1/SF2 Field Touch Access (app.cTouchAccessManager: Wave Holes / Comps / Antennas / Warps)
--   5. SF3 Universal SubScreens & Popups (app.rr3.cSubscrnPrmTouch / PopFinger / PopNumkey)
--   6. Context-Split Granular Keybinds (Battle / Field / Menu) with full Mouse Button support (M1-M5, Wheel)
--   7. SF1 story minigames and SF2 main menu, items and stone monument puzzles

local MOD_NAME = "MMSFLC Stylus (v0.7)"
local CONFIG_PATH = "mmsflc_stylus.json"

-- ============================================================================
-- Constants (verified from il2cpp_dump.json & in-game calibration)
-- ============================================================================
local NDS_W = 256.0
local NDS_H = 192.0
local VIRTUAL_W = 1920.0
local VIRTUAL_H = 1080.0
local BASE_SCREEN_W = 1440.0
local BASE_SCREEN_H = 1080.0

-- Nintendo DS Pad Bitmask (app.Define)
local KEY_A      = 1     -- 0x0001
local KEY_B      = 2     -- 0x0002
local KEY_SELECT = 4     -- 0x0004
local KEY_START  = 8     -- 0x0008
local KEY_RIGHT  = 16    -- 0x0010
local KEY_LEFT   = 32    -- 0x0020
local KEY_UP     = 64    -- 0x0040
local KEY_DOWN   = 128   -- 0x0080
local KEY_R      = 256   -- 0x0100
local KEY_L      = 512   -- 0x0200
local KEY_X      = 1024  -- 0x0400
local KEY_Y      = 2048  -- 0x0800

-- app.IngameInputKey.KEY (0..11) -> Nintendo DS Pad Bitmask
local INGAME_KEY_TO_DS_BIT = {
    [0]  = KEY_UP,
    [1]  = KEY_DOWN,
    [2]  = KEY_LEFT,
    [3]  = KEY_RIGHT,
    [4]  = KEY_A,
    [5]  = KEY_B,
    [6]  = KEY_X,
    [7]  = KEY_Y,
    [8]  = KEY_L,
    [9]  = KEY_R,
    [10] = KEY_START,
    [11] = KEY_SELECT,
}

local ACE_MKB_L_CLICK    = 0
local ACE_MKB_R_CLICK    = 1
local ACE_MKB_C_CLICK    = 2
local ACE_MKB_WHEEL_UP   = 3
local ACE_MKB_WHEEL_DOWN = 4
local ACE_MKB_SIDE_1     = 5
local ACE_MKB_SIDE_2     = 6

-- via.hid.MouseButton bitmask
local HID_BTN_L    = 1
local HID_BTN_R    = 2
local HID_BTN_M    = 4
local HID_BTN_WUP  = 8
local HID_BTN_WDN  = 16
local HID_BTN_EX0  = 32
local HID_BTN_EX1  = 64

local RR12_RNO1_SELECT = 3          -- CUSTOM_RNO_1_SELECT
local RR12_RNO1_CARD_INFO = 5       -- CUSTOM_RNO_1_CARD_INFO
local RR12_RNO1_ESCAPE1 = 6         -- CUSTOM_RNO_1_ESCAPE1
local RR12_RNO1_SELECT_BROTHER = 11 -- CUSTOM_RNO_1_SELECT_BROTHER
local RR12_RNO1_SELECT_STAR_TRIBE = 12 -- RR1: SELECT_STAR, RR2: SELECT_TRIBE

local RR12_RNO2_BROTHER_SELECT = 0
local RR12_RNO2_BROTHER_ROULETTE = 1
local RR12_RNO2_BROTHER_BEST_COMBO = 2
local RR12_RNO2_ESCAPE1_SELECT = 1
local RR12_RNO2_ESCAPE1_DISENABLE = 2

-- app.rr1.Define CUSTOM_ICON_SELECT_* bitmask
local RR1_ICON_SEL_ENABLE    = 1
local RR1_ICON_SEL_DISENABLE = 4
local RR1_ICON_SEL_USED      = 8
local RR1_ICON_SEL_BLANK     = 32
local RR1_ICON_SEL_SELECTED  = 64

-- app.rr2.Define CUSTOM_ICON_SELECT_* enum
local RR2_ICON_SEL_ENABLE    = 0
local RR2_ICON_SEL_DISENABLE = 1
local RR2_ICON_SEL_SHIFT     = 2
local RR2_ICON_SEL_SELECTED  = 3

local RR3_RNO0_CARD_SELECT = 2      -- BTL_CSTM_RNO_0_CARD_SELECT
local RR3_RNO1_CS_SELECT = 1        -- BTL_CSTM_RNO_1_CS_SELECT

local RR3_ITEM_OK = 8
local RR3_ITEM_METEOR = 9

-- app.GameMainRno0 constants (RR1 / RR2)
local RR12_GAMEMAIN_GAME           = 3
local RR12_GAMEMAIN_BATTLE         = 4
local RR12_GAMEMAIN_NETWORK_BATTLE = 20

-- app.rr1.BATTLE_RNO / app.rr2.BATTLE_RNO & BATTLE_RNO_MOVE
local RR12_BATTLE_RNO_MOVE          = 1
local RR12_BATTLE_RNO_MOVE_CUSTOM   = 0
local RR12_BATTLE_RNO_MOVE_BATTLING = 2

-- ============================================================================
-- Unified Mouse & Keyboard Key Catalog (ace.ACE_MKB_KEY.INDEX + via.hid.*)
-- ============================================================================
local KEY_DEFS = {
    { id = "NONE",       label = "---",              ace = -1,  is_mouse = false },

    -- Mouse Buttons & Wheel
    { id = "M1",         label = "M1 (Left Click)",  ace = 0,   mouse_bit = HID_BTN_L,   is_mouse = true },
    { id = "M2",         label = "M2 (Right Click)", ace = 1,   mouse_bit = HID_BTN_R,   is_mouse = true },
    { id = "M3",         label = "M3 (Middle)",      ace = 2,   mouse_bit = HID_BTN_M,   is_mouse = true },
    { id = "M4",         label = "M4 (Side 1)",      ace = 5,   mouse_bit = HID_BTN_EX0, is_mouse = true },
    { id = "M5",         label = "M5 (Side 2)",      ace = 6,   mouse_bit = HID_BTN_EX1, is_mouse = true },
    { id = "WHEEL_UP",   label = "Wheel Up",         ace = 3,   mouse_bit = HID_BTN_WUP, is_mouse = true, is_wheel = true },
    { id = "WHEEL_DOWN", label = "Wheel Down",       ace = 4,   mouse_bit = HID_BTN_WDN, is_mouse = true, is_wheel = true },

    -- Letters A-Z (ace 7..32, via.hid.KeyboardKey 65..90)
    { id = "A", label = "A", ace = 7,  vk = 65 },
    { id = "B", label = "B", ace = 8,  vk = 66 },
    { id = "C", label = "C", ace = 9,  vk = 67 },
    { id = "D", label = "D", ace = 10, vk = 68 },
    { id = "E", label = "E", ace = 11, vk = 69 },
    { id = "F", label = "F", ace = 12, vk = 70 },
    { id = "G", label = "G", ace = 13, vk = 71 },
    { id = "H", label = "H", ace = 14, vk = 72 },
    { id = "I", label = "I", ace = 15, vk = 73 },
    { id = "J", label = "J", ace = 16, vk = 74 },
    { id = "K", label = "K", ace = 17, vk = 75 },
    { id = "L", label = "L", ace = 18, vk = 76 },
    { id = "M", label = "M", ace = 19, vk = 77 },
    { id = "N", label = "N", ace = 20, vk = 78 },
    { id = "O", label = "O", ace = 21, vk = 79 },
    { id = "P", label = "P", ace = 22, vk = 80 },
    { id = "Q", label = "Q", ace = 23, vk = 81 },
    { id = "R", label = "R", ace = 24, vk = 82 },
    { id = "S", label = "S", ace = 25, vk = 83 },
    { id = "T", label = "T", ace = 26, vk = 84 },
    { id = "U", label = "U", ace = 27, vk = 85 },
    { id = "V", label = "V", ace = 28, vk = 86 },
    { id = "W", label = "W", ace = 29, vk = 87 },
    { id = "X", label = "X", ace = 30, vk = 88 },
    { id = "Y", label = "Y", ace = 31, vk = 89 },
    { id = "Z", label = "Z", ace = 32, vk = 90 },

    -- Top-Row Digits 0-9 (ace 33..42, vk 48..57)
    { id = "ALPHA0", label = "0", ace = 33, vk = 48 },
    { id = "ALPHA1", label = "1", ace = 34, vk = 49 },
    { id = "ALPHA2", label = "2", ace = 35, vk = 50 },
    { id = "ALPHA3", label = "3", ace = 36, vk = 51 },
    { id = "ALPHA4", label = "4", ace = 37, vk = 52 },
    { id = "ALPHA5", label = "5", ace = 38, vk = 53 },
    { id = "ALPHA6", label = "6", ace = 39, vk = 54 },
    { id = "ALPHA7", label = "7", ace = 40, vk = 55 },
    { id = "ALPHA8", label = "8", ace = 41, vk = 56 },
    { id = "ALPHA9", label = "9", ace = 42, vk = 57 },

    -- Numpad 0-9 (ace 43..52, vk 96..105)
    { id = "NUM0", label = "Num 0", ace = 43, vk = 96 },
    { id = "NUM1", label = "Num 1", ace = 44, vk = 97 },
    { id = "NUM2", label = "Num 2", ace = 45, vk = 98 },
    { id = "NUM3", label = "Num 3", ace = 46, vk = 99 },
    { id = "NUM4", label = "Num 4", ace = 47, vk = 100 },
    { id = "NUM5", label = "Num 5", ace = 48, vk = 101 },
    { id = "NUM6", label = "Num 6", ace = 49, vk = 102 },
    { id = "NUM7", label = "Num 7", ace = 50, vk = 103 },
    { id = "NUM8", label = "Num 8", ace = 51, vk = 104 },
    { id = "NUM9", label = "Num 9", ace = 52, vk = 105 },

    -- Function Keys F1-F12 (ace 53..64, vk 112..123)
    { id = "F1",  label = "F1",  ace = 53, vk = 112 },
    { id = "F2",  label = "F2",  ace = 54, vk = 113 },
    { id = "F3",  label = "F3",  ace = 55, vk = 114 },
    { id = "F4",  label = "F4",  ace = 56, vk = 115 },
    { id = "F5",  label = "F5",  ace = 57, vk = 116 },
    { id = "F6",  label = "F6",  ace = 58, vk = 117 },
    { id = "F7",  label = "F7",  ace = 59, vk = 118 },
    { id = "F8",  label = "F8",  ace = 60, vk = 119 },
    { id = "F9",  label = "F9",  ace = 61, vk = 120 },
    { id = "F10", label = "F10", ace = 62, vk = 121 },
    { id = "F11", label = "F11", ace = 63, vk = 122 },
    { id = "F12", label = "F12", ace = 64, vk = 123 },

    -- Control, Modifiers & Navigation
    { id = "ENTER",      label = "Enter",     ace = 65, vk = 13 },
    { id = "TAB",        label = "Tab",       ace = 66, vk = 9 },
    { id = "SPACE",      label = "Space",     ace = 67, vk = 32 },
    { id = "BACK_SPACE", label = "Backspace", ace = 68, vk = 8 },
    { id = "L_SHIFT",    label = "LShift",    ace = 69, vk = 160 },
    { id = "R_SHIFT",    label = "RShift",    ace = 70, vk = 161 },
    { id = "L_CTRL",     label = "LCtrl",     ace = 71, vk = 162 },
    { id = "R_CTRL",     label = "RCtrl",     ace = 72, vk = 163 },
    { id = "L_ALT",      label = "LAlt",      ace = 73, vk = 164 },
    { id = "R_ALT",      label = "RAlt",      ace = 74, vk = 165 },
    { id = "UP",         label = "Up",        ace = 75, vk = 38 },
    { id = "DOWN",       label = "Down",      ace = 76, vk = 40 },
    { id = "LEFT",       label = "Left",      ace = 77, vk = 37 },
    { id = "RIGHT",      label = "Right",     ace = 78, vk = 39 },
    { id = "ESCAPE",     label = "Esc",       ace = 79, vk = 27 },
    { id = "CAPITAL",    label = "CapsLock",  ace = 80, vk = 20 },
    { id = "PAUSE",      label = "Pause",     ace = 82, vk = 19 },
    { id = "DELETE",     label = "Delete",    ace = 84, vk = 46 },
    { id = "HOME",       label = "Home",      ace = 85, vk = 36 },
    { id = "END",        label = "End",       ace = 86, vk = 35 },
    { id = "PAGE_UP",    label = "PgUp",      ace = 87, vk = 33 },
    { id = "PAGE_DOWN",  label = "PgDn",      ace = 88, vk = 34 },

    -- Numpad Operators & Punctuation
    { id = "MULTIPLY",   label = "Num *",     ace = 90,  vk = 106 },
    { id = "ADD",        label = "Num +",     ace = 91,  vk = 107 },
    { id = "SUBTRACT",   label = "Num -",     ace = 92,  vk = 109 },
    { id = "DECIMAL",    label = "Num .",     ace = 93,  vk = 110 },
    { id = "DIVIDE",     label = "Num /",     ace = 94,  vk = 111 },
    { id = "NUM_ENTER",  label = "Num Enter", ace = 95,  vk = 146 },
    { id = "OEM_1",      label = ";",         ace = 96,  vk = 186 },
    { id = "OEM_PLUS",   label = "=",         ace = 97,  vk = 187 },
    { id = "OEM_COMMA",  label = ",",         ace = 98,  vk = 188 },
    { id = "OEM_MINUS",  label = "-",         ace = 99,  vk = 189 },
    { id = "OEM_PERIOD", label = ".",         ace = 100, vk = 190 },
    { id = "OEM_2",      label = "/",         ace = 101, vk = 191 },
    { id = "OEM_3",      label = "`",         ace = 102, vk = 192 },
    { id = "OEM_4",      label = "[",         ace = 103, vk = 219 },
    { id = "OEM_6",      label = "]",         ace = 104, vk = 221 },
    { id = "OEM_7",      label = "'",         ace = 105, vk = 222 },
}

local KEY_BY_ID = {}
local SCAN_KEY_IDS = {} -- all bindable keys excluding NONE (used during interactive rebind)
for _, kd in ipairs(KEY_DEFS) do
    KEY_BY_ID[kd.id] = kd
    if kd.id ~= "NONE" then
        table.insert(SCAN_KEY_IDS, kd.id)
    end
end

-- ============================================================================
-- Granular Context-Split Actions & Presets
-- ============================================================================
local CONTEXT_ACTIONS = {
    BATTLE = {
        { id = "btl_buster",   label = "Fire Mega Buster (B)",      ds_bit = KEY_B },
        { id = "btl_card",     label = "Use Battle Card (A)",       ds_bit = KEY_A },
        { id = "btl_shield",   label = "Shield / Lock-On (Y)",      ds_bit = KEY_Y },
        { id = "btl_up",       label = "Move Up / Dir (Up)",        ds_bit = KEY_UP },
        { id = "btl_down",     label = "Move Down / Dir (Down)",    ds_bit = KEY_DOWN },
        { id = "btl_left",     label = "Move Left (Left)",          ds_bit = KEY_LEFT },
        { id = "btl_right",    label = "Move Right (Right)",        ds_bit = KEY_RIGHT },
        { id = "btl_custom_l", label = "Open Custom Screen (L)",    ds_bit = KEY_L },
        { id = "btl_custom_r", label = "Open Custom / Sub (R)",     ds_bit = KEY_R },
        { id = "btl_special",  label = "Battle Special (X)",        ds_bit = KEY_X },
        { id = "btl_pause",    label = "Pause Battle (Start)",      ds_bit = KEY_START },
        { id = "btl_select",   label = "Battle Select (Select)",    ds_bit = KEY_SELECT },
    },
    FIELD = {
        { id = "fld_up",       label = "Move Up (Up)",              ds_bit = KEY_UP },
        { id = "fld_down",     label = "Move Down (Down)",          ds_bit = KEY_DOWN },
        { id = "fld_left",     label = "Move Left (Left)",          ds_bit = KEY_LEFT },
        { id = "fld_right",    label = "Move Right (Right)",        ds_bit = KEY_RIGHT },
        { id = "fld_interact", label = "Interact / Talk (A)",       ds_bit = KEY_A },
        { id = "fld_dash",     label = "Dash / Run (B)",            ds_bit = KEY_B },
        { id = "fld_cancel",   label = "Cancel / Wave Out (B)",     ds_bit = KEY_B },
        { id = "fld_menu",     label = "Open Menu / Transer (X)",   ds_bit = KEY_X },
        { id = "fld_mega",     label = "Omega-Xis / Scanner (Y)",   ds_bit = KEY_Y },
        { id = "fld_l",        label = "Pulse In / Field L (L)",    ds_bit = KEY_L },
        { id = "fld_r",        label = "Field R (R)",               ds_bit = KEY_R },
        { id = "fld_start",    label = "Start (Start)",             ds_bit = KEY_START },
        { id = "fld_select",   label = "Select (Select)",           ds_bit = KEY_SELECT },
    },
    MENU = {
        { id = "mnu_up",       label = "Navigate Up (Up)",          ds_bit = KEY_UP },
        { id = "mnu_down",     label = "Navigate Down (Down)",      ds_bit = KEY_DOWN },
        { id = "mnu_left",     label = "Navigate Left (Left)",      ds_bit = KEY_LEFT },
        { id = "mnu_right",    label = "Navigate Right (Right)",    ds_bit = KEY_RIGHT },
        { id = "mnu_confirm",  label = "Confirm (A)",               ds_bit = KEY_A },
        { id = "mnu_cancel",   label = "Cancel / Back (B)",         ds_bit = KEY_B },
        { id = "mnu_x",        label = "Menu Action / Sort (X)",    ds_bit = KEY_X },
        { id = "mnu_y",        label = "Card Info / Detail (Y)",    ds_bit = KEY_Y },
        { id = "mnu_l",        label = "Page Prev (L)",             ds_bit = KEY_L },
        { id = "mnu_r",        label = "Page Next (R)",             ds_bit = KEY_R },
        { id = "mnu_start",    label = "Start / Resume (Start)",    ds_bit = KEY_START },
        { id = "mnu_select",   label = "Select (Select)",           ds_bit = KEY_SELECT },
    },
}

local PRESET_ACTION_MKB = {
    -- Battle: WASD move, M1 Buster, M2 Card, Space/M4 Shield, Tab/Q/E/M3 Custom
    btl_buster   = { "M1", "J" },
    btl_card     = { "M2", "K" },
    btl_shield   = { "SPACE", "M4" },
    btl_up       = { "W", "UP" },
    btl_down     = { "S", "DOWN" },
    btl_left     = { "A", "LEFT" },
    btl_right    = { "D", "RIGHT" },
    btl_custom_l = { "TAB", "Q" },
    btl_custom_r = { "E", "M3" },
    btl_special  = { "R", "M5" },
    btl_pause    = { "P", "NONE" },
    btl_select   = { "NONE", "NONE" },

    -- Field: WASD move, LShift Dash, F/Enter Interact, Tab Menu
    fld_up       = { "W", "UP" },
    fld_down     = { "S", "DOWN" },
    fld_left     = { "A", "LEFT" },
    fld_right    = { "D", "RIGHT" },
    fld_interact = { "F", "ENTER" },
    fld_dash     = { "L_SHIFT", "NONE" },
    fld_cancel   = { "X", "M2" },
    fld_menu     = { "TAB", "C" },
    fld_mega     = { "V", "R" },
    fld_l        = { "Q", "NONE" },
    fld_r        = { "E", "NONE" },
    fld_start    = { "P", "NONE" },
    fld_select   = { "NONE", "NONE" },

    -- Menu / Custom / Dialog / Result: Enter/F Confirm, Backspace/M2 Cancel, Wheel Page Flip
    mnu_up       = { "W", "UP" },
    mnu_down     = { "S", "DOWN" },
    mnu_left     = { "A", "LEFT" },
    mnu_right    = { "D", "RIGHT" },
    mnu_confirm  = { "ENTER", "F" },
    mnu_cancel   = { "BACK_SPACE", "M2" },
    mnu_x        = { "TAB", "C" },
    mnu_y        = { "V", "R" },
    mnu_l        = { "Q", "WHEEL_UP" },
    mnu_r        = { "E", "WHEEL_DOWN" },
    mnu_start    = { "SPACE", "P" },
    mnu_select   = { "NONE", "NONE" },
}

local PRESET_CLASSIC_KB = {
    btl_buster   = { "J", "X" },
    btl_card     = { "K", "Z" },
    btl_shield   = { "L", "SPACE" },
    btl_up       = { "W", "UP" },
    btl_down     = { "S", "DOWN" },
    btl_left     = { "A", "LEFT" },
    btl_right    = { "D", "RIGHT" },
    btl_custom_l = { "Q", "TAB" },
    btl_custom_r = { "E", "NONE" },
    btl_special  = { "I", "R" },
    btl_pause    = { "ENTER", "P" },
    btl_select   = { "BACK_SPACE", "NONE" },

    fld_up       = { "W", "UP" },
    fld_down     = { "S", "DOWN" },
    fld_left     = { "A", "LEFT" },
    fld_right    = { "D", "RIGHT" },
    fld_interact = { "Z", "F" },
    fld_dash     = { "L_SHIFT", "NONE" },
    fld_cancel   = { "X", "BACK_SPACE" },
    fld_menu     = { "TAB", "C" },
    fld_mega     = { "V", "R" },
    fld_l        = { "Q", "NONE" },
    fld_r        = { "E", "NONE" },
    fld_start    = { "P", "NONE" },
    fld_select   = { "NONE", "NONE" },

    mnu_up       = { "W", "UP" },
    mnu_down     = { "S", "DOWN" },
    mnu_left     = { "A", "LEFT" },
    mnu_right    = { "D", "RIGHT" },
    mnu_confirm  = { "ENTER", "Z" },
    mnu_cancel   = { "BACK_SPACE", "X" },
    mnu_x        = { "TAB", "C" },
    mnu_y        = { "V", "R" },
    mnu_l        = { "Q", "NONE" },
    mnu_r        = { "E", "NONE" },
    mnu_start    = { "SPACE", "P" },
    mnu_select   = { "NONE", "NONE" },
}

local function clone_keybinds(preset)
    local out = {}
    for k, pair in pairs(preset) do
        out[k] = { pair[1] or "NONE", pair[2] or "NONE" }
    end
    return out
end

-- ============================================================================
-- Configuration
-- ============================================================================
local cfg = {
    enabled = true,
    enable_custom_screen = true,    -- Battle Custom Screen card selection
    enable_choice_dialogs = true,   -- Choice popups (Support Use, Noise Change, Yes/No, etc.)
    enable_dialog_advance = true,   -- Left click dialogue box to advance text
    hover_moves_cursor = true,      -- true: hover moves cursor + left click confirms; false: click-only stylus
    right_click_cancel = true,      -- right click cancels / goes back (KEY_B)
    middle_click_info = true,       -- middle click opens card info on Custom Screen (KEY_Y)
    show_custom_cursor = true,      -- window-wide mouse crosshair and touch contact ring
    debug_overlay = false,          -- draw screen rects, hitboxes & diagnostic HUD
    allow_click_with_menu = false,  -- allow clicking game UI even while REFramework menu is open
    pivot_mode = 1,                 -- 1 = Top-Left Anchor (Default, auto-adapts to all layouts/scales), 2 = Center Anchor
    rr3_higher_prio_on_top = true,  -- verified in SF3: higher mPrio renders on top
    offset_x = 0.0,                 -- manual calibration fine-tune (virtual 1920x1080 px)
    offset_y = 0.0,

    -- Dual-Modality Pointer & Touchscreen Settings (v0.7)
    input_modality_mode = 1,        -- 1 = Auto (Mouse + Touch Coexist), 2 = Direct Touch (Zero-Hover), 3 = Mouse Only
    touch_slop_px = 12.0,           -- window px movement threshold to distinguish Tap vs Drag on touch
    touch_promotion_guard_frames = 6, -- suppress Windows touch-to-mouse synthetic M1/move for N frames after touch
    enable_field_touch_access = true, -- SF1/SF2 Field Touch Access (app.cTouchAccessManager)
    field_access_engine = 0,        -- 0 = Main (3D Field screen), 1 = Sub screen
    field_access_center_anchor = true, -- verified in SF1/SF2: cAccessParam PosX/PosY is center of hitbox
    field_access_only_live = true,  -- ignore inactive/out-of-range s=0 access entries (only s=1 ENTRY / s=2 LIVE)
    enable_rr3_subscreen_touch = true, -- SF3 Universal SubScreens, Field Popups, Fingerprint & 10-Key Numkey
    rr3_touch_higher_z_on_top = true, -- SF3 cSubscrnPrmTouch Z-order direction

    -- Granular Context-Split Keybind System (v0.6)
    enable_custom_keybinds = true,  -- enable Battle / Field / Menu split keybinds (MKB + Mouse buttons)
    override_game_mkb = true,       -- suppress game's built-in MKB ingame bindings to prevent conflicts (Gamepad untouched)
    context_switch_guard = true,    -- require button release on context switch if its DS mapping changed (prevents OK->Buster misfire)
    keybinds = clone_keybinds(PRESET_ACTION_MKB),
}

-- Active bound-key list (rebuilt whenever keybinds change so normal polling only reads bound keys)
local active_bound_keys = {}
local function rebuild_bound_keys()
    local seen = {}
    local list = {}
    for _, actions in pairs(CONTEXT_ACTIONS) do
        for _, act in ipairs(actions) do
            local pair = cfg.keybinds[act.id]
            if pair then
                for s = 1, 2 do
                    local kid = pair[s]
                    if kid and kid ~= "NONE" and KEY_BY_ID[kid] and not seen[kid] then
                        seen[kid] = true
                        table.insert(list, kid)
                    end
                end
            end
        end
    end
    active_bound_keys = list
end

local config_status_msg = ""

local function save_config()
    local data = {
        config_version = 3,
        enabled = cfg.enabled,
        enable_custom_screen = cfg.enable_custom_screen,
        enable_choice_dialogs = cfg.enable_choice_dialogs,
        enable_dialog_advance = cfg.enable_dialog_advance,
        hover_moves_cursor = cfg.hover_moves_cursor,
        right_click_cancel = cfg.right_click_cancel,
        middle_click_info = cfg.middle_click_info,
        show_custom_cursor = cfg.show_custom_cursor,
        debug_overlay = cfg.debug_overlay,
        allow_click_with_menu = cfg.allow_click_with_menu,
        pivot_mode = cfg.pivot_mode,
        rr3_higher_prio_on_top = cfg.rr3_higher_prio_on_top,
        offset_x = cfg.offset_x,
        offset_y = cfg.offset_y,
        input_modality_mode = cfg.input_modality_mode,
        touch_slop_px = cfg.touch_slop_px,
        touch_promotion_guard_frames = cfg.touch_promotion_guard_frames,
        enable_field_touch_access = cfg.enable_field_touch_access,
        field_access_engine = cfg.field_access_engine,
        field_access_center_anchor = cfg.field_access_center_anchor,
        field_access_only_live = cfg.field_access_only_live,
        enable_rr3_subscreen_touch = cfg.enable_rr3_subscreen_touch,
        rr3_touch_higher_z_on_top = cfg.rr3_touch_higher_z_on_top,
        enable_custom_keybinds = cfg.enable_custom_keybinds,
        override_game_mkb = cfg.override_game_mkb,
        context_switch_guard = cfg.context_switch_guard,
        keybinds = cfg.keybinds,
    }
    local ok = pcall(function()
        json.dump_file(CONFIG_PATH, data)
    end)
    if ok then
        config_status_msg = "Saved to reframework/data/" .. CONFIG_PATH
    else
        config_status_msg = "Save failed!"
    end
end

local function load_config()
    local ok, data = pcall(function()
        return json.load_file(CONFIG_PATH)
    end)
    if not ok or type(data) ~= "table" then
        rebuild_bound_keys()
        return
    end
    local scalar_keys = {
        "enabled", "enable_custom_screen", "enable_choice_dialogs", "enable_dialog_advance",
        "hover_moves_cursor", "right_click_cancel", "middle_click_info", "show_custom_cursor",
        "debug_overlay", "allow_click_with_menu", "pivot_mode", "rr3_higher_prio_on_top",
        "offset_x", "offset_y", "input_modality_mode", "touch_slop_px",
        "touch_promotion_guard_frames", "enable_field_touch_access", "field_access_engine",
        "field_access_center_anchor", "field_access_only_live", "enable_rr3_subscreen_touch", "rr3_touch_higher_z_on_top",
        "enable_custom_keybinds", "override_game_mkb", "context_switch_guard",
    }
    local loaded_ver = type(data.config_version) == "number" and data.config_version or 1
    for _, k in ipairs(scalar_keys) do
        if data[k] ~= nil and type(data[k]) == type(cfg[k]) then
            if k == "field_access_center_anchor" and loaded_ver < 3 then
                -- Migrate v2 default (false) to verified center anchor (true)
                cfg[k] = true
            else
                cfg[k] = data[k]
            end
        end
    end
    if type(data.keybinds) == "table" then
        for act_id, pair in pairs(cfg.keybinds) do
            local saved = data.keybinds[act_id]
            if type(saved) == "table" then
                if type(saved[1]) == "string" and KEY_BY_ID[saved[1]] then
                    pair[1] = saved[1]
                end
                if type(saved[2]) == "string" and KEY_BY_ID[saved[2]] then
                    pair[2] = saved[2]
                end
            end
        end
    end
    rebuild_bound_keys()
    config_status_msg = "Loaded reframework/data/" .. CONFIG_PATH
end

load_config()

-- app.MessageData.Command values for choices
local CMD_SELECT_SET = {
    [21] = true,  -- sel2row
    [22] = true,  -- sel2column
    [23] = true,  -- sel3
    [24] = true,  -- sel4
    [25] = true,  -- sel_select1
    [26] = true,  -- sel_select2
    [27] = true,  -- sel_select3
    [28] = true,  -- sel_select4
    [29] = true,  -- sel_select5
    [30] = true,  -- sel_select6
    [31] = true,  -- sel_select7
    [32] = true,  -- sel_select8
    [33] = true,  -- sel1
    [196] = true, -- sel2row2
    [197] = true, -- sel2column2
    [198] = true, -- sel4column
    [461] = true, -- select (RR3 inline / popup)
    [471] = true, -- select2 (RR3 cMsgSelect popup: Support Use / Noise Change / etc.)
    [514] = true, -- sel2row_se_off
}

-- ============================================================================
-- Cached Type Definitions & Methods
-- ============================================================================
local td_ga          = sdk.find_type_definition("app.GA")
local td_ace_ga      = sdk.find_type_definition("ace.AceGA")
local td_mouse       = sdk.find_type_definition("via.hid.Mouse")
local td_keyboard    = sdk.find_type_definition("via.hid.Keyboard")
local td_scene_mgr   = sdk.find_type_definition("via.SceneManager")
local td_point       = sdk.find_type_definition("via.Point")
local td_mkb_ingame  = sdk.find_type_definition("app.cMkbIngameInput")
local td_rr3_prm_touch = sdk.find_type_definition("app.rr3.cSubscrnPrmTouch")
local td_rr3_pop_numkey = sdk.find_type_definition("app.rr3.cSubscrnPopNumkey")
local td_rr3_pop_folder = sdk.find_type_definition("app.rr3.cSubscrnPopFolder")

local fn_get_ingame_mgr = td_ga and td_ga:get_method("get_IngameManager")
local fn_get_rr12_gsys  = td_ga and td_ga:get_method("get_RR12GSYS")
local fn_get_rr3_gsys   = td_ga and td_ga:get_method("get_RR3GSYS")
local fn_get_rr_text    = td_ga and td_ga:get_method("get_RRTextManager")
local fn_get_input      = td_ga and td_ga:get_method("get_Input")
local fn_get_ace_mkb    = td_ace_ga and td_ace_ga:get_method("get_MouseKeyboard")
local fn_get_ace_touch  = td_ace_ga and td_ace_ga:get_method("get_TouchInput")

local fn_mouse_device   = td_mouse and td_mouse:get_method("get_Device")
local fn_mouse_merged   = td_mouse and td_mouse:get_method("get_MergedDevice")
local fn_mouse_view_pos = td_mouse and td_mouse:get_method("get_ViewCursorPosition")
local fn_kb_device      = td_keyboard and td_keyboard:get_method("get_Device")
local fn_kb_merged      = td_keyboard and td_keyboard:get_method("get_MergedDevice")
local fn_main_view      = td_scene_mgr and td_scene_mgr:get_method("get_MainView")

-- ============================================================================
-- Runtime State
-- ============================================================================
local state = {
    focused = false,
    resume_frame = 0,
    active_game = "None",       -- "RR1" | "RR2" | "RR3" | "None"
    active_mode = "None",       -- "Custom" | "Choice" | "Dialog" | "None"
    in_custom_select = false,
    in_choice_dialog = false,
    in_dialog_wait = false,
    last_custom_frame = -100,
    last_choice_frame = -100,
    last_dialog_frame = -100,
    last_minigame_frame = -100,
    minigame_hit = false,
    frame_count = 0,

    -- Mouse state (window pixels)
    mx = 0.0,
    my = 0.0,
    prev_mx = 0.0,
    prev_my = 0.0,
    mouse_moved = false,
    win_w = 1920.0,
    win_h = 1080.0,

    -- Live mouse button states for rising-edge detection
    prev_down_l = false,
    prev_down_r = false,
    prev_down_m = false,
    curr_down_l = false,
    curr_down_r = false,
    curr_down_m = false,

    -- Latched clicks (consumed inside game logic hooks; auto-expire after 1 frame to prevent ghost clicks!)
    pending_lclick = false,
    pending_rclick = false,
    pending_mclick = false,
    pending_lclick_frame = -100,
    pending_rclick_frame = -100,
    pending_mclick_frame = -100,

    -- Dual screen rects in window pixels (0 = Main/Top 2DA, 1 = Sub/Bottom 2DB)
    main_rect = nil,
    sub_rect = nil,
    nds_x = -1.0,
    nds_y = -1.0,
    in_sub = false,

    -- Debug / hitbox snapshots & diagnostics
    custom_hitboxes = {},       -- NDS coords on SubScreen
    choice_hitboxes = {},       -- Window px coords (can be on Main or Sub screen)
    field_access_hitboxes = {}, -- Window px coords for SF1/SF2 cTouchAccessManager
    rr3_touch_hitboxes = {},    -- Window px coords for SF3 cSubscrnPrmTouch / PopFinger / PopNumkey
    rr3_touch_hit = nil,        -- Top Z-order cSubscrnPrmTouch hit this frame
    rr3_subscrn_active = false,
    last_rr3_sub_frame = -100,
    last_field_access_frame = -100,
    last_rr3_finger_frame = -100,
    last_rr3_numkey_frame = -100,
    choice_engine = 1,          -- 0 = Main, 1 = Sub
    hovered_id = nil,
    hovered_choice_label = nil,
    debug_info = {},
    clicks_blocked_by_ui = false,
    click_count_l = 0,
    click_count_r = 0,
    click_count_m = 0,
    injected_count = 0,
    pad_read_trg_hits = 0,
    pad_read_on_hits = 0,
    makepad_hits = 0,
    last_hid_mask = 0,
    last_ace_src = "none",
    last_choice_debug = "",
    last_msg_debug = "",
}

-- Unified Dual-Modality Pointer State (Buxton 3-State: Mouse State 1<->2 vs Touch State 0<->2)
local pointer = {
    type = "mouse",             -- "mouse" | "touch"
    x = 0.0,
    y = 0.0,
    prev_x = 0.0,
    prev_y = 0.0,
    down = false,
    prev_down = false,
    trig = false,
    rel = false,
    moved = false,
    down_x = 0.0,
    down_y = 0.0,
    drag_dx = 0.0,
    drag_dy = 0.0,
    is_dragging = false,
    hold_frames = 0,
    last_touch_frame = -100,
    last_mouse_frame = -100,
    native_touch_seen = false,
    native_touch_src = "none",
    promoted_suppressed = 0,
}

-- Native Touch Event Latch (populated by ace.cTouchInputInfo.onTouchEvent hook + polling)
local native_touch = {
    down = false,
    prev_down = false,
    trig_latch = false,
    rel_latch = false,
    x = 0.0,
    y = 0.0,
    has_pos = false,
    last_event_frame = -100,
}

-- SF1/SF2 Field Touch Access Trigger (app.cTouchAccessManager)
local field_access_trig = {
    active = false,
    matched_once = false,
    matched_frame = -100,
    id = 0,
    touch_id = 0,
    access_type = 0,
    armed_frame = -100,
    trigger_bit = KEY_A,        -- verified in SF1/SF2: DS KEY_A triggers cTouchAccessManager.IsTouchCheck sweep
    calls = 0,
    matches = 0,
    orig_true = 0,
    last_click = "none",
    last_call = "none",
    last_orig_true = "none",
}
do
    local launcher = sdk.find_type_definition("app.Launcher")
    field_access_trig.get_game_type = launcher and launcher:get_method("getGameType")
end

-- SF3 Numkey & Fingerprint Popup Hitboxes Snapshot + Diagnostics
local rr3_numkey_state = {
    boxes = {},
    hit = nil,
    finger_box = nil,
}

local rr3_diag = {
    sub_ctrl_calls = 0,
    sub_popup_wait_calls = 0,
    sub_popup_menu_calls = 0,
    works_count = 0,
    prm_total = 0,
    prm_touch = 0,
    prm_enabled = 0,
    finger_calls = 0,
    numkey_calls = 0,
    kw_idx = -1,
    menu_idx = -1,
    noise_idx = -1,
    indices_probed = false,
    last_click = "none",
}

local rr12_custom_diag = {
    game = "None",
    rno1 = -1,
    rno2 = -1,
    rno3 = -1,
    cursor_idx = -1,
    cursor_line = -1,
    select_num = 0,
    select_icon_id = -1,
    select_card_id = 0,
    roulette_id = -1,
    roulette_cnt = 0,
    brother_id = -1,
    best_combo_id = 0,
    star_or_tribe = "",
    move_calls = 0,
    select_key_calls = 0,
    last_frame = -100,
    last_action = "none",
    icons_text = "",
    card_list_text = "",
}

-- Gameplay Context Tracker (for granular Battle / Field / Menu keybind routing)
local ctx = {
    current = "MENU",           -- "BATTLE" | "FIELD" | "MENU"
    prev = "MENU",
    source = "fallback",        -- diagnostic tag explaining why this context was chosen
    battle_game = "None",
    last_battle_frame = -100,
    last_battle_pause_frame = -100,
    last_custom_any_frame = -100,
    last_result_frame = -100,
    last_field_frame = -100,
    last_submenu_frame = -100,
    last_custom_mask = 0,
    last_pad_orig = 0,
    mkb_suppressed_count = 0,
    cached_mkb_ingame_addr = 0,
}

-- Unified Keybind Input State (Keyboard + Mouse buttons + Wheel pulses + Anti-misfire lock)
local kb_state = {
    down = {},                  -- [key_id] = bool (currently held or triggered this frame)
    prev_down = {},             -- [key_id] = bool (previous frame, used for rebind rising-edge)
    wheel_until = {             -- frame deadline for 2-frame wheel pulses
        WHEEL_UP = -1,
        WHEEL_DOWN = -1,
    },
    locked = {},                -- [key_id] = true while waiting for release after context switch
    last_wheel_delta = 0.0,
    scroll_steps = 0,
}

-- Interactive Click-to-Rebind State Machine
local rebind = {
    active = false,
    stage = "IDLE",             -- "IDLE" | "WAIT_RELEASE" | "LISTENING"
    action_id = nil,
    action_label = "",
    slot = 1,                   -- 1 = Primary, 2 = Secondary
    start_frame = 0,
}

-- Scoped pad injection (for Custom Screen hook)
local pad_inject = {
    active = false,
    mask = 0,
    restore_list = {},
}

-- Hardware-level 1-frame DS button pulse (injected into cPad.makePad & PadReadDS & RRTextManager)
local ds_pulse = {
    mask = 0,
    fired_frame = -1,
    armed_frame = -1,
}

-- ============================================================================
-- Helpers
-- ============================================================================
local function safe_call(obj, method_name, ...)
    if not obj then return nil end
    local ok, res = pcall(function(...)
        return obj:call(method_name, ...)
    end, ...)
    if ok then return res end
    return nil
end

local function safe_field(obj, field_name)
    if not obj then return nil end
    local ok, res = pcall(function()
        return obj:get_field(field_name)
    end)
    if ok then return res end
    return nil
end

local function safe_set_field(obj, field_name, val)
    if not obj then return false end
    local ok = pcall(function()
        obj:set_field(field_name, val)
    end)
    return ok
end

local function write_ref_u32(ptr_arg, val)
    if not ptr_arg then return false end
    local ok = pcall(function()
        local vt = sdk.to_valuetype(ptr_arg, "System.UInt32")
        if vt then
            vt:set_field("m_value", val)
        end
    end)
    return ok
end

local function should_hover_move_cursor()
    return cfg.hover_moves_cursor and (pointer.type == "mouse") and pointer.moved
end

local function nds_rect_to_window(engine_id, nx, ny, nw, nh)
    local r = (engine_id == 0) and state.main_rect or state.sub_rect
    if not r or r.w <= 1 or r.h <= 1 then return nil end
    local wx = r.x + (nx / NDS_W) * r.w
    local wy = r.y + (ny / NDS_H) * r.h
    local ww = (nw / NDS_W) * r.w
    local wh = (nh / NDS_H) * r.h
    return wx, wy, ww, wh
end

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= (x + w) and py >= y and py <= (y + h)
end

local function read_vec(v)
    if not v then return nil end
    local ok, x, y, z = pcall(function()
        return v.x, v.y, v.z
    end)
    if ok and x ~= nil and y ~= nil then
        return x, y, z or 0.0
    end
    return nil
end

local function read_size(s)
    if not s then return nil end
    local ok, w, h = pcall(function()
        return s.w, s.h
    end)
    if ok and w ~= nil and h ~= nil then
        return w, h
    end
    return nil
end

local function get_virtual_to_window_transform(win_w, win_h)
    local scale_x = win_w / VIRTUAL_W
    local scale_y = win_h / VIRTUAL_H
    local scale = math.min(scale_x, scale_y)
    local off_x = (win_w - VIRTUAL_W * scale) * 0.5
    local off_y = (win_h - VIRTUAL_H * scale) * 0.5
    return off_x, off_y, scale
end

-- ============================================================================
-- Dual Screen Rect Calculation (Main 2DA & Sub 2DB)
-- ============================================================================
local function compute_panel_rect(gui_screen, is_sub)
    if not gui_screen then return nil end
    local panel = safe_field(gui_screen, is_sub and "_PanelSub" or "_PanelMain")
    local tex   = safe_call(gui_screen, is_sub and "get__TexSub" or "get__TexMain")

    local p_pos_x, p_pos_y = nil, nil
    local p_scl_x, p_scl_y = 1.0, 1.0
    local p_vis = true
    if panel then
        local vis_var = safe_field(panel, "Visible")
        if vis_var then
            local v = safe_call(vis_var, "get_Value")
            if v ~= nil then p_vis = v end
        end
        local pos_var = safe_field(panel, "Position")
        if pos_var then
            p_pos_x, p_pos_y = read_vec(safe_call(pos_var, "get_Value"))
        end
        local scl_var = safe_field(panel, "Scale")
        if scl_var then
            local sx, sy = read_vec(safe_call(scl_var, "get_Value"))
            if sx and sy then p_scl_x, p_scl_y = sx, sy end
        end
    end

    local t_gx, t_gy = nil, nil
    local t_w, t_h = nil, nil
    if tex then
        t_gx, t_gy = read_vec(safe_call(tex, "get_GlobalPosition"))
        t_w, t_h = read_size(safe_call(tex, "get_Size"))
    end

    if is_sub then
        state.debug_info.panel_vis = p_vis
        state.debug_info.panel_pos = p_pos_x and string.format("%.1f, %.1f", p_pos_x, p_pos_y) or "nil"
        state.debug_info.panel_scl = string.format("%.3f, %.3f", p_scl_x, p_scl_y)
        state.debug_info.tex_gpos  = t_gx and string.format("%.1f, %.1f", t_gx, t_gy) or "nil"
        state.debug_info.tex_size  = t_w and string.format("%.1f x %.1f", t_w, t_h) or "nil"
    end

    if not p_vis then return nil end

    local base_w = t_w or BASE_SCREEN_W
    local base_h = t_h or BASE_SCREEN_H
    local vw = base_w * p_scl_x
    local vh = base_h * p_scl_y
    local ax = t_gx or p_pos_x
    local ay = t_gy or p_pos_y
    if not ax or not ay then return nil end

    local vx, vy
    if cfg.pivot_mode == 1 then
        vx, vy = ax, ay
    else
        vx, vy = ax - vw * 0.5, ay - vh * 0.5
    end

    vx = vx + cfg.offset_x
    vy = vy + cfg.offset_y

    local off_x, off_y, scale = get_virtual_to_window_transform(state.win_w, state.win_h)
    return {
        x = off_x + vx * scale,
        y = off_y + vy * scale,
        w = vw * scale,
        h = vh * scale,
        vx = vx,
        vy = vy,
        vw = vw,
        vh = vh,
    }
end

local function update_screen_rects()
    state.main_rect = nil
    state.sub_rect = nil
    if not fn_get_ingame_mgr then return end
    local ok_mgr, ingame_mgr = pcall(function() return fn_get_ingame_mgr:call(nil) end)
    if not ok_mgr or not ingame_mgr then return end

    local gui_screen = safe_field(ingame_mgr, "_GUIIngameScreen")
    if not gui_screen then return end

    state.main_rect = compute_panel_rect(gui_screen, false)
    state.sub_rect  = compute_panel_rect(gui_screen, true)
end

-- Get screen rect and mouse mapping for engine_id (0 = Main/2DA, 1 = Sub/2DB)
local function get_screen_mouse_coords(engine_id)
    local r = (engine_id == 0) and state.main_rect or state.sub_rect
    if not r or r.w <= 1 or r.h <= 1 then
        return nil, false, -1.0, -1.0, -1.0, -1.0
    end
    local u = (state.mx - r.x) / r.w
    local v = (state.my - r.y) / r.h
    local inside = (u >= 0.0 and u <= 1.0 and v >= 0.0 and v <= 1.0)
    return r, inside, u, v, u * NDS_W, v * NDS_H
end

-- ============================================================================
-- Multi-Source Mouse & Keyboard Polling + Context-Split Keybind Engine (v0.6)
-- ============================================================================
local function format_ds_mask(mask)
    if not mask or mask == 0 then return "none" end
    local parts = {}
    if (mask & KEY_A) ~= 0 then table.insert(parts, "A") end
    if (mask & KEY_B) ~= 0 then table.insert(parts, "B") end
    if (mask & KEY_X) ~= 0 then table.insert(parts, "X") end
    if (mask & KEY_Y) ~= 0 then table.insert(parts, "Y") end
    if (mask & KEY_L) ~= 0 then table.insert(parts, "L") end
    if (mask & KEY_R) ~= 0 then table.insert(parts, "R") end
    if (mask & KEY_UP) ~= 0 then table.insert(parts, "UP") end
    if (mask & KEY_DOWN) ~= 0 then table.insert(parts, "DOWN") end
    if (mask & KEY_LEFT) ~= 0 then table.insert(parts, "LEFT") end
    if (mask & KEY_RIGHT) ~= 0 then table.insert(parts, "RIGHT") end
    if (mask & KEY_START) ~= 0 then table.insert(parts, "START") end
    if (mask & KEY_SELECT) ~= 0 then table.insert(parts, "SELECT") end
    return table.concat(parts, "+")
end

local function is_key_active(key_id)
    local kd = KEY_BY_ID[key_id]
    if not kd or kd.id == "NONE" then return false end
    if kd.is_wheel then
        return kb_state.down[key_id] == true or (kb_state.wheel_until[key_id] or -1) >= state.frame_count
    end
    return kb_state.down[key_id] == true
end

local function get_key_ds_bits_in_context(key_id, ctx_name)
    local actions = CONTEXT_ACTIONS[ctx_name]
    if not actions then return 0 end
    local bits = 0
    for _, act in ipairs(actions) do
        local pair = cfg.keybinds[act.id]
        if pair and (pair[1] == key_id or pair[2] == key_id) then
            bits = bits | act.ds_bit
        end
    end
    return bits
end

local function refresh_cached_mkb_ingame_addr()
    if not fn_get_input then return end
    local ok_i, input_mgr = pcall(function() return fn_get_input:call(nil) end)
    if not ok_i or not input_mgr then return end
    local mkb_in = safe_call(input_mgr, "get_MkbIngameInput")
    if mkb_in then
        local ok_a, addr = pcall(function() return mkb_in:get_address() end)
        if ok_a and type(addr) == "number" and addr ~= 0 then
            ctx.cached_mkb_ingame_addr = addr
        end
    end
end

local function poll_unified_mkb_and_mouse()
    local down_l, down_r, down_m = false, false, false
    local trig_l, trig_r, trig_m = false, false, false
    local hid_mask = 0
    local hid_down_mask = 0
    local wheel_delta = 0.0
    local src = "none"

    -- Acquire ace.cMouseKeyboardInfo once
    local mkb = nil
    if fn_get_ace_mkb then
        local ok_m, mkb_mgr = pcall(function() return fn_get_ace_mkb:call(nil) end)
        if ok_m and mkb_mgr then
            mkb = safe_call(mkb_mgr, "get_MainMouseKeyboard")
            if mkb then
                src = "ace"
                if safe_call(mkb, "isOn", ACE_MKB_L_CLICK) then down_l = true end
                if safe_call(mkb, "isOn", ACE_MKB_R_CLICK) then down_r = true end
                if safe_call(mkb, "isOn", ACE_MKB_C_CLICK) then down_m = true end
                if safe_call(mkb, "isTrigger", ACE_MKB_L_CLICK) then trig_l = true end
                if safe_call(mkb, "isTrigger", ACE_MKB_R_CLICK) then trig_r = true end
                if safe_call(mkb, "isTrigger", ACE_MKB_C_CLICK) then trig_m = true end
                local wd = safe_call(mkb, "get_MouseWheelDelta")
                if type(wd) == "number" then
                    wheel_delta = wd
                end
            end
        end
    end

    -- Acquire via.hid.MouseDevice button bitmasks (covers M1..M5 + Wheel Up/Down)
    local function poll_hid_mouse(fn)
        if not fn then return end
        local ok_d, dev = pcall(function() return fn:call(nil) end)
        if not ok_d or not dev then return end

        local btn = safe_call(dev, "get_Button")
        if type(btn) == "number" then
            hid_mask = hid_mask | btn
            if (btn & HID_BTN_L) ~= 0 then down_l = true end
            if (btn & HID_BTN_R) ~= 0 then down_r = true end
            if (btn & HID_BTN_M) ~= 0 then down_m = true end
        end

        local bdown = safe_call(dev, "get_ButtonDown")
        if type(bdown) == "number" then
            hid_down_mask = hid_down_mask | bdown
            if (bdown & HID_BTN_L) ~= 0 then trig_l = true end
            if (bdown & HID_BTN_R) ~= 0 then trig_r = true end
            if (bdown & HID_BTN_M) ~= 0 then trig_m = true end
        end
    end

    poll_hid_mouse(fn_mouse_merged)
    poll_hid_mouse(fn_mouse_device)

    -- Acquire via.hid.KeyboardDevice fallback once
    local kb_dev = nil
    if fn_kb_merged then
        local ok_k, d = pcall(function() return fn_kb_merged:call(nil) end)
        if ok_k and d then kb_dev = d end
    end
    if not kb_dev and fn_kb_device then
        local ok_k, d = pcall(function() return fn_kb_device:call(nil) end)
        if ok_k and d then kb_dev = d end
    end

    state.last_hid_mask = hid_mask
    state.last_ace_src = src
    kb_state.last_wheel_delta = wheel_delta

    -- Poll either ALL keys (during interactive rebind) or ONLY active bound keys (normal gameplay)
    local keys_to_poll = rebind.active and SCAN_KEY_IDS or active_bound_keys
    local new_down = {}

    for _, kid in ipairs(keys_to_poll) do
        local kd = KEY_BY_ID[kid]
        if kd and kd.id ~= "NONE" then
            local pressed = false
            if kd.is_mouse then
                if kd.id == "M1" then
                    pressed = down_l or trig_l
                elseif kd.id == "M2" then
                    pressed = down_r or trig_r
                elseif kd.id == "M3" then
                    pressed = down_m or trig_m
                elseif kd.id == "WHEEL_UP" then
                    pressed = (wheel_delta > 0.01)
                        or ((hid_mask & HID_BTN_WUP) ~= 0)
                        or ((hid_down_mask & HID_BTN_WUP) ~= 0)
                        or (mkb and (safe_call(mkb, "isOn", ACE_MKB_WHEEL_UP) or safe_call(mkb, "isTrigger", ACE_MKB_WHEEL_UP)) or false)
                    if pressed then
                        kb_state.wheel_until.WHEEL_UP = state.frame_count + 2
                    end
                elseif kd.id == "WHEEL_DOWN" then
                    pressed = (wheel_delta < -0.01)
                        or ((hid_mask & HID_BTN_WDN) ~= 0)
                        or ((hid_down_mask & HID_BTN_WDN) ~= 0)
                        or (mkb and (safe_call(mkb, "isOn", ACE_MKB_WHEEL_DOWN) or safe_call(mkb, "isTrigger", ACE_MKB_WHEEL_DOWN)) or false)
                    if pressed then
                        kb_state.wheel_until.WHEEL_DOWN = state.frame_count + 2
                    end
                else
                    -- Side buttons M4 / M5
                    if kd.mouse_bit and (((hid_mask & kd.mouse_bit) ~= 0) or ((hid_down_mask & kd.mouse_bit) ~= 0)) then
                        pressed = true
                    end
                    if not pressed and mkb and kd.ace and kd.ace >= 0 then
                        if safe_call(mkb, "isOn", kd.ace) or safe_call(mkb, "isTrigger", kd.ace) then
                            pressed = true
                        end
                    end
                end
            else
                -- Keyboard key: check ace.cMouseKeyboardInfo + via.hid.KeyboardDevice fallback
                if mkb and kd.ace and kd.ace >= 0 then
                    if safe_call(mkb, "isOn", kd.ace) or safe_call(mkb, "isTrigger", kd.ace) then
                        pressed = true
                    end
                end
                if not pressed and kb_dev and kd.vk then
                    if safe_call(kb_dev, "isDown", kd.vk) or safe_call(kb_dev, "isTrigger", kd.vk) then
                        pressed = true
                    end
                end
            end
            new_down[kid] = pressed
        end
    end

    -- Save previous frame down state (for rebind rising edge) and update live state
    local prev_down = kb_state.down
    kb_state.prev_down = prev_down
    kb_state.down = new_down

    -- Release any anti-misfire locks once their physical key/button has been released
    for kid, _ in pairs(kb_state.locked) do
        if not is_key_active(kid) then
            kb_state.locked[kid] = nil
        end
    end

    -- Interactive Click-to-Rebind State Machine
    if state.focused and rebind.active then
        if rebind.stage == "WAIT_RELEASE" then
            -- Wait until initial M1 click (and any held button) is released, plus 2 frames minimum
            local any_held = down_l or down_r or down_m
            if not any_held and (state.frame_count >= rebind.start_frame + 2) then
                rebind.stage = "LISTENING"
            end
        elseif rebind.stage == "LISTENING" then
            local captured = nil
            for _, kid in ipairs(SCAN_KEY_IDS) do
                if new_down[kid] and not prev_down[kid] then
                    captured = kid
                    break
                end
            end
            if captured then
                if captured == "ESCAPE" then
                    -- Cancel rebind without changing binding
                    rebind.active = false
                    rebind.stage = "IDLE"
                elseif captured == "DELETE" then
                    if cfg.keybinds[rebind.action_id] then
                        cfg.keybinds[rebind.action_id][rebind.slot] = "NONE"
                        rebuild_bound_keys()
                        save_config()
                    end
                    rebind.active = false
                    rebind.stage = "IDLE"
                else
                    if cfg.keybinds[rebind.action_id] then
                        cfg.keybinds[rebind.action_id][rebind.slot] = captured
                        rebuild_bound_keys()
                        save_config()
                    end
                    rebind.active = false
                    rebind.stage = "IDLE"
                end
            end
        end
    end

    local edge_l = down_l and (not state.prev_down_l)
    local edge_r = down_r and (not state.prev_down_r)
    local edge_m = down_m and (not state.prev_down_m)

    state.prev_down_l = down_l
    state.prev_down_r = down_r
    state.prev_down_m = down_m
    state.curr_down_l = down_l
    state.curr_down_r = down_r
    state.curr_down_m = down_m

    return (trig_l or edge_l), (trig_r or edge_r), (trig_m or edge_m)
end

-- ============================================================================
-- Context Resolver: "BATTLE" | "FIELD" | "MENU" (SF1 / SF2 / SF3)
-- ============================================================================
local function is_text_window_active()
    if not fn_get_rr_text then return false end
    local ok_t, tmgr = pcall(function() return fn_get_rr_text:call(nil) end)
    if not ok_t or not tmgr then return false end
    if safe_call(tmgr, "IsWindowDisp", 0) == true then return true end
    if safe_call(tmgr, "IsWindowDisp", 1) == true then return true end
    return false
end

local function is_ingame_battle3d_screen()
    if not fn_get_ingame_mgr then return true end
    local ok_m, mgr = pcall(function() return fn_get_ingame_mgr:call(nil) end)
    if not ok_m or not mgr then return true end
    local st = safe_call(mgr, "getScreenType")
    if st == nil then return true end
    return st == 0 -- app.IngameScreenType.BATTLE3D
end

local function check_rr12_battle_obj(btl, gname)
    if not btl then return nil, nil end
    if safe_field(btl, "BattleRunFlag") ~= true then return nil, nil end
    local b_rno = safe_field(btl, "mRno")
    if b_rno ~= RR12_BATTLE_RNO_MOVE then return nil, nil end
    local sub_arr = safe_field(btl, "mSubRno")
    local sub0 = sub_arr and safe_call(sub_arr, "get_Item", 0) or nil
    if sub0 == RR12_BATTLE_RNO_MOVE_CUSTOM then
        return "MENU", gname .. "_live_custom"
    elseif sub0 == RR12_BATTLE_RNO_MOVE_BATTLING then
        ctx.battle_game = gname
        return "BATTLE", gname .. "_live_battle"
    else
        return "MENU", gname .. "_battle_other"
    end
end

local function resolve_input_context()
    local fc = state.frame_count

    -- Priority 1: Any modal overlay / dialog / custom screen / pause / result -> MENU
    if state.in_custom_select then
        return "MENU", "custom_select"
    end
    if state.in_choice_dialog then
        return "MENU", "choice_dialog"
    end
    if state.in_dialog_wait then
        return "MENU", "dialog_wait"
    end
    if fc - ctx.last_battle_pause_frame <= 2 then
        return "MENU", "battle_pause"
    end
    if fc - ctx.last_custom_any_frame <= 2 then
        return "MENU", "custom_any"
    end
    if fc - ctx.last_result_frame <= 2 then
        return "MENU", "battle_result"
    end
    if fc - ctx.last_submenu_frame <= 2 then
        return "MENU", "sub_menu"
    end
    if is_text_window_active() then
        return "MENU", "text_window"
    end

    -- Priority 2: Live RR3 PhaseBattle & SubControl Menu check
    if fn_get_rr3_gsys then
        local ok_g, gsys = pcall(function() return fn_get_rr3_gsys:call(nil) end)
        if ok_g and gsys and safe_call(gsys, "get_SystemReady") == true then
            local pb = safe_call(gsys, "get_PhaseBattle")
            if pb and is_ingame_battle3d_screen() then
                if safe_call(pb, "checkMoveCustom") == true then
                    return "MENU", "rr3_live_custom"
                end
                if safe_call(pb, "checkMoveBattle") == true then
                    ctx.battle_game = "RR3"
                    return "BATTLE", "rr3_live_battle"
                end
            end
            local sub_ctrl = safe_call(gsys, "get_SubControl")
            if sub_ctrl then
                local mem = safe_field(sub_ctrl, "mMember")
                local is_menu = mem and safe_field(mem, "mIsMenuNow") or 0
                if is_menu ~= 0 then
                    return "MENU", "rr3_sub_menu"
                end
            end
        end
    end

    -- Priority 3: Live RR1 / RR2 cGame + cBattle check (checks both RR2 and RR1 independently)
    local rr12_live_field = false
    if fn_get_rr12_gsys then
        local ok_g, gsys = pcall(function() return fn_get_rr12_gsys:call(nil) end)
        if ok_g and gsys and safe_call(gsys, "get_SystemReady") == true then
            local game = safe_field(gsys, "S_cGame")
            local rno0 = game and safe_field(game, "mRno0") or nil
            if rno0 == RR12_GAMEMAIN_BATTLE or rno0 == RR12_GAMEMAIN_NETWORK_BATTLE then
                local c2, s2 = check_rr12_battle_obj(safe_field(gsys, "Ex_Battle_RR2"), "RR2")
                if c2 then return c2, s2 end
                local bw = safe_field(gsys, "Ex_BATTLE_WORK")
                local c1, s1 = check_rr12_battle_obj(bw and safe_field(bw, "Battle") or nil, "RR1")
                if c1 then return c1, s1 end
            elseif rno0 == RR12_GAMEMAIN_GAME then
                rr12_live_field = true
            end
        end
    end

    -- Priority 4: Hook-stamped Active Battle fallback
    if fc - ctx.last_battle_frame <= 2 then
        return "BATTLE", "battle_hook"
    end

    -- Priority 5: Field Exploration (RR1 / RR2 / RR3)
    if fc - ctx.last_field_frame <= 2 then
        return "FIELD", "field_hook"
    end
    if rr12_live_field then
        return "FIELD", "rr12_live_field"
    end

    -- Fallback: Title / SubScreen / Folder / Shop / Menus
    return "MENU", "fallback"
end

local function update_context_state()
    local new_ctx, src = resolve_input_context()
    ctx.source = src

    if new_ctx ~= ctx.current then
        local old_ctx = ctx.current
        ctx.prev = old_ctx
        ctx.current = new_ctx

        -- Anti-misfire guard: latch any held key whose DS mapping changed across contexts
        if cfg.context_switch_guard then
            for _, kid in ipairs(active_bound_keys) do
                if is_key_active(kid) then
                    local kd = KEY_BY_ID[kid]
                    local old_bits = get_key_ds_bits_in_context(kid, old_ctx)
                    local new_bits = get_key_ds_bits_in_context(kid, new_ctx)
                    if old_bits ~= new_bits and (old_bits ~= 0 or (kd and kd.is_mouse) or old_ctx == "BATTLE" or new_ctx == "BATTLE") then
                        kb_state.locked[kid] = true
                    end
                end
            end
        end

        -- Discard any stale click latched during BATTLE when entering MENU/Custom
        if old_ctx == "BATTLE" and new_ctx == "MENU" then
            state.pending_lclick = false
            state.pending_rclick = false
            state.pending_mclick = false
        end
    end
end

local function compute_custom_pad_mask()
    if not state.focused or not cfg.enabled or not cfg.enable_custom_keybinds then
        ctx.last_custom_mask = 0
        return 0
    end
    if reframework:is_drawing_ui() or rebind.active then
        ctx.last_custom_mask = 0
        return 0
    end

    -- Refresh live context so mid-frame transitions (e.g. Custom -> Battle) take effect immediately
    update_context_state()
    local cur_ctx = ctx.current
    local actions = CONTEXT_ACTIONS[cur_ctx]
    if not actions then
        ctx.last_custom_mask = 0
        return 0
    end

    -- Determine which mouse buttons are currently claimed by Stylus/Touch UI so they never double-fire
    local touch_guard_active = (pointer.type == "touch")
        or ((state.frame_count - pointer.last_touch_frame) <= cfg.touch_promotion_guard_frames)
    local finger_active = (state.frame_count - state.last_rr3_finger_frame) <= 2
    local numkey_active = (state.frame_count - state.last_rr3_numkey_frame) <= 2
    local field_access_hit = false
    if cfg.enable_field_touch_access and (state.frame_count - state.last_field_access_frame) <= 2 then
        for _, b in ipairs(state.field_access_hitboxes) do
            if b.hit then
                field_access_hit = true
                break
            end
        end
    end

    local stylus_owns_m1 = touch_guard_active
    local stylus_owns_m2 = false
    local stylus_owns_m3 = false
    if cur_ctx == "MENU" then
        if state.in_custom_select and cfg.enable_custom_screen then
            stylus_owns_m1 = true
            stylus_owns_m2 = cfg.right_click_cancel
            stylus_owns_m3 = cfg.middle_click_info
        elseif state.in_choice_dialog and cfg.enable_choice_dialogs then
            stylus_owns_m1 = true
            stylus_owns_m2 = cfg.right_click_cancel
        elseif state.in_dialog_wait and cfg.enable_dialog_advance then
            stylus_owns_m1 = true
        elseif state.frame_count - (state.sf1_menu_frame or -100) <= 1 then
            stylus_owns_m1 = true
            stylus_owns_m2 = cfg.right_click_cancel
        elseif (state.frame_count - state.last_minigame_frame) <= 2 and state.minigame_hit then
            stylus_owns_m1 = true
            stylus_owns_m2 = cfg.right_click_cancel
        elseif cfg.enable_rr3_subscreen_touch and state.in_sub and state.frame_count - (state.rr3_cancel_frame or -100) <= 1 then
            stylus_owns_m1 = true
            stylus_owns_m2 = cfg.right_click_cancel
        elseif cfg.enable_rr3_subscreen_touch and (state.rr3_touch_hit ~= nil or finger_active or numkey_active) then
            stylus_owns_m1 = true
        end
    elseif cur_ctx == "FIELD" then
        if field_access_hit or (cfg.enable_rr3_subscreen_touch and (state.rr3_touch_hit ~= nil or finger_active or numkey_active)) then
            stylus_owns_m1 = true
        end
    end

    local mask = 0
    for _, act in ipairs(actions) do
        local pair = cfg.keybinds[act.id]
        if pair then
            for s = 1, 2 do
                local kid = pair[s]
                if kid and kid ~= "NONE" and not kb_state.locked[kid] then
                    local skip = (kid == "M1" and stylus_owns_m1)
                        or (kid == "M2" and stylus_owns_m2)
                        or (kid == "M3" and stylus_owns_m3)
                    if not skip and is_key_active(kid) then
                        mask = mask | act.ds_bit
                        break
                    end
                end
            end
        end
    end

    ctx.last_custom_mask = mask
    return mask
end

-- ============================================================================
-- Native Touchscreen Polling & Dual-Modality Pointer Arbitration (v0.7)
-- ============================================================================
local function convert_touch_point_to_window(pt)
    if not pt then return nil, nil end
    local ok, tx, ty = pcall(function() return pt.x, pt.y end)
    if not ok or type(tx) ~= "number" or type(ty) ~= "number" then
        return nil, nil
    end
    -- RE Engine TouchScreen positions may be normalized [0..1] or already in window pixels
    if tx >= 0.0 and tx <= 1.01 and ty >= 0.0 and ty <= 1.01 and (tx > 0.0 or ty > 0.0) then
        return tx * state.win_w, ty * state.win_h
    end
    return tx, ty
end

local function poll_native_touch()
    if cfg.input_modality_mode == 3 then
        native_touch.trig_latch = false
        native_touch.rel_latch = false
        return false, false, false, 0.0, 0.0, false
    end

    local t_down = native_touch.down
    local t_trig = native_touch.trig_latch
    local t_rel  = native_touch.rel_latch
    local tx, ty = native_touch.x, native_touch.y
    local has_pos = native_touch.has_pos
    local src = native_touch.last_event_frame == state.frame_count and "event" or "none"

    if fn_get_ace_touch then
        local ok_t, tmgr = pcall(function() return fn_get_ace_touch:call(nil) end)
        if ok_t and tmgr then
            local tinfo = safe_call(tmgr, "get_MainTouchInput")
            if tinfo then
                local on0   = safe_call(tinfo, "isOn", 0) == true
                local trig0 = safe_call(tinfo, "isTrigger", 0) == true
                local rel0  = safe_call(tinfo, "isRelease", 0) == true

                local primary = safe_field(tinfo, "_PrimaryTouchInfo")
                if primary then
                    if safe_call(primary, "get_On") == true then on0 = true end
                    if safe_call(primary, "get_Trigger") == true then trig0 = true end
                    if safe_call(primary, "get_Release") == true then rel0 = true end
                end

                if on0 or trig0 or rel0 then
                    src = (src == "event") and "ace+event" or "ace"
                    t_down = t_down or on0
                    t_trig = t_trig or trig0
                    t_rel  = t_rel  or rel0

                    local px, py = convert_touch_point_to_window(
                        (primary and safe_call(primary, "get_TouchPos"))
                        or safe_call(tinfo, "get_TouchPos")
                        or (primary and safe_call(primary, "get_RawTouchPos"))
                        or safe_call(tinfo, "get_RawTouchPos")
                    )
                    if px and py then
                        tx, ty = px, py
                        has_pos = true
                    end
                end
            end
        end
    end

    -- Clear single-frame event latches after consuming them
    native_touch.trig_latch = false
    native_touch.rel_latch = false

    -- Guard against stuck event state if no update/event arrived for > 6 frames and polling says up
    if (not t_trig) and (state.frame_count - native_touch.last_event_frame > 6) and src == "none" then
        native_touch.down = false
        t_down = false
    end

    local edge_trig = t_down and (not native_touch.prev_down)
    local edge_rel  = (not t_down) and native_touch.prev_down
    native_touch.prev_down = t_down

    if t_down or t_trig or t_rel or edge_trig or edge_rel then
        pointer.native_touch_seen = true
        pointer.native_touch_src = src
    end

    return t_down, (t_trig or edge_trig), (t_rel or edge_rel), tx, ty, has_pos
end

-- ============================================================================
-- Per-Frame Update
-- ============================================================================
do
    local app = sdk.find_type_definition("via.Application")
    local has_focus = app and app:get_method("get_HasFocus")
    function state.has_focus()
        if not has_focus then return true end
        local ok, focused = pcall(function() return has_focus:call(nil) end)
        return ok and focused
    end
end

function kb_state.clear_wheel()
    kb_state.last_wheel_delta = 0
    kb_state.down.WHEEL_UP, kb_state.down.WHEEL_DOWN = false, false
    kb_state.wheel_until.WHEEL_UP, kb_state.wheel_until.WHEEL_DOWN = -1, -1
end

function state.suspend_input()
    state.focused = false
    state.pending_lclick, state.pending_rclick, state.pending_mclick = false, false, false
    pointer.down, pointer.prev_down, pointer.trig, pointer.rel = false, false, false, false
    pointer.moved, pointer.is_dragging, pointer.hold_frames = false, false, 0
    pointer.last_touch_frame = -100
    pointer.cancel_gestures()
    state.scroll_list = nil
    native_touch.down, native_touch.prev_down = false, false
    native_touch.trig_latch, native_touch.rel_latch = false, false
    kb_state.down, kb_state.prev_down, kb_state.locked = {}, {}, {}
    kb_state.scroll_steps = 0
    kb_state.clear_wheel()
    ctx.last_custom_mask, ds_pulse.mask = 0, 0
    field_access_trig.active = false
end

local function poll_mouse_and_screen()
    state.frame_count = state.frame_count + 1

    -- Raw HID continues reporting events while another window has focus.
    if not state.has_focus() then
        if state.focused then state.suspend_input() end
        -- The HID activation click can arrive a couple of frames after focus.
        state.resume_frame = state.frame_count + 4
        return
    end

    -- Keep cached cMkbIngameInput address up to date for fast suppression
    if ctx.cached_mkb_ingame_addr == 0 or (state.frame_count % 60 == 0) then
        refresh_cached_mkb_ingame_addr()
    end

    -- Expire 1-frame DS button pulse AFTER at least one game tick has consumed it (or 2 frames max)
    if ds_pulse.mask ~= 0 then
        if (ds_pulse.fired_frame >= 0 and state.frame_count > ds_pulse.fired_frame)
            or (state.frame_count > ds_pulse.armed_frame + 2) then
            ds_pulse.mask = 0
            ds_pulse.fired_frame = -1
        end
    end

    if state.frame_count - state.last_custom_frame > 3 then
        state.in_custom_select = false
        state.custom_hitboxes = {}
    end
    if state.frame_count - state.last_choice_frame > 3 then
        state.in_choice_dialog = false
        state.choice_hitboxes = {}
        state.hovered_choice_label = nil
    end
    if state.frame_count - state.last_dialog_frame > 3 then
        state.in_dialog_wait = false
    end
    if state.frame_count - state.last_field_access_frame > 3 then
        state.field_access_hitboxes = {}
    end
    if state.frame_count - state.last_rr3_sub_frame > 3 then
        state.rr3_subscrn_active = false
        state.rr3_touch_hitboxes = {}
        state.rr3_touch_hit = nil
    end
    if state.frame_count - state.last_rr3_numkey_frame > 3 then
        rr3_numkey_state.boxes = {}
        rr3_numkey_state.hit = nil
    end
    if state.frame_count - state.last_rr3_finger_frame > 3 then
        rr3_numkey_state.finger_box = nil
    end
    if field_access_trig.active then
        if (field_access_trig.matched_once and state.frame_count > field_access_trig.matched_frame)
            or (state.frame_count - field_access_trig.armed_frame > 4) then
            field_access_trig.active = false
            field_access_trig.matched_once = false
        end
    end

    if state.in_choice_dialog then
        state.active_mode = "Choice"
    elseif state.in_custom_select then
        state.active_mode = "Custom"
    elseif state.rr3_subscrn_active or (state.frame_count - state.last_rr3_finger_frame <= 2) or (state.frame_count - state.last_rr3_numkey_frame <= 2) then
        state.active_mode = "RR3Sub"
    elseif #state.field_access_hitboxes > 0 then
        state.active_mode = "FieldAccess"
    elseif state.in_dialog_wait then
        state.active_mode = "Dialog"
    else
        state.active_mode = "None"
        state.active_game = "None"
        state.hovered_id = nil
    end

    -- Window / View size
    if fn_main_view then
        local ok_v, view = pcall(function() return fn_main_view:call(nil) end)
        if ok_v and view then
            local sz = safe_call(view, "get_Size")
            local w, h = read_size(sz)
            if w and h and w > 0 and h > 0 then
                state.win_w, state.win_h = w, h
            end
        end
    end

    -- Physical mouse cursor position
    local raw_mx, raw_my = nil, nil
    if fn_mouse_view_pos then
        local ok_p, pt = pcall(function() return fn_mouse_view_pos:call(nil) end)
        if ok_p and pt then
            raw_mx, raw_my = pt.x, pt.y
        end
    end
    if not raw_mx then
        local ok_im, mp = pcall(imgui.get_mouse)
        if ok_im and mp then
            raw_mx, raw_my = mp.x, mp.y
        end
    end

    local cl, cr, cm = poll_unified_mkb_and_mouse()
    local t_down, t_trig, t_rel, t_x, t_y, t_has_pos = poll_native_touch()

    -- Discard the activation click and rebase hover before accepting new input.
    if not state.focused then
        pointer.x, pointer.y = raw_mx or pointer.x, raw_my or pointer.y
        state.prev_mx, state.prev_my = pointer.x, pointer.y
        kb_state.clear_wheel()
        for kid, pressed in pairs(kb_state.down) do
            if pressed then kb_state.locked[kid] = true end
        end
        state.focused = state.frame_count >= state.resume_frame
            and not (state.curr_down_l or state.curr_down_r or state.curr_down_m or t_down)
        return
    end

    -- Dual-Modality Pointer Arbitration + Mouse Promotion Guard (Buxton 3-State)
    local native_touch_active = t_down or t_trig or t_rel
    if native_touch_active then
        pointer.last_touch_frame = state.frame_count
    end
    local in_promo_guard = (not native_touch_active)
        and ((state.frame_count - pointer.last_touch_frame) <= cfg.touch_promotion_guard_frames)

    local raw_mouse_moved = false
    if raw_mx and raw_my then
        raw_mouse_moved = (math.abs(raw_mx - state.prev_mx) > 1.5) or (math.abs(raw_my - state.prev_my) > 1.5)
    end

    if cfg.input_modality_mode == 3 then
        pointer.type = "mouse"
    elseif cfg.input_modality_mode == 2 then
        pointer.type = "touch"
    else
        -- Auto Mode: Native Touch wins immediately; Mouse resumes only after promotion guard expires
        if native_touch_active or in_promo_guard then
            pointer.type = "touch"
        elseif raw_mouse_moved or cl or cr or cm then
            pointer.type = "mouse"
            pointer.last_mouse_frame = state.frame_count
        end
    end

    -- Compute unified pointer coordinates & contact state
    local px, py = pointer.x, pointer.y
    if native_touch_active and t_has_pos then
        px, py = t_x, t_y
    elseif (not in_promo_guard) and raw_mx and raw_my then
        px, py = raw_mx, raw_my
    end

    local p_down, p_trig, p_rel
    if native_touch_active then
        p_down, p_trig, p_rel = t_down, t_trig, t_rel
        if cl then
            pointer.promoted_suppressed = pointer.promoted_suppressed + 1
        end
    elseif in_promo_guard then
        -- Suppress Windows touch-to-mouse synthetic M1/release during cooldown
        p_down, p_trig, p_rel = false, false, false
        if cl then
            pointer.promoted_suppressed = pointer.promoted_suppressed + 1
        end
    else
        p_down = state.curr_down_l
        p_trig = cl
        p_rel  = (not p_down) and pointer.prev_down
    end

    pointer.prev_x, pointer.prev_y = pointer.x, pointer.y
    pointer.x, pointer.y = px, py
    pointer.moved = (math.abs(px - pointer.prev_x) > 0.5) or (math.abs(py - pointer.prev_y) > 0.5)
    pointer.prev_down = pointer.down
    pointer.down = p_down
    pointer.trig = p_trig
    pointer.rel  = p_rel

    if p_trig then
        pointer.down_x = px
        pointer.down_y = py
        pointer.drag_dx = 0.0
        pointer.drag_dy = 0.0
        pointer.is_dragging = false
        pointer.hold_frames = 1
    elseif p_down then
        pointer.drag_dx = px - pointer.down_x
        pointer.drag_dy = py - pointer.down_y
        if not pointer.is_dragging then
            local dist_sq = pointer.drag_dx * pointer.drag_dx + pointer.drag_dy * pointer.drag_dy
            if dist_sq >= (cfg.touch_slop_px * cfg.touch_slop_px) then
                pointer.is_dragging = true
            end
        end
        pointer.hold_frames = pointer.hold_frames + 1
    else
        pointer.drag_dx = 0.0
        pointer.drag_dy = 0.0
        pointer.is_dragging = false
        pointer.hold_frames = 0
    end

    -- Keep legacy state.mx/my synced to unified pointer so all existing hitboxes work for both Mouse & Touch
    state.prev_mx, state.prev_my = raw_mx or state.prev_mx, raw_my or state.prev_my
    state.mx, state.my = pointer.x, pointer.y
    state.mouse_moved = pointer.moved

    update_screen_rects()
    local _, in_sub, _, _, nx, ny = get_screen_mouse_coords(1)
    state.in_sub = in_sub
    state.nds_x = nx
    state.nds_y = ny

    local _, in_main, _, _, main_x, main_y = get_screen_mouse_coords(0)
    local in_any_screen = in_sub or in_main

    -- The list handlers run after pad sampling. Claim the raw wheel here
    -- so a single notch cannot also trigger a multi-frame menu key binding.
    local list = state.scroll_list
    if type(list) == "function" then list = list(main_x, nx) end
    kb_state.scroll_steps = 0
    local inside, lx, ly = in_main, main_x, main_y
    if list and list.sub then inside, lx, ly = in_sub, nx, ny end
    if list and state.frame_count - state.scroll_frame <= 1 and inside
        and lx >= list.left and lx <= (list.wheel_right or list.arrow + 8)
        and ly >= list.top and ly <= (list.bottom or math.max(list.top + list.rows * 20, list.down + 9))
        and cfg.enabled and not rebind.active and not reframework:is_drawing_ui() then
        local delta = kb_state.last_wheel_delta
        if math.abs(delta) > 0.01 then
            kb_state.scroll_steps = (delta > 0 and -1 or 1) * math.max(1, math.floor(math.abs(delta) + 0.5))
        elseif kb_state.down.WHEEL_UP or kb_state.down.WHEEL_DOWN then
            kb_state.scroll_steps = kb_state.down.WHEEL_UP and -1 or 1
        end
        kb_state.clear_wheel()
    end

    update_context_state()
    compute_custom_pad_mask()

    local ui_open = reframework:is_drawing_ui()
    local allow_clicks = cfg.enabled and (not rebind.active)
        and (not ui_open or (cfg.allow_click_with_menu and in_any_screen))
    state.clicks_blocked_by_ui = (ui_open and not cfg.allow_click_with_menu)

    -- Expire stale unconsumed clicks after 1 frame so clicking empty space NEVER fires later on hover!
    if state.pending_lclick and (state.frame_count - state.pending_lclick_frame > 1) then
        state.pending_lclick = false
    end
    if state.pending_rclick and (state.frame_count - state.pending_rclick_frame > 1) then
        state.pending_rclick = false
    end
    if state.pending_mclick and (state.frame_count - state.pending_mclick_frame > 1) then
        state.pending_mclick = false
    end

    -- Latch Stylus/Touch triggers when NOT in active Battle (covers MENU & FIELD touch bridges!)
    if allow_clicks and ctx.current ~= "BATTLE" then
        if pointer.trig then
            state.pending_lclick = true
            state.pending_lclick_frame = state.frame_count
            state.click_count_l = state.click_count_l + 1
        end
        if cr and pointer.type == "mouse" then
            state.pending_rclick = true
            state.pending_rclick_frame = state.frame_count
            state.click_count_r = state.click_count_r + 1
        end
        if cm and pointer.type == "mouse" then
            state.pending_mclick = true
            state.pending_mclick_frame = state.frame_count
            state.click_count_m = state.click_count_m + 1
        end
    else
        state.pending_lclick = false
        state.pending_rclick = false
        state.pending_mclick = false
    end
end

-- ============================================================================
-- Helper: Arm 1-Frame DS Button Pulse (cPad.makePad + PadReadDS + RRTextManager)
-- ============================================================================
local function inject_dialog_key(mask, moji_param)
    ds_pulse.mask = ds_pulse.mask | mask
    ds_pulse.armed_frame = state.frame_count
    ds_pulse.fired_frame = -1
    state.injected_count = state.injected_count + 1

    if moji_param then
        local kt = safe_field(moji_param, "mKeyTrg") or 0
        local ko = safe_field(moji_param, "mKeyOn") or 0
        safe_set_field(moji_param, "mKeyTrg", kt | mask)
        safe_set_field(moji_param, "mKeyOn", ko | mask)
    end
    if fn_get_rr_text then
        local ok_t, tmgr = pcall(function() return fn_get_rr_text:call(nil) end)
        if ok_t and tmgr then
            local mp = safe_field(tmgr, "mMojiCommonParam")
            if mp and mp ~= moji_param then
                local kt = safe_field(mp, "mKeyTrg") or 0
                local ko = safe_field(mp, "mKeyOn") or 0
                safe_set_field(mp, "mKeyTrg", kt | mask)
                safe_set_field(mp, "mKeyOn", ko | mask)
            end
        end
    end
end

-- ============================================================================
-- PART 1: Battle Custom Screen (RR1 / RR2 / RR3)
-- ============================================================================
local RR12_DEFAULT_RECTS = {
    [0] = { x = 6,   y = 8,   w = 79,  h = 71 },
    [1] = { x = 89,  y = 8,   w = 79,  h = 71 },
    [2] = { x = 172, y = 8,   w = 79,  h = 71 },
    [3] = { x = 6,   y = 80,  w = 79,  h = 71 },
    [4] = { x = 89,  y = 80,  w = 79,  h = 71 },
    [5] = { x = 172, y = 80,  w = 79,  h = 71 },
    [6] = { x = 192, y = 160, w = 62,  h = 28 }, -- OK (RR2 overrides w=64, h=32)
    [7] = { x = 2,   y = 160, w = 188, h = 28 }, -- CANCEL (RR2 overrides w=186)
}

local function is_rr12_icon_enabled(icon, is_rr2, idx, sel_num)
    -- OK (index 6) can always be pressed, even with 0 cards selected
    if idx == 6 then return true end
    -- CANCEL (index 7) cancels selected cards when sel_num > 0
    if idx == 7 then return (sel_num or 0) > 0 end
    if not icon then return true end

    local px = safe_field(icon, "PosX") or 0
    local py = safe_field(icon, "PosY") or 0
    local en_flag = safe_field(icon, "EnableFlag") or 0
    local st = safe_field(icon, "SelectType") or 0

    -- MMSFLC port does not always populate mCustomIconWork fields; default to enabled
    if en_flag == 0 and st == 0 and px == 0 and py == 0 then
        return true
    end

    local st_ok
    if is_rr2 then
        st_ok = (st ~= RR2_ICON_SEL_DISENABLE)
    else
        st_ok = ((st & (RR1_ICON_SEL_DISENABLE | RR1_ICON_SEL_USED | RR1_ICON_SEL_BLANK)) == 0)
    end
    if en_flag ~= 0 or px == 0 then
        return st_ok
    end
    return false
end

local function is_rr12_card_sliding(custom_obj, is_rr2, card_idx)
    if card_idx < 0 or card_idx > 5 then return false end
    local bcc = safe_field(custom_obj, "_BattleCardCustom")
    if not bcc then return false end
    if is_rr2 then
        return safe_call(bcc, "isSliding", card_idx) == true
    else
        return safe_call(bcc, "isBattleCardSlideing", card_idx) == true
    end
end

local function begin_rr12_pad_inject(custom_obj, mask)
    local kt = safe_field(custom_obj, "mKeyTrg") or 0
    local ko = safe_field(custom_obj, "mKeyOn") or 0
    safe_set_field(custom_obj, "mKeyTrg", kt | mask)
    safe_set_field(custom_obj, "mKeyOn", ko | mask)
    pad_inject.active = true
    pad_inject.mask = mask
    pad_inject.restore_list = {}
    state.injected_count = state.injected_count + 1
    return true
end

local function end_rr12_pad_inject(armed)
    if armed then
        pad_inject.active = false
        pad_inject.mask = 0
    end
end

local function update_rr12_custom_diag(custom_obj, is_rr2)
    rr12_custom_diag.game = is_rr2 and "RR2" or "RR1"
    rr12_custom_diag.rno1 = safe_field(custom_obj, "mRno1") or -1
    rr12_custom_diag.rno2 = safe_field(custom_obj, "mRno2") or -1
    rr12_custom_diag.rno3 = safe_field(custom_obj, "mRno3") or -1
    rr12_custom_diag.cursor_idx = safe_field(custom_obj, "mCursorIndex") or -1
    rr12_custom_diag.cursor_line = safe_field(custom_obj, "mCursorLine") or -1
    rr12_custom_diag.select_num = safe_field(custom_obj, "mSelectNum") or 0
    rr12_custom_diag.select_icon_id = safe_field(custom_obj, "mSelectIconId") or -1
    rr12_custom_diag.select_card_id = safe_field(custom_obj, "mSelectCardId") or 0
    rr12_custom_diag.roulette_id = safe_field(custom_obj, "mSelectRouletteId") or -1
    rr12_custom_diag.roulette_cnt = safe_field(custom_obj, "mRouletteCount") or 0
    rr12_custom_diag.brother_id = safe_field(custom_obj, "mBrotherId") or -1
    rr12_custom_diag.best_combo_id = safe_field(custom_obj, "mBestComboId") or 0
    if is_rr2 then
        rr12_custom_diag.star_or_tribe = string.format("tribe=%s", tostring(safe_field(custom_obj, "mTribeId")))
    else
        rr12_custom_diag.star_or_tribe = string.format("star=%s/%s flg=%s",
            tostring(safe_field(custom_obj, "mStarId")),
            tostring(safe_field(custom_obj, "mSelectStarId")),
            tostring(safe_field(custom_obj, "mStarFlag")))
    end

    local icons = safe_field(custom_obj, "mCustomIconWork")
    if icons then
        local count = safe_call(icons, "get_Length") or 0
        local parts = {}
        for i = 0, math.min(count - 1, 7) do
            local icon = safe_call(icons, "get_Item", i)
            if icon then
                local be = safe_field(icon, "BeFlag") or 0
                local px = safe_field(icon, "PosX") or 0
                local py = safe_field(icon, "PosY") or 0
                local bx = safe_field(icon, "BaseX") or 0
                local by = safe_field(icon, "BaseY") or 0
                local en = safe_field(icon, "EnableFlag") or 0
                local st = safe_field(icon, "SelectType") or 0
                local bstr = (px == 0 and py == 0 and (bx ~= 0 or by ~= 0))
                    and string.format("[%d,%d]", bx, by) or ""
                table.insert(parts, string.format("%d:(%d,%d)%sb%de%dt%d", i, px, py, bstr, be, en, st))
            end
        end
        rr12_custom_diag.icons_text = table.concat(parts, " ")
    else
        rr12_custom_diag.icons_text = "nil"
    end

    local bcc = safe_field(custom_obj, "_BattleCardCustom")
    local card_list = bcc and safe_field(bcc, "_CardList")
    if card_list then
        local vis = safe_call(card_list, "get_ActualVisible")
        local iw, ih = read_size(safe_call(card_list, "get_ItemSize"))
        local cp = safe_call(card_list, "get_ItemControlPoint")
        local items = safe_call(card_list, "get_ItemInstTbl") or safe_call(card_list, "get_Items")
        local n_items = items and (safe_call(items, "get_Length") or 0) or 0
        local p0, p6 = "nil", "nil"
        if items and n_items > 0 then
            local it0 = safe_call(items, "get_Item", 0)
            if it0 then
                local gx, gy = read_vec(safe_call(it0, "get_GlobalPosition"))
                if gx and gy then
                    p0 = string.format("(%.0f,%.0f)", gx, gy)
                end
            end
            if n_items >= 7 then
                local it6 = safe_call(items, "get_Item", 6)
                if it6 then
                    local gx, gy = read_vec(safe_call(it6, "get_GlobalPosition"))
                    if gx and gy then
                        p6 = string.format("(%.0f,%.0f)", gx, gy)
                    end
                end
            end
        end
        rr12_custom_diag.card_list_text = string.format("vis=%s n=%d isz=%.0fx%.0f cp=%s p0=%s p6=%s",
            tostring(vis), n_items, iw or 0, ih or 0, tostring(cp), p0, p6)
    else
        rr12_custom_diag.card_list_text = "none"
    end

    rr12_custom_diag.last_frame = state.frame_count
end

local function build_rr12_hitboxes(custom_obj, is_rr2)
    local boxes = {}
    local sel_num = safe_field(custom_obj, "mSelectNum") or 0
    local icons = safe_field(custom_obj, "mCustomIconWork")
    local count = icons and (safe_call(icons, "get_Length") or 0) or 0
    local ok_w = is_rr2 and 64 or 62
    local ok_h = is_rr2 and 32 or 28
    local cancel_w = is_rr2 and 186 or 190
    local cancel_h = 28

    for i = 0, 7 do
        local icon = (icons and i < count) and safe_call(icons, "get_Item", i) or nil
        local be_flag = icon and (safe_field(icon, "BeFlag") or 0) or 0
        local en_flag = icon and (safe_field(icon, "EnableFlag") or 0) or 0
        local sel_type = icon and (safe_field(icon, "SelectType") or 0) or 0
        local px = icon and (safe_field(icon, "PosX") or 0) or 0
        local py = icon and (safe_field(icon, "PosY") or 0) or 0
        local bx = icon and (safe_field(icon, "BaseX") or 0) or 0
        local by = icon and (safe_field(icon, "BaseY") or 0) or 0
        local def = RR12_DEFAULT_RECTS[i]

        local rx, ry, src
        if i <= 5 then
            -- Cards 0..5: use BaseX/BaseY first (PosX/PosY can hold stale/sliding coords like C1 overlapping C2)
            if (bx > 0 or by > 0) and bx < NDS_W and by < NDS_H then
                rx, ry, src = bx, by, "base"
            else
                rx, ry, src = def.x, def.y, "fb"
            end
        else
            if (px > 0 or py > 0) and px < NDS_W and py < NDS_H then
                rx, ry, src = px, py, "pos"
            elseif (bx > 0 or by > 0) and bx < NDS_W and by < NDS_H then
                rx, ry, src = bx, by, "base"
            else
                rx, ry, src = def.x, def.y, "fb"
            end
        end

        local w, h, label
        if i <= 5 then
            if src == "fb" then
                w, h = def.w, def.h
            else
                w, h = 80, 70
            end
            label = string.format("C%d[%s](e%d/t%d)", i + 1, src, en_flag, sel_type)
        elseif i == 6 then
            w, h = ok_w, ok_h
            label = string.format("OK[%s](e%d)", src, en_flag)
        else
            w, h = cancel_w, cancel_h
            label = string.format("CANCEL[%s](s%d)", src, sel_num)
        end

        table.insert(boxes, {
            id = i,
            label = label,
            x = rx,
            y = ry,
            w = w,
            h = h,
            enabled = is_rr12_icon_enabled(icon, is_rr2, i, sel_num),
            be_flag = be_flag,
            en_flag = en_flag,
            select_type = sel_type,
            prio = i,
        })
    end
    return boxes
end

local function find_hit_rr12(boxes, nx, ny)
    if not state.in_sub then return nil end
    for _, b in ipairs(boxes) do
        if nx >= b.x and nx < (b.x + b.w) and ny >= b.y and ny < (b.y + b.h) then
            return b
        end
    end
    return nil
end

local function handle_rr12_custom_select_pre(custom_obj, is_rr2)
    rr12_custom_diag.select_key_calls = rr12_custom_diag.select_key_calls + 1
    if not cfg.enabled or not cfg.enable_custom_screen then return false end
    local rno1 = safe_field(custom_obj, "mRno1")
    if rno1 ~= RR12_RNO1_SELECT then return false end

    state.active_game = is_rr2 and "RR2" or "RR1"
    state.in_custom_select = true
    state.last_custom_frame = state.frame_count

    local boxes = build_rr12_hitboxes(custom_obj, is_rr2)
    state.custom_hitboxes = boxes

    local hit = find_hit_rr12(boxes, state.nds_x, state.nds_y)
    state.hovered_id = hit and hit.id or nil

    local cur_idx = safe_field(custom_obj, "mCursorIndex")
    if hit and hit.id <= 6 and should_hover_move_cursor() and cur_idx ~= hit.id then
        safe_set_field(custom_obj, "mCursorIndex", hit.id)
        safe_call(custom_obj, "setCustomCursorLineIndex")
        safe_call(custom_obj, "transCustomSelectCursor")
    end

    local armed = false
    if state.pending_lclick then
        state.pending_lclick = false
        if hit then
            if hit.id <= 5 then
                local sld = is_rr12_card_sliding(custom_obj, is_rr2, hit.id)
                safe_set_field(custom_obj, "mCursorIndex", hit.id)
                safe_call(custom_obj, "setCustomCursorLineIndex")
                safe_call(custom_obj, "transCustomSelectCursor")
                armed = begin_rr12_pad_inject(custom_obj, KEY_A)
                rr12_custom_diag.last_action = string.format("Select C%d en=%s sld=%s",
                    hit.id + 1, tostring(hit.enabled), tostring(sld))
            elseif hit.id == 6 then
                safe_set_field(custom_obj, "mCursorIndex", hit.id)
                safe_call(custom_obj, "setCustomCursorLineIndex")
                safe_call(custom_obj, "transCustomSelectCursor")
                armed = begin_rr12_pad_inject(custom_obj, KEY_A)
                rr12_custom_diag.last_action = "OK"
            elseif hit.id == 7 then
                local sel_num = safe_field(custom_obj, "mSelectNum") or 0
                if sel_num > 0 then
                    armed = begin_rr12_pad_inject(custom_obj, KEY_B)
                    rr12_custom_diag.last_action = "CANCEL(B) sel=" .. tostring(sel_num)
                elseif hit.enabled then
                    safe_set_field(custom_obj, "mCursorIndex", hit.id)
                    safe_call(custom_obj, "setCustomCursorLineIndex")
                    safe_call(custom_obj, "transCustomSelectCursor")
                    armed = begin_rr12_pad_inject(custom_obj, KEY_A)
                    rr12_custom_diag.last_action = "CANCEL(A) sel=0"
                end
            end
        end
    elseif state.pending_rclick then
        state.pending_rclick = false
        if cfg.right_click_cancel and state.in_sub then
            armed = begin_rr12_pad_inject(custom_obj, KEY_B)
            rr12_custom_diag.last_action = "RClick(B)"
        end
    elseif state.pending_mclick then
        state.pending_mclick = false
        if cfg.middle_click_info and hit and hit.id <= 5 then
            safe_set_field(custom_obj, "mCursorIndex", hit.id)
            safe_call(custom_obj, "setCustomCursorLineIndex")
            safe_call(custom_obj, "transCustomSelectCursor")
            armed = begin_rr12_pad_inject(custom_obj, KEY_Y)
            rr12_custom_diag.last_action = "MClickInfo(Y) C" .. (hit.id + 1)
        end
    end

    return armed
end

local function handle_rr12_custom_select_post(armed)
    end_rr12_pad_inject(armed)
end

local function handle_rr12_custom_move_pre(custom_obj, is_rr2)
    rr12_custom_diag.move_calls = rr12_custom_diag.move_calls + 1
    update_rr12_custom_diag(custom_obj, is_rr2)
    if not cfg.enabled or not cfg.enable_custom_screen then return false end

    local rno1 = safe_field(custom_obj, "mRno1") or -1
    local rno2 = safe_field(custom_obj, "mRno2") or -1
    local game_name = is_rr2 and "RR2" or "RR1"

    if rno1 == RR12_RNO1_CARD_INFO then
        state.active_game = game_name
        state.in_custom_select = true
        state.last_custom_frame = state.frame_count
        state.custom_hitboxes = {
            { id = 100, label = "TAP TO CLOSE INFO (B)", x = 0, y = 0, w = NDS_W, h = NDS_H, enabled = true, prio = 1 },
        }
        state.hovered_id = state.in_sub and 100 or nil
        if (state.pending_lclick or (state.pending_rclick and cfg.right_click_cancel)) and state.in_sub then
            state.pending_lclick = false
            state.pending_rclick = false
            rr12_custom_diag.last_action = "CardInfo Close(B)"
            return begin_rr12_pad_inject(custom_obj, KEY_B)
        end
    elseif rno1 == RR12_RNO1_ESCAPE1 and rno2 == RR12_RNO2_ESCAPE1_DISENABLE and (not state.in_choice_dialog) then
        state.active_game = game_name
        state.in_custom_select = true
        state.last_custom_frame = state.frame_count
        state.custom_hitboxes = {
            { id = 101, label = "TAP TO CONTINUE (A)", x = 0, y = 0, w = NDS_W, h = NDS_H, enabled = true, prio = 1 },
        }
        state.hovered_id = state.in_sub and 101 or nil
        local _, in_main = get_screen_mouse_coords(0)
        if state.pending_lclick and (state.in_sub or in_main) then
            state.pending_lclick = false
            rr12_custom_diag.last_action = "EscapeDisenable(A)"
            return begin_rr12_pad_inject(custom_obj, KEY_A)
        end
    elseif rno1 == RR12_RNO1_SELECT_BROTHER then
        state.active_game = game_name
        state.in_custom_select = true
        state.last_custom_frame = state.frame_count
        if rno2 == RR12_RNO2_BROTHER_ROULETTE then
            state.custom_hitboxes = {
                { id = 102, label = "TAP TO STOP ROULETTE (A)", x = 0, y = 0, w = NDS_W, h = NDS_H, enabled = true, prio = 1 },
            }
            state.hovered_id = state.in_sub and 102 or nil
            if state.pending_lclick and state.in_sub then
                state.pending_lclick = false
                rr12_custom_diag.last_action = "StopRoulette(A)"
                return begin_rr12_pad_inject(custom_obj, KEY_A)
            end
        else
            state.custom_hitboxes = build_rr12_hitboxes(custom_obj, is_rr2)
            local hit = find_hit_rr12(state.custom_hitboxes, state.nds_x, state.nds_y)
            state.hovered_id = hit and hit.id or nil
            if state.pending_rclick and cfg.right_click_cancel and state.in_sub then
                state.pending_rclick = false
                rr12_custom_diag.last_action = "Brother RClick(B)"
                return begin_rr12_pad_inject(custom_obj, KEY_B)
            end
        end
    elseif rno1 == RR12_RNO1_SELECT_STAR_TRIBE then
        state.active_game = game_name
        state.in_custom_select = true
        state.last_custom_frame = state.frame_count
        state.custom_hitboxes = build_rr12_hitboxes(custom_obj, is_rr2)
        local hit = find_hit_rr12(state.custom_hitboxes, state.nds_x, state.nds_y)
        state.hovered_id = hit and hit.id or nil
        if state.pending_rclick and cfg.right_click_cancel and state.in_sub then
            state.pending_rclick = false
            rr12_custom_diag.last_action = "StarTribe RClick(B)"
            return begin_rr12_pad_inject(custom_obj, KEY_B)
        end
    end

    return false
end

local function handle_rr12_custom_move_post(armed)
    end_rr12_pad_inject(armed)
end

local function build_rr3_hitboxes(custom_obj)
    local boxes = {}

    table.insert(boxes, {
        id = RR3_ITEM_OK,
        label = "OK",
        x = 192,
        y = 2,
        w = 62,
        h = 30,
        enabled = true,
        prio = 99999,
    })

    local cards = safe_field(custom_obj, "mCard")
    local sel_param = safe_field(custom_obj, "mCardSelectParam")
    local enable_zone = sel_param and safe_field(sel_param, "EnableZone")
    local ez_len = enable_zone and (safe_call(enable_zone, "get_Length") or 0) or 0

    if cards then
        local count = safe_call(cards, "get_Length") or 0
        for i = 0, math.min(count - 1, 7) do
            local card = safe_call(cards, "get_Item", i)
            if card then
                local card_id = safe_call(card, "getCardId") or 0
                if card_id ~= 0 then
                    local cx = safe_call(card, "getPosX") or 0
                    local cy = safe_call(card, "getPosY") or 0
                    local hw = safe_call(card, "getHalfWidth") or 36
                    local hh = safe_call(card, "getHalfHeight") or 27
                    local prio = safe_call(card, "getPrio") or 0
                    local ez = (i < ez_len) and safe_call(enable_zone, "get_Item", i) or nil
                    table.insert(boxes, {
                        id = i,
                        label = string.format("C%d (p=%d)", i + 1, prio),
                        x = cx - hw,
                        y = cy - hh,
                        w = hw * 2,
                        h = hh * 2,
                        enabled = (ez == nil or ez ~= 0),
                        prio = prio,
                    })
                end
            end
        end
    end

    local main_param = safe_field(custom_obj, "mMainParam")
    local meteo_flag = main_param and safe_field(main_param, "MeteoServerSelectFlag") or 0
    if meteo_flag == 1 then
        table.insert(boxes, {
            id = RR3_ITEM_METEOR,
            label = "METEOR",
            x = 128 - 64,
            y = 112 - 20,
            w = 128,
            h = 40,
            enabled = true,
            prio = 50000,
        })
    end

    return boxes
end

local function find_hit_rr3(boxes, nx, ny)
    if not state.in_sub then return nil end
    local best = nil
    for _, b in ipairs(boxes) do
        if nx >= b.x and nx < (b.x + b.w) and ny >= b.y and ny < (b.y + b.h) then
            if not best then
                best = b
            elseif b.id == RR3_ITEM_OK then
                best = b
            elseif best.id ~= RR3_ITEM_OK then
                if cfg.rr3_higher_prio_on_top then
                    if b.prio > best.prio then best = b end
                else
                    if b.prio < best.prio then best = b end
                end
            end
        end
    end
    return best
end

local function begin_rr3_pad_inject(custom_obj, mask)
    pad_inject.active = true
    pad_inject.mask = mask
    pad_inject.restore_list = {}
    state.injected_count = state.injected_count + 1

    if fn_get_rr3_gsys then
        local ok_g, gsys = pcall(function() return fn_get_rr3_gsys:call(nil) end)
        if ok_g and gsys then
            local main_param = safe_field(custom_obj, "mMainParam")
            local player_id = main_param and safe_field(main_param, "PlayerId") or 0
            local btl_pad = safe_call(gsys, "get_BtlPad")
            local pads = {
                btl_pad and safe_call(btl_pad, "get_Item", player_id) or nil,
                safe_call(gsys, "get_Pad"),
            }
            for _, pad in ipairs(pads) do
                local pr = pad and safe_field(pad, "mRead")
                if pr then
                    local old_trg = safe_field(pr, "Trg") or 0
                    local old_on = safe_field(pr, "On") or 0
                    table.insert(pad_inject.restore_list, { pr = pr, trg = old_trg, on = old_on })
                    safe_set_field(pr, "Trg", old_trg | mask)
                    safe_set_field(pr, "On", old_on | mask)
                end
            end
        end
    end
end

local function end_rr3_pad_inject()
    pad_inject.active = false
    pad_inject.mask = 0
    for _, item in ipairs(pad_inject.restore_list) do
        safe_set_field(item.pr, "Trg", item.trg)
        safe_set_field(item.pr, "On", item.on)
    end
    pad_inject.restore_list = {}
end

local function handle_rr3_custom_pre(custom_obj)
    pad_inject.active = false
    pad_inject.mask = 0
    pad_inject.restore_list = {}
    if not cfg.enabled or not cfg.enable_custom_screen then return end

    local main_param = safe_field(custom_obj, "mMainParam")
    local sel_param = safe_field(custom_obj, "mCardSelectParam")
    if not main_param or not sel_param then return end

    local rno0 = safe_field(main_param, "Rno0")
    local rno1 = safe_field(main_param, "Rno1")
    if rno0 ~= RR3_RNO0_CARD_SELECT or rno1 ~= RR3_RNO1_CS_SELECT then return end

    state.active_game = "RR3"
    state.in_custom_select = true
    state.last_custom_frame = state.frame_count

    local boxes = build_rr3_hitboxes(custom_obj)
    state.custom_hitboxes = boxes

    local hit = find_hit_rr3(boxes, state.nds_x, state.nds_y)
    state.hovered_id = hit and hit.id or nil

    local key_lock = safe_field(sel_param, "KeyLockTimer") or 0
    if key_lock > 0 then
        state.pending_lclick = false
        state.pending_rclick = false
        state.pending_mclick = false
        return
    end

    local cur_item = safe_field(sel_param, "SelectItem")

    if hit and should_hover_move_cursor() and cur_item ~= hit.id then
        safe_set_field(sel_param, "SelectItem", hit.id)
        safe_call(custom_obj, "putCardSelectCursor")
    end

    if state.pending_lclick then
        state.pending_lclick = false
        if hit then
            safe_set_field(sel_param, "SelectItem", hit.id)
            safe_call(custom_obj, "putCardSelectCursor")
            begin_rr3_pad_inject(custom_obj, KEY_A)
        end
    elseif state.pending_rclick then
        state.pending_rclick = false
        if cfg.right_click_cancel and state.in_sub then
            begin_rr3_pad_inject(custom_obj, KEY_B)
        end
    elseif state.pending_mclick then
        state.pending_mclick = false
        if cfg.middle_click_info and hit and hit.id <= 7 then
            safe_set_field(sel_param, "SelectItem", hit.id)
            safe_call(custom_obj, "putCardSelectCursor")
            begin_rr3_pad_inject(custom_obj, KEY_Y)
        end
    end
end

local function handle_rr3_custom_post()
    if pad_inject.active then
        end_rr3_pad_inject()
    end
end

-- ============================================================================
-- PART 2: Choice Dialogs (Unified MessageDataPlayer + SelectionWindow + cMsgSelect)
-- ============================================================================

local function get_gui_rtt_size(gui_base)
    if not gui_base then return BASE_SCREEN_W, BASE_SCREEN_H end
    local root_view = safe_field(gui_base, "_Root")
    if root_view then
        local sz = safe_call(root_view, "get_ScreenSize")
        local w, h = read_size(sz)
        if w and h and w > 10 and h > 10 then
            return w, h
        end
    end
    local gui_comp = safe_field(gui_base, "_GUI")
    if gui_comp then
        local v = safe_call(gui_comp, "get_View")
        if v then
            local sz = safe_call(v, "get_ScreenSize")
            local w, h = read_size(sz)
            if w and h and w > 10 and h > 10 then
                return w, h
            end
        end
    end
    return BASE_SCREEN_W, BASE_SCREEN_H
end

local function is_gui_visible(gui_base)
    if not gui_base then return false end
    local panel_all = safe_field(gui_base, "_PanelAll")
    if panel_all then
        local vis = safe_call(panel_all, "get_ActualVisible")
        if vis == false then return false end
    end
    return true
end

local function rtt_rect_to_window(screen_rect, rtt_w, rtt_h, gx, gy, gw, gh, cp)
    local h_align = (cp or 0) & 3          -- 0=Left, 1=Center, 2=Right
    local v_align = ((cp or 0) >> 2) & 3   -- 0=Top,  1=Center, 2=Bottom
    local rx = gx - gw * (h_align * 0.5)
    local ry = gy - gh * (v_align * 0.5)

    local wx = screen_rect.x + (rx / rtt_w) * screen_rect.w
    local wy = screen_rect.y + (ry / rtt_h) * screen_rect.h
    local ww = (gw / rtt_w) * screen_rect.w
    local wh = (gh / rtt_h) * screen_rect.h
    return wx, wy, ww, wh
end

local function build_fsg_choice_boxes(sel_win, engine_id)
    local boxes = {}
    if not sel_win or not is_gui_visible(sel_win) then return boxes, nil end

    local screen_rect, in_scr, u, v = get_screen_mouse_coords(engine_id)
    if not screen_rect then return boxes, nil end

    local fsg = safe_field(sel_win, "_FSG_SelectList")
    if not fsg then return boxes, nil end
    if safe_call(fsg, "get_ActualVisible") == false then return boxes, nil end

    local rtt_w, rtt_h = get_gui_rtt_size(sel_win)
    local item_sz = safe_call(fsg, "get_ItemSize")
    local iw, ih = read_size(item_sz)
    if not iw or iw < 10 then iw = 620.0 end
    if not ih or ih < 10 then ih = 180.0 end
    local cp = safe_call(fsg, "get_ItemControlPoint")
    if type(cp) ~= "number" then cp = 5 end

    local items = safe_call(fsg, "get_ItemInstTbl") or safe_call(fsg, "get_Items")
    if not items then return boxes, nil end

    local count = safe_call(items, "get_Length") or 0
    local hit_box = nil
    local sample_pos = ""

    for i = 0, count - 1 do
        local item = safe_call(items, "get_Item", i)
        if item then
            local vis = safe_call(item, "get_ActualVisible")
            local can_sel = safe_call(item, "get_CanSelect")
            if vis ~= false and can_sel ~= false then
                local gp = safe_call(item, "get_GlobalPosition")
                local gx, gy = read_vec(gp)
                if gx and gy then
                    local idx1d = safe_call(item, "get_GlobalIndex")
                    if idx1d == nil or idx1d < 0 then idx1d = i end
                    local idx2d = safe_call(item, "get_GlobalIndex2D")
                    local ix, iy = idx1d, 0
                    if idx2d then
                        local ok_2d, x2, y2 = pcall(function() return idx2d.x, idx2d.y end)
                        if ok_2d and x2 ~= nil and y2 ~= nil then
                            ix, iy = x2, y2
                            -- SF2 vertical menus can report GlobalIndex 0 for every row.
                            if idx1d == 0 and ix == 0 and iy == i then idx1d = iy end
                        end
                    end

                    local wx, wy, ww, wh = rtt_rect_to_window(screen_rect, rtt_w, rtt_h, gx, gy, iw, ih, cp)
                    local rect_hit = in_scr
                        and state.mx >= wx and state.mx <= (wx + ww)
                        and state.my >= wy and state.my <= (wy + wh)

                    if sample_pos == "" then
                        sample_pos = string.format("p0=(%.0f,%.0f)", gx, gy)
                    end

                    local b = {
                        idx1d = idx1d,
                        ix = ix,
                        iy = iy,
                        label = string.format("Opt[%d,%d] (#%d)", ix, iy, idx1d),
                        x = wx,
                        y = wy,
                        w = ww,
                        h = wh,
                        hit = rect_hit,
                    }
                    table.insert(boxes, b)
                    if b.hit and not hit_box then
                        hit_box = b
                    end
                end
            end
        end
    end

    state.last_choice_debug = string.format("FSG eng=%d rtt=%.0fx%.0f isz=%.0fx%.0f cp=%d n=%d %s",
        engine_id, rtt_w, rtt_h, iw, ih, cp, #boxes, sample_pos)

    return boxes, hit_box
end

-- Check if RR3/RR1/RR2 TextWindow actually has visible choices (guards against NullReferenceException)
local function is_textwin_choices_visible(text_win)
    if not text_win or not is_gui_visible(text_win) then return false end
    local vis_var = safe_field(text_win, "_State_ChoisesVisibility")
    if vis_var then
        local val = safe_call(vis_var, "get_Value")
        if type(val) == "string" then
            local lo = string.lower(val)
            if lo == "" or lo == "off" or lo == "hide" or lo == "hidden" or lo == "disable" or lo == "default" then
                return false
            end
        end
    end
    local anims = safe_field(text_win, "_AnimCursors")
    if not anims then return false end
    return true
end

local function build_textwin_choice_boxes(text_win, engine_id, is_rr3, inline)
    local boxes = {}
    if inline then
        -- procSelectCtrl_01 is already waiting for input. The shop's visible
        -- panels still report DEFAULT for _State_ChoisesVisibility.
        if not is_gui_visible(text_win) then return boxes, nil end
    elseif not is_textwin_choices_visible(text_win) then return boxes, nil end

    local screen_rect, in_scr, u, v = get_screen_mouse_coords(engine_id)
    if not screen_rect then return boxes, nil end

    local panels = safe_field(text_win, "_Panels")
    if not panels then return boxes, nil end

    local rtt_w, rtt_h = get_gui_rtt_size(text_win)
    local bw = safe_field(text_win, "_CurrentSelectionMaxWidth") or 360.0
    local bh = safe_field(text_win, "_CurrentSelectionHeignt") or 90.0
    if bw < 20 then bw = 360.0 end
    if bh < 20 then bh = 90.0 end

    local cp = 5
    local cp_var = safe_field(text_win, "_Enum_ChoicesItemControlPoint")
    if cp_var then
        local v_cp = safe_call(cp_var, "get_Value")
        if type(v_cp) == "number" then cp = v_cp end
    end

    local hit_box = nil
    local function add_panel(panel, ix, iy, idx1d, single_column)
        if not panel then return end
        if safe_call(panel, "get_ActualVisible") == false then return end
        local gp = safe_call(panel, "get_GlobalPosition")
        local gx, gy = read_vec(gp)
        if not gx or not gy then return end

        local width = bw
        if single_column then
            -- Include the arrow without extending into a neighbouring option.
            gx, width = gx - 72, math.max(360, bw) + 72
        end
        local wx, wy, ww, wh = rtt_rect_to_window(screen_rect, rtt_w, rtt_h, gx, gy, width, bh, cp)
        local rect_hit = in_scr
            and state.mx >= wx and state.mx <= (wx + ww)
            and state.my >= wy and state.my <= (wy + wh)

        local b = {
            idx1d = idx1d,
            ix = ix,
            iy = iy,
            label = string.format("Choice[%d,%d]", ix, iy),
            x = wx,
            y = wy,
            w = ww,
            h = wh,
            hit = rect_hit,
        }
        table.insert(boxes, b)
        if b.hit and not hit_box then
            hit_box = b
        end
    end

    if is_rr3 then
        for y = 0, #panels - 1 do
            local row_arr = panels[y]
            if row_arr then
                local single = inline and cp == 4
                if single then
                    local visible = 0
                    for x = 0, #row_arr - 1 do
                        local panel = row_arr[x]
                        if panel and safe_call(panel, "get_ActualVisible") ~= false then
                            visible = visible + 1
                        end
                    end
                    single = visible == 1
                end
                for x = 0, #row_arr - 1 do
                    add_panel(row_arr[x], x, y, y * 3 + x, single)
                end
            end
        end
    else
        local count = safe_call(panels, "get_Length") or 0
        for i = 0, count - 1 do
            add_panel(safe_call(panels, "get_Item", i), i, 0, i)
        end
    end

    state.last_choice_debug = string.format("TxtWin eng=%d rtt=%.0fx%.0f sz=%.0fx%.0f cp=%d n=%d",
        engine_id, rtt_w, rtt_h, bw, bh, cp, #boxes)

    return boxes, hit_box
end

-- NDS fallback layout for RR3 2H / 2V / 4BOX choice popups (calibrated directly to screenshot!)
local function build_rr3_msgsel_fallback(mtype, engine_id)
    local boxes = {}
    local screen_rect, in_scr = get_screen_mouse_coords(engine_id)
    if not screen_rect then return boxes, nil end

    local defs = {}
    if mtype == 0 or mtype == nil then -- MSGSEL_TYPE_2H (Support Use / Don't Use, Noise Merge / Roulette)
        defs = {
            { ix = 0, iy = 0, idx1d = 0, nx = 8,   ny = 52, nw = 114, nh = 30 },
            { ix = 1, iy = 0, idx1d = 1, nx = 136, ny = 52, nw = 114, nh = 30 },
        }
    elseif mtype == 1 then -- MSGSEL_TYPE_2V
        defs = {
            { ix = 0, iy = 0, idx1d = 0, nx = 28, ny = 42, nw = 200, nh = 30 },
            { ix = 0, iy = 1, idx1d = 1, nx = 28, ny = 82, nw = 200, nh = 30 },
        }
    elseif mtype == 3 then -- MSGSEL_TYPE_4BOX
        defs = {
            { ix = 0, iy = 0, idx1d = 0, nx = 8,   ny = 40, nw = 114, nh = 30 },
            { ix = 1, iy = 0, idx1d = 1, nx = 136, ny = 40, nw = 114, nh = 30 },
            { ix = 0, iy = 1, idx1d = 2, nx = 8,   ny = 80, nw = 114, nh = 30 },
            { ix = 1, iy = 1, idx1d = 3, nx = 136, ny = 80, nw = 114, nh = 30 },
        }
    end

    local hit_box = nil
    for _, d in ipairs(defs) do
        local wx = screen_rect.x + (d.nx / NDS_W) * screen_rect.w
        local wy = screen_rect.y + (d.ny / NDS_H) * screen_rect.h
        local ww = (d.nw / NDS_W) * screen_rect.w
        local wh = (d.nh / NDS_H) * screen_rect.h
        local is_hit = in_scr and state.mx >= wx and state.mx <= (wx + ww) and state.my >= wy and state.my <= (wy + wh)
        local b = {
            idx1d = d.idx1d,
            ix = d.ix,
            iy = d.iy,
            label = string.format("Pop[%d,%d]", d.ix, d.iy),
            x = wx,
            y = wy,
            w = ww,
            h = wh,
            hit = is_hit,
        }
        table.insert(boxes, b)
        if is_hit and not hit_box then hit_box = b end
    end
    state.last_choice_debug = string.format("Fallback mType=%s eng=%d n=%d", tostring(mtype), engine_id, #boxes)
    return boxes, hit_box
end

-- Unified Choice Handler called from MessageDataPlayer.playMessage / procSelect2 / cMsgSelect.main
local function handle_rr3_choice_unified(player, msg_talk, msg_sel, moji_param, inline)
    if not cfg.enabled or not cfg.enable_choice_dialogs then return false end

    local engine_id = nil
    if msg_sel then engine_id = safe_field(msg_sel, "mEngine") end
    if engine_id == nil and player then engine_id = safe_field(player, "_EngineType") end
    if engine_id == nil and msg_talk then engine_id = safe_field(msg_talk, "mEngine") end
    if engine_id == nil then engine_id = 1 end

    local sel_win = (msg_sel and safe_field(msg_sel, "_SelectionWindow"))
        or (player and safe_field(player, "_SelectionWindow"))
    local text_win = player and safe_field(player, "_TextWindow")

    local boxes, hit = {}, nil
    local mode = "none"

    -- Priority 1: SelectionWindow (_FSG_SelectList) - used by Support Use / Noise Change / RR3 popups
    if sel_win and not inline then
        boxes, hit = build_fsg_choice_boxes(sel_win, engine_id)
        if #boxes > 0 then mode = "fsg" end
    end

    -- Priority 2: TextWindow inline choices (_Panels[][]) - only when genuinely visible
    if #boxes == 0 and text_win then
        boxes, hit = build_textwin_choice_boxes(text_win, engine_id, true, inline)
        if #boxes > 0 then mode = "textwin" end
    end

    -- Priority 3: Fallback geometry for cMsgSelect / select2 command when FSG wasn't readable
    if #boxes == 0 and not inline then
        local mtype = msg_sel and safe_field(msg_sel, "mType") or 0
        boxes, hit = build_rr3_msgsel_fallback(mtype, engine_id)
        if #boxes > 0 then mode = "fallback" end
    end

    if #boxes == 0 then return false end

    state.active_game = "RR3"
    state.in_choice_dialog = true
    state.last_choice_frame = state.frame_count
    state.choice_engine = engine_id
    state.choice_hitboxes = boxes
    state.hovered_choice_label = hit and hit.label or nil

    local cur_x = (msg_sel and safe_field(msg_sel, "mSelItemCurX"))
        or (msg_talk and safe_field(msg_talk, "mSelItemCurX")) or 0
    local cur_y = (msg_sel and safe_field(msg_sel, "mSelItemCurY"))
        or (msg_talk and safe_field(msg_talk, "mSelItemCurY")) or 0

    local function apply_cursor(b)
        if msg_sel then
            safe_set_field(msg_sel, "mSelItemCurX", b.ix)
            safe_set_field(msg_sel, "mSelItemCurY", b.iy)
        end
        if msg_talk then
            safe_set_field(msg_talk, "mSelItemCurX", b.ix)
            safe_set_field(msg_talk, "mSelItemCurY", b.iy)
        end
        if mode == "fsg" or mode == "fallback" then
            if sel_win then
                safe_call(sel_win, "setSelectedIndex(System.SByte, System.SByte)", b.ix, b.iy)
            end
        elseif mode == "textwin" and text_win then
            safe_call(text_win, "setSelectedIndex(System.SByte, System.SByte)", b.ix, b.iy)
        end
    end

    if hit and should_hover_move_cursor() and (cur_x ~= hit.ix or cur_y ~= hit.iy) then
        apply_cursor(hit)
    end

    local _, in_scr = get_screen_mouse_coords(engine_id)
    if state.pending_lclick then
        if hit then
            state.pending_lclick = false
            apply_cursor(hit)
            inject_dialog_key(KEY_A, moji_param)
        end
    elseif state.pending_rclick then
        if cfg.right_click_cancel and in_scr then
            state.pending_rclick = false
            inject_dialog_key(KEY_B, moji_param)
        end
    end

    return true
end

-- Master hook on MessageDataPlayer.playMessage(MOJI_COMMON_PARAM)
-- Catches ALL choice commands across SF1 / SF2 / SF3 (select, select2, sel2row, etc.)
local function handle_play_message(player, moji_param)
    if not cfg.enabled or not cfg.enable_choice_dialogs then return end

    local cmd = safe_field(player, "_CurrentTextCommand")
    local rno0 = safe_field(player, "mRno0") or 0
    local eng = safe_field(player, "_EngineType") or 0
    local is_cur = safe_field(player, "isCur")
    local msg_talk = safe_field(player, "_MsgTalk")
    local sel_win = safe_field(player, "_SelectionWindow")
    local msg_sel = msg_talk and safe_field(msg_talk, "mMsgSel") or nil
    local ms_en = msg_sel and safe_field(msg_sel, "mKeyCtrlEnable") or -1
    local ms_type = msg_sel and safe_field(msg_sel, "mType") or -1

    state.last_msg_debug = string.format("cmd=%s rno=%d eng=%d isCur=%s selWin=%s msgSel(en=%d,t=%d)",
        tostring(cmd), rno0, eng, tostring(is_cur), tostring(sel_win ~= nil), ms_en, ms_type)

    local is_choice_cmd = (cmd ~= nil and CMD_SELECT_SET[cmd] == true)
    local is_msgsel_active = (msg_sel ~= nil and ms_en ~= 0 and ms_en ~= -1)
    local is_selwin_active = (sel_win ~= nil and is_gui_visible(sel_win))

    if is_choice_cmd or is_msgsel_active or is_selwin_active then
        if msg_talk or cmd == 461 or cmd == 471 then
            -- RR3 path
            handle_rr3_choice_unified(player, msg_talk, msg_sel, moji_param)
        else
            -- RR1 / RR2 path
            if fn_get_rr_text then
                local ok_t, tmgr = pcall(function() return fn_get_rr_text:call(nil) end)
                if ok_t and tmgr then
                    local text_win = safe_field(player, "_TextWindow")
                    local boxes, hit = {}, nil
                    local active_win = nil
                    if sel_win then
                        boxes, hit = build_fsg_choice_boxes(sel_win, eng)
                        if #boxes > 0 then active_win = sel_win end
                    end
                    if #boxes == 0 and text_win then
                        boxes, hit = build_textwin_choice_boxes(text_win, eng, false)
                        if #boxes > 0 then active_win = text_win end
                    end
                    if #boxes > 0 then
                        state.active_game = "RR1/2"
                        state.in_choice_dialog = true
                        state.last_choice_frame = state.frame_count
                        state.choice_engine = eng
                        state.choice_hitboxes = boxes
                        state.hovered_choice_label = hit and hit.label or nil

                        local cur_idx = safe_field(tmgr, "mCursolSelectIndex") or 0
                        local function apply_cursor(b)
                            safe_set_field(tmgr, "mCursolSelectIndex", b.idx1d)
                            if active_win then
                                safe_call(active_win, "setSelectedIndex(System.UInt32)", b.idx1d)
                            end
                        end
                        if hit and should_hover_move_cursor() and cur_idx ~= hit.idx1d then
                            apply_cursor(hit)
                        end
                        local _, in_scr = get_screen_mouse_coords(eng)
                        if state.pending_lclick and hit then
                            state.pending_lclick = false
                            apply_cursor(hit)
                            inject_dialog_key(KEY_A, moji_param)
                        elseif state.pending_rclick and cfg.right_click_cancel and in_scr then
                            state.pending_rclick = false
                            inject_dialog_key(KEY_B, moji_param)
                        end
                    end
                end
            end
        end
    end
end

-- Handler: Click Dialogue Window to advance text (waitKeyFunc_key / waitKeyFunc_key_nc)
local function handle_dialog_wait_key(player, moji_param)
    if not cfg.enabled or not cfg.enable_dialog_advance then return end
    if state.in_choice_dialog then return end

    local engine_id = safe_field(player, "_EngineType") or 0
    state.in_dialog_wait = true
    state.last_dialog_frame = state.frame_count

    local _, in_scr, _, _, _, ny = get_screen_mouse_coords(engine_id)
    if state.pending_lclick and in_scr and ny >= 124.0 then
        state.pending_lclick = false
        inject_dialog_key(KEY_A, moji_param)
    end
end

-- ============================================================================
-- PART 3: SF1 / SF2 Field Touch Access (app.cTouchAccessManager)
-- ============================================================================
local ACCESS_TYPE_LABELS = {
    [0] = "NONE",
    [1] = "TRANSER",
    [2] = "PLUG_IN",
    [3] = "WARP",
}

local function poll_field_touch_access_passive()
    if not cfg.enabled or not cfg.enable_field_touch_access then return end
    if not fn_get_rr12_gsys then return end
    local ok_g, gsys = pcall(function() return fn_get_rr12_gsys:call(nil) end)
    if not ok_g or not gsys or safe_call(gsys, "get_SystemReady") ~= true then return end

    local game = safe_field(gsys, "S_cGame")
    local rno0 = game and safe_field(game, "mRno0") or nil
    if rno0 ~= RR12_GAMEMAIN_GAME then return end

    local mgr = safe_field(gsys, "touchAccessManager")
    if not mgr then return end
    local acc_list = safe_field(mgr, "_AccessList")
    if not acc_list then return end

    local count = safe_call(acc_list, "get_Count") or 0
    local boxes = {}
    local hit_box = nil
    local eng = cfg.field_access_engine or 0
    local screen_rect, in_scr, _, _, mouse_x, mouse_y = get_screen_mouse_coords(eng)

    for i = 0, math.min(count - 1, 63) do
        local param = safe_call(acc_list, "get_Item", i)
        if param then
            local pw = safe_field(param, "Width") or 0
            local ph = safe_field(param, "Height") or 0
            local atype = safe_field(param, "mAccessType") or 0
            local st = safe_field(param, "mStatus") or 0
            if pw > 0 and ph > 0 and atype ~= 0 and ((not cfg.field_access_only_live) or st ~= 0) then
                local px = (safe_field(param, "PosX") or 0) + (safe_field(param, "mTofsX") or 0)
                local py = (safe_field(param, "PosY") or 0) + (safe_field(param, "mTofsY") or 0)
                local nx = cfg.field_access_center_anchor and (px - pw * 0.5) or px
                local ny = cfg.field_access_center_anchor and (py - ph * 0.5) or py

                -- Skip off-screen entries outside NDS 256x192 viewport
                if (nx + pw) > 0 and nx < NDS_W and (ny + ph) > 0 and ny < NDS_H and screen_rect then
                    local wx, wy, ww, wh = nds_rect_to_window(eng, nx, ny, pw, ph)
                    if wx then
                        local id = safe_field(param, "Id") or 0
                        local touch_id = safe_field(param, "mTouchId") or 0
                        local is_hit = in_scr and point_in_rect(pointer.x, pointer.y, wx, wy, ww, wh)
                        local b = {
                            id = id,
                            touch_id = touch_id,
                            access_type = atype,
                            status = st,
                            label = string.format("%s#%d s=%d",
                                ACCESS_TYPE_LABELS[atype] or tostring(atype), id, st),
                            x = wx,
                            y = wy,
                            w = ww,
                            h = wh,
                            hit = is_hit,
                        }
                        table.insert(boxes, b)
                        if is_hit and not hit_box then
                            hit_box = b
                        end
                    end
                end
            end
        end
    end

    -- SF1 and SF2 can show the menu icon in free roam with an empty access list.
    -- Defer to native targets and let the game handle its normal menu shortcut.
    if not hit_box and in_scr and mouse_x <= 28 and mouse_y <= 29
        and not state.in_choice_dialog and not state.in_dialog_wait
        and safe_field(game, "mRno1") == 14 and field_access_trig.get_game_type then
        local ok, kind = pcall(function() return field_access_trig.get_game_type:call(nil) end)
        local x, y, w, h
        if ok and kind == 1 then
            x, y, w, h = nds_rect_to_window(eng, 5, 4, 23, 18)
        elseif ok and kind == 2 then
            x, y, w, h = nds_rect_to_window(eng, 3, 5, 18, 24)
        end
        if x and point_in_rect(pointer.x, pointer.y, x, y, w, h)
            and safe_call(safe_field(gsys, "Ex_cScript"), "checkEventExec") == false then
            table.insert(boxes, {label = kind == 1 and "Transer" or "Star Carrier", x = x, y = y, w = w, h = h, hit = true})
            if state.pending_lclick and not state.clicks_blocked_by_ui and not rebind.active then
                state.pending_lclick = false
                inject_dialog_key(KEY_X, nil)
            end
        end
    end

    state.field_access_hitboxes = boxes
    if #boxes > 0 then
        state.last_field_access_frame = state.frame_count
        if state.active_game == "None" then
            state.active_game = "RR1/2"
        end
    end

    -- Verified in SF1/SF2: callers sweep IsTouchCheck(mTouchId, ACCESS_TYPE) on frames where DS KEY_A triggers!
    if hit_box and state.pending_lclick then
        state.pending_lclick = false
        field_access_trig.active = true
        field_access_trig.matched_once = false
        field_access_trig.matched_frame = -100
        field_access_trig.id = hit_box.id
        field_access_trig.touch_id = hit_box.touch_id
        field_access_trig.access_type = hit_box.access_type
        field_access_trig.armed_frame = state.frame_count
        field_access_trig.last_click = string.format("%s id=%d tid=%d t=%d s=%d bit=[%s]",
            ACCESS_TYPE_LABELS[hit_box.access_type] or tostring(hit_box.access_type),
            hit_box.id, hit_box.touch_id, hit_box.access_type, hit_box.status,
            format_ds_mask(field_access_trig.trigger_bit))
        inject_dialog_key(field_access_trig.trigger_bit, nil)
    end
end

-- ============================================================================
-- PART 4: SF3 Universal SubScreens, Field Popups, Fingerprint & 10-Key Numkey
-- ============================================================================
-- Verified app.rr3.CTRL_ID constants for cSubPopup
local RR3_CTRL_NOISE_SYMBOL     = 5
local RR3_CTRL_FOLDER_MENU_UP   = 12
local RR3_CTRL_FOLDER_MENU_DOWN = 13
local RR3_CTRL_KEYWORD          = 18
local RR3_CTRL_MENU             = 20
local RR3_CTRL_POPUP_CARD       = 26

-- SF3 renders its buttons in a 1440x1080 GUI over the legacy DS touch map.
-- Use the coloured faces, excluding the drop shadows and cursor highlights.
local rr3_ui = {
    keyword = {218, 1002, 388, 124},
    menu = {1222, 1002, 388, 124}, -- also the Exit button
    library_exit = {720, 1034, 266, 76},
    noise = {280, 488, 410, 349},
    badges = {PNL_Rezon = {184, 250}, PNL_School_Emblem = {224, 212}},
}

function rr3_ui.fixed_rect(rect)
    local screen = get_screen_mouse_coords(1)
    if not screen then return end
    return rtt_rect_to_window(screen, BASE_SCREEN_W, BASE_SCREEN_H, rect[1], rect[2], rect[3], rect[4], 5)
end

-- GeneralPlate uses tiny touch markers for the badges. Only replace those
-- whose visible artwork we know. Other plates keep their native touch map.
function rr3_ui.badge_size(panel)
    local group = safe_call(panel, "get_Child")
    if safe_call(group, "get_Name") ~= "PNL_Plate_Type" then return end
    local child = safe_call(group, "get_Child")
    while child do
        if safe_call(child, "get_ActualVisible") then
            return rr3_ui.badges[safe_call(child, "get_Name")]
        end
        child = safe_call(child, "get_Next")
    end
end

function rr3_ui.menu_item_rect(screen, rw, rh, item)
    -- SimpleList.ItemSize describes the list slot, not the animated tile.
    local bg = safe_call(safe_call(item, "get_Child"), "get_Child")
    if safe_call(bg, "get_Name") ~= "tex_Bg" then bg = nil end
    local gx, gy = read_vec(safe_call(bg, "get_GlobalPosition"))
    if not gx then gx, gy = read_vec(safe_call(item, "get_GlobalPosition")) end
    if not gx then return end
    local w, h = read_size(safe_call(bg, "get_Size"))
    if not w or w <= 12 or h <= 12 then w, h = 316, 226 end
    -- The last 12 pixels on the right and bottom contain only shadow.
    return rtt_rect_to_window(screen, rw, rh, gx - w / 2, gy - h / 2, w - 12, h - 12, 0)
end

function rr3_ui.exit_box(rect, kind)
    local x, y, w, h = rr3_ui.fixed_rect(rect)
    if not x then return end
    return {
        kind = kind, idx = -1, ctrl_id = 23, z = 100, label = "Exit",
        x = x, y = y, w = w, h = h,
        hit = state.in_sub and point_in_rect(pointer.x, pointer.y, x, y, w, h),
    }
end

local function probe_rr3_subpopup_special_indices(sub_popup)
    if rr3_diag.indices_probed then return end
    rr3_diag.kw_idx = RR3_CTRL_KEYWORD
    rr3_diag.menu_idx = RR3_CTRL_MENU
    rr3_diag.noise_idx = RR3_CTRL_NOISE_SYMBOL
    rr3_diag.indices_probed = true
end

local function handle_rr3_numkey_instance(pop)
    local tenkey = safe_field(pop, "_Tenkey")
    if tenkey and not is_gui_visible(tenkey) then return false end
    state.last_rr3_numkey_frame = state.frame_count
    state.rr3_cancel_frame = state.frame_count
    if state.active_game == "None" then state.active_game = "RR3" end

    local boxes, hit = rr3_ui.build_numkey_boxes(pop)
    rr3_numkey_state.boxes = boxes
    rr3_numkey_state.hit = hit

    if hit and should_hover_move_cursor() then
        local cur = safe_field(pop, "_CurrentIndex")
        if cur ~= hit.idx then
            safe_set_field(pop, "_CurrentIndex", hit.idx)
            if tenkey then
                safe_call(tenkey, "setSelectedIndex", hit.idx)
            end
        end
    end

    if hit and state.pending_lclick then
        state.pending_lclick = false
        safe_set_field(pop, "_CurrentIndex", hit.idx)
        if tenkey then
            safe_call(tenkey, "setSelectedIndex", hit.idx)
        end
        inject_dialog_key(KEY_A, nil)
    elseif state.pending_rclick and cfg.right_click_cancel and state.in_sub then
        state.pending_rclick = false
        inject_dialog_key(KEY_B, nil)
    end
    return true
end

local function handle_rr3_subpopup_wait(sub_popup)
    if not cfg.enabled or not cfg.enable_rr3_subscreen_touch then return end
    rr3_diag.sub_popup_wait_calls = rr3_diag.sub_popup_wait_calls + 1
    probe_rr3_subpopup_special_indices(sub_popup)

    if safe_call(sub_popup, "isInputEnable") == false then return end

    local mem_pop = safe_field(sub_popup, "member_popup")
    local boxes = {}
    local best_hit = nil

    local function add_box(kind, id, z, label, x, y, w, h, pop, idx)
        if not x then return end
        local box = {
            kind = kind, ctrl_id = id, z = z, label = label,
            pop = pop, pop_idx = idx or id,
            x = x, y = y, w = w, h = h,
            hit = point_in_rect(pointer.x, pointer.y, x, y, w, h),
        }
        table.insert(boxes, box)
        if box.hit and (not best_hit
            or (cfg.rr3_touch_higher_z_on_top and z >= best_hit.z)
            or (not cfg.rr3_touch_higher_z_on_top and z <= best_hit.z)) then
            best_hit = box
        end
    end

    -- 1. All live field popups (mpPopup[])
    local mp_popup = mem_pop and safe_field(mem_pop, "mpPopup")
    if mp_popup then
        local plen = safe_call(mp_popup, "get_Length") or 0
        for i = 0, math.min(plen - 1, 23) do
            local pop = safe_call(mp_popup, "get_Item", i)
            if pop then
                -- If a 10-key passcode popup is active, let dedicated numkey handler process its 12 keys
                local ok_td, ptd = pcall(function() return pop:get_type_definition() end)
                if ok_td and td_rr3_pop_numkey and ptd == td_rr3_pop_numkey and handle_rr3_numkey_instance(pop) then
                    -- The keypad owns the popup layer, including gaps between keys.
                    state.rr3_touch_hitboxes, state.rr3_touch_hit = {}, nil
                    return
                end

                local m_touch = safe_field(pop, "mTouch")
                if m_touch and safe_call(m_touch, "getTouchEnable") == true then
                    local l = safe_call(m_touch, "getGlobalTouchLeft") or 0
                    local t = safe_call(m_touch, "getGlobalTouchTop") or 0
                    local r = safe_call(m_touch, "getGlobalTouchRight") or 0
                    local b = safe_call(m_touch, "getGlobalTouchBottom") or 0
                    if r > l and b > t then
                        local eng = safe_call(m_touch, "getEngineId")
                        if eng ~= 0 and eng ~= 1 then eng = 1 end
                        local ctrl_id = safe_call(pop, "getCtrlId") or safe_call(m_touch, "getCtrlId") or 0
                        local z = safe_field(m_touch, "zOrder") or 0
                        local label = string.format("Pop[%d] ID:%d", i, ctrl_id)
                        local folder = ok_td and td_rr3_pop_folder and ptd == td_rr3_pop_folder
                        local gui = safe_field(pop, folder and "_FolderPopup" or "_Plate")
                        local panel = safe_field(gui, "_PanelAll")
                        local screen = get_screen_mouse_coords(eng)
                        local gx, gy = read_vec(safe_call(panel, "get_GlobalPosition"))
                        local badge = not folder and rr3_ui.badge_size(panel)
                        if screen and (folder or (badge and gx)) then
                            local rw, rh = get_gui_rtt_size(gui)
                            if not gx then
                                -- Legacy folder touch origin is 80,16 DS units from the panel centre.
                                gx, gy = (l + 80) * rw / NDS_W, (t + 16) * rh / NDS_H
                            end
                            local function face(kind, id, name, depth, dx, dy, w, h)
                                local x, y, width, height = rtt_rect_to_window(screen, rw, rh, gx + dx, gy + dy, w, h, 5)
                                add_box(kind, id, depth, name, x, y, width, height, pop, i)
                            end
                            if folder then
                                -- Offsets from FolderPopup._PanelAll, including the arrows' different vertical anchors.
                                face("popup", ctrl_id, label, z, -10, -11, 728, 158)
                                if safe_field(pop, "mUpArrowEnable") then
                                    face("folder_arrow", RR3_CTRL_FOLDER_MENU_UP, "FolderUp", z + 20, -7, -198, 192, 126)
                                end
                                if safe_field(pop, "mDownArrowEnable") then
                                    face("folder_arrow", RR3_CTRL_FOLDER_MENU_DOWN, "FolderDn", z + 20, -7, 183, 192, 126)
                                end
                            else
                                face("popup", ctrl_id, label, z, 0, 0, badge[1], badge[2])
                            end
                        else
                            local x, y, w, h = nds_rect_to_window(eng, l, t, r - l, b - t)
                            add_box("popup", ctrl_id, z, label, x, y, w, h, pop, i)
                        end
                    end
                end
            end
        end
    end

    local top_menu = safe_field(sub_popup, "_TopMenu")
    if safe_call(top_menu, "isKeywordButtonVisible") then
        add_box("keyword", RR3_CTRL_KEYWORD, 100, "Keyword", rr3_ui.fixed_rect(rr3_ui.keyword))
    end
    if safe_call(top_menu, "isMenuButtonVisible") then
        add_box("menu", RR3_CTRL_MENU, 100, "Menu", rr3_ui.fixed_rect(rr3_ui.menu))
    end
    if safe_field(sub_popup, "mBgNoiseSymbol") then
        add_box("noise", RR3_CTRL_NOISE_SYMBOL, 10, "Noise", rr3_ui.fixed_rect(rr3_ui.noise))
    end

    state.rr3_touch_hitboxes = boxes
    state.rr3_touch_hit = best_hit
    if #boxes > 0 then
        state.rr3_subscrn_active = true
        state.last_rr3_sub_frame = state.frame_count
        if state.active_game == "None" then state.active_game = "RR3" end
    end

    if best_hit and state.pending_lclick then
        state.pending_lclick = false
        local rno_arr = mem_pop and safe_field(mem_pop, "mRno")
        local rno_before = rno_arr and safe_call(rno_arr, "get_Item", 0) or -1

        -- Verified in SF3: callbackTouchCtrl(CTRL_ID) directly executes NDS touch action for Popups, Keyword(18), Menu(20), Noise(5), FolderArrows(12/13)!
        if best_hit.ctrl_id and best_hit.ctrl_id ~= 0 then
            safe_call(sub_popup, "callbackTouchCtrl", best_hit.ctrl_id)
        end

        local rno_after = rno_arr and safe_call(rno_arr, "get_Item", 0) or -1
        -- Fallback for Menu button if callbackTouchCtrl didn't open it
        if best_hit.kind == "menu" and rno_after == rno_before then
            inject_dialog_key(KEY_X, nil)
        end

        rr3_diag.last_click = string.format("%s ctrl=%d rno:%d->%d",
            best_hit.kind, best_hit.ctrl_id or 0, rno_before, rno_after)
        state.injected_count = state.injected_count + 1
    end
end

local function handle_rr3_subpopup_menu_main(sub_popup)
    if not cfg.enabled or not cfg.enable_rr3_subscreen_touch then return end
    if state.last_rr3_numkey_frame == state.frame_count then return end
    rr3_diag.sub_popup_menu_calls = rr3_diag.sub_popup_menu_calls + 1

    local main_menu = safe_field(sub_popup, "_MainMenu")
    local menu_list = main_menu and safe_field(main_menu, "_MenuList")
    if not main_menu or not menu_list then return end
    if safe_call(menu_list, "get_ActualVisible") == false then return end

    local screen_rect, in_scr = get_screen_mouse_coords(1)
    if not screen_rect then return end

    local rtt_w, rtt_h = get_gui_rtt_size(main_menu)

    local items = safe_call(menu_list, "get_ItemInstTbl") or safe_call(menu_list, "get_Items")
    if not items then return end

    -- Match each MainMenu SimpleList item to its real CTRL_ID (26..33) via mOnCur positions (fallback 26+idx)
    local oncur_pts = {}
    local oncur_arr = safe_field(sub_popup, "mOnCur")
    if oncur_arr then
        local olen = safe_call(oncur_arr, "get_Length") or 0
        for k = 0, math.min(olen - 1, 15) do
            local oc = safe_call(oncur_arr, "get_Item", k)
            if oc then
                local cid = safe_call(oc, "getOwnerCtrlId") or safe_call(oc, "getCtrlId") or 0
                if cid >= RR3_CTRL_POPUP_CARD and cid <= (RR3_CTRL_POPUP_CARD + 7) then
                    local cx = safe_call(oc, "getCurPosX") or 0
                    local cy = safe_call(oc, "getCurPosY") or 0
                    local ox, oy = nds_rect_to_window(1, cx, cy, 1, 1)
                    if ox then
                        table.insert(oncur_pts, { cid = cid, x = ox, y = oy })
                    end
                end
            end
        end
    end

    local boxes = {}
    local hit_box = nil
    local count = safe_call(items, "get_Length") or 0
    for i = 0, math.min(count - 1, 15) do
        local item = safe_call(items, "get_Item", i)
        if item and safe_call(item, "get_ActualVisible") ~= false then
            local wx, wy, ww, wh = rr3_ui.menu_item_rect(screen_rect, rtt_w, rtt_h, item)
            if wx then
                local idx = safe_call(item, "get_GlobalIndex")
                if type(idx) ~= "number" or idx < 0 then idx = i end
                local is_hit = in_scr and point_in_rect(pointer.x, pointer.y, wx, wy, ww, wh)

                local mapped_cid = RR3_CTRL_POPUP_CARD + idx
                if #oncur_pts > 0 then
                    local bx_mid, by_mid = wx + ww * 0.5, wy + wh * 0.5
                    local best_d2 = 1e18
                    for _, op in ipairs(oncur_pts) do
                        local dx, dy = op.x - bx_mid, op.y - by_mid
                        local d2 = dx * dx + dy * dy
                        if d2 < best_d2 then
                            best_d2 = d2
                            mapped_cid = op.cid
                        end
                    end
                end

                local b = {
                    kind = "main_menu",
                    idx = idx,
                    ctrl_id = mapped_cid,
                    z = 50,
                    label = string.format("Menu#%d (ID:%d)", idx, mapped_cid),
                    x = wx,
                    y = wy,
                    w = ww,
                    h = wh,
                    hit = is_hit,
                }
                table.insert(boxes, b)
                if is_hit and not hit_box then hit_box = b end
            end
        end
    end

    local eb = rr3_ui.exit_box(rr3_ui.menu, "main_menu_exit")
    if eb then
        table.insert(boxes, eb)
        if eb.hit then hit_box = eb end
    end

    if #boxes == 0 then return end
    state.rr3_touch_hitboxes = boxes
    state.rr3_touch_hit = hit_box
    state.rr3_subscrn_active = true
    state.last_rr3_sub_frame = state.frame_count
    state.rr3_cancel_frame = state.frame_count
    state.active_game = "RR3"

    local mem_pop = safe_field(sub_popup, "member_popup")
    if hit_box and hit_box.kind == "main_menu" and should_hover_move_cursor() then
        safe_call(main_menu, "setSelectedIndex", hit_box.idx)
        if mem_pop then
            safe_set_field(mem_pop, "mPopupCtrlId", hit_box.ctrl_id)
        end
    end

    if hit_box and state.pending_lclick then
        state.pending_lclick = false
        if hit_box.kind == "main_menu_exit" then
            rr3_diag.last_click = "MainMenu Exit"
            inject_dialog_key(KEY_B, nil)
        else
            safe_call(main_menu, "setSelectedIndex", hit_box.idx)
            if mem_pop then
                safe_set_field(mem_pop, "mPopupCtrlId", hit_box.ctrl_id)
            end
            safe_call(sub_popup, "callbackMenuPopup", hit_box.ctrl_id)
            rr3_diag.last_click = string.format("MainMenu idx=%d cid=%d", hit_box.idx, hit_box.ctrl_id)
            state.injected_count = state.injected_count + 1
        end
    elseif state.pending_rclick and cfg.right_click_cancel and in_scr then
        state.pending_rclick = false
        inject_dialog_key(KEY_B, nil)
    end
end

local function collect_rr3_subscrn_touch_boxes(sub_ctrl)
    if not cfg.enabled or not cfg.enable_rr3_subscreen_touch then return end
    rr3_diag.sub_ctrl_calls = rr3_diag.sub_ctrl_calls + 1
    -- Skip generic pPrmRoot scan when dedicated cSubPopup moveWait/moveMenuMain is already populating hitboxes
    if (state.frame_count - state.last_rr3_sub_frame) <= 1 and (#state.rr3_touch_hitboxes > 0) then
        return
    end
    local mem = safe_field(sub_ctrl, "mMember")
    if not mem then return end

    local works = {}
    local seen_works = {}
    local function push_work(w)
        if not w then return end
        local ok_a, addr = pcall(function() return w:get_address() end)
        local key = (ok_a and addr) or tostring(w)
        if not seen_works[key] then
            seen_works[key] = true
            table.insert(works, w)
        end
    end
    push_work(safe_field(mem, "mpActiveScrn"))
    push_work(safe_field(mem, "mpOtherScrn"))
    local scrn_arr = safe_field(mem, "mScrn")
    if scrn_arr then
        local slen = safe_call(scrn_arr, "get_Length") or 0
        for i = 0, math.min(slen - 1, 3) do
            push_work(safe_call(scrn_arr, "get_Item", i))
        end
    end

    local boxes = {}
    local best_hit = nil
    local prm_total, prm_touch, prm_enabled = 0, 0, 0

    for _, work in ipairs(works) do
        local work_eng = safe_field(work, "EngineId")
        if type(work_eng) ~= "number" then work_eng = 1 end
        local work_scrn = safe_field(work, "pScrn")
        local work_scrn_addr = 0
        if work_scrn then
            local ok_sa, sa = pcall(function() return work_scrn:get_address() end)
            if ok_sa and type(sa) == "number" then work_scrn_addr = sa end
        end

        local node = safe_field(work, "pPrmRoot")
        local steps = 0
        while node and steps < 256 do
            steps = steps + 1
            prm_total = prm_total + 1
            local ok_td, ntd = pcall(function() return node:get_type_definition() end)
            if ok_td and td_rr3_prm_touch and ntd == td_rr3_prm_touch then
                prm_touch = prm_touch + 1
                if safe_call(node, "getTouchEnable") == true then
                    prm_enabled = prm_enabled + 1
                    local l = safe_call(node, "getGlobalTouchLeft") or 0
                    local t = safe_call(node, "getGlobalTouchTop") or 0
                    local r = safe_call(node, "getGlobalTouchRight") or 0
                    local b = safe_call(node, "getGlobalTouchBottom") or 0
                    if r > l and b > t then
                        local eng = safe_call(node, "getEngineId")
                        if type(eng) ~= "number" or (eng ~= 0 and eng ~= 1) then
                            eng = work_eng
                        end
                        local wx, wy, ww, wh = nds_rect_to_window(eng, l, t, r - l, b - t)
                        if wx then
                            local ctrl_id = safe_call(node, "getCtrlId") or 0
                            local z = safe_field(node, "zOrder") or 0
                            local ok_na, naddr = pcall(function() return node:get_address() end)
                            local node_scrn = safe_call(node, "getScrn")
                            local scrn_addr = work_scrn_addr
                            if node_scrn then
                                local ok_nsa, nsa = pcall(function() return node_scrn:get_address() end)
                                if ok_nsa and type(nsa) == "number" and nsa ~= 0 then
                                    scrn_addr = nsa
                                end
                            end
                            local is_hit = point_in_rect(pointer.x, pointer.y, wx, wy, ww, wh)
                            local box = {
                                addr = (ok_na and type(naddr) == "number") and naddr or 0,
                                scrn_addr = scrn_addr,
                                ctrl_id = ctrl_id,
                                engine_id = eng,
                                z = z,
                                label = string.format("ID:%d z:%d", ctrl_id, z),
                                x = wx,
                                y = wy,
                                w = ww,
                                h = wh,
                                hit = is_hit,
                            }
                            table.insert(boxes, box)
                            if is_hit then
                                if not best_hit then
                                    best_hit = box
                                elseif cfg.rr3_touch_higher_z_on_top then
                                    if box.z >= best_hit.z then best_hit = box end
                                else
                                    if box.z <= best_hit.z then best_hit = box end
                                end
                            end
                        end
                    end
                end
            end
            node = safe_field(node, "mpNext")
        end
    end

    rr3_diag.works_count = #works
    rr3_diag.prm_total = prm_total
    rr3_diag.prm_touch = prm_touch
    rr3_diag.prm_enabled = prm_enabled

    state.rr3_touch_hitboxes = boxes
    state.rr3_touch_hit = best_hit
    if #boxes > 0 then
        state.rr3_subscrn_active = true
        state.last_rr3_sub_frame = state.frame_count
        if state.active_game == "None" then
            state.active_game = "RR3"
        end
    end
end

local NUMKEY_LABELS = {
    [0] = "0", [1] = "1", [2] = "2", [3] = "3", [4] = "4",
    [5] = "5", [6] = "6", [7] = "7", [8] = "8", [9] = "9",
    [10] = "BS", [11] = "OK",
}

function rr3_ui.build_numkey_boxes(pop_numkey)
    local boxes = {}
    local hit_box = nil
    local eng = 1
    local m_touch = safe_field(pop_numkey, "mTouch")
    if m_touch then
        local e = safe_call(m_touch, "getEngineId")
        if e == 0 or e == 1 then eng = e end
    end

    local screen_rect, in_scr = get_screen_mouse_coords(eng)
    if not screen_rect then return boxes, nil end

    -- Priority 1: Read live GUI item bounds from _Tenkey._InputList (via.gui.SimpleList)
    local tenkey = safe_field(pop_numkey, "_Tenkey")
    local input_list = tenkey and safe_field(tenkey, "_InputList")
    if tenkey and input_list and safe_call(input_list, "get_ActualVisible") ~= false then
        local rtt_w, rtt_h = get_gui_rtt_size(tenkey)
        local item_sz = safe_call(input_list, "get_ItemSize")
        local iw, ih = read_size(item_sz)
        if not iw or iw < 10 then iw = 140.0 end
        if not ih or ih < 10 then ih = 110.0 end
        local cp = safe_call(input_list, "get_ItemControlPoint")
        if type(cp) ~= "number" then cp = 5 end

        local items = safe_call(input_list, "get_ItemInstTbl") or safe_call(input_list, "get_Items")
        if items then
            local count = safe_call(items, "get_Length") or 0
            for i = 0, math.min(count - 1, 11) do
                local item = safe_call(items, "get_Item", i)
                if item and safe_call(item, "get_ActualVisible") ~= false then
                    local gx, gy = read_vec(safe_call(item, "get_GlobalPosition"))
                    if gx and gy then
                        local idx = safe_call(item, "get_GlobalIndex")
                        if type(idx) ~= "number" or idx < 0 or idx > 11 then idx = i end
                        local wx, wy, ww, wh = rtt_rect_to_window(screen_rect, rtt_w, rtt_h, gx, gy, iw, ih, cp)
                        local is_hit = in_scr and point_in_rect(pointer.x, pointer.y, wx, wy, ww, wh)
                        local b = {
                            idx = idx,
                            label = "Key:" .. (NUMKEY_LABELS[idx] or tostring(idx)),
                            x = wx,
                            y = wy,
                            w = ww,
                            h = wh,
                            hit = is_hit,
                        }
                        table.insert(boxes, b)
                        if is_hit and not hit_box then hit_box = b end
                    end
                end
            end
        end
    end

    -- Priority 2: Calibrated NDS 3x4 keypad fallback inside popup rect (1..9 / BS, 0, OK)
    if #boxes == 0 then
        local bx0, by0, bw0, bh0 = 68.0, 44.0, 120.0, 124.0
        if m_touch then
            local l = safe_call(m_touch, "getGlobalTouchLeft") or 0
            local t = safe_call(m_touch, "getGlobalTouchTop") or 0
            local r = safe_call(m_touch, "getGlobalTouchRight") or 0
            local b = safe_call(m_touch, "getGlobalTouchBottom") or 0
            if (r - l) >= 48 and (b - t) >= 48 then
                bx0, by0, bw0, bh0 = l + 8.0, t + 28.0, (r - l) - 16.0, (b - t) - 36.0
            end
        end
        local grid = {
            { 1, 2, 3 },
            { 4, 5, 6 },
            { 7, 8, 9 },
            { 10, 0, 11 },
        }
        local cw = bw0 / 3.0
        local ch = bh0 / 4.0
        for row = 1, 4 do
            for col = 1, 3 do
                local idx = grid[row][col]
                local wx, wy, ww, wh = nds_rect_to_window(
                    eng,
                    bx0 + (col - 1) * cw,
                    by0 + (row - 1) * ch,
                    cw,
                    ch
                )
                if wx then
                    local is_hit = in_scr and point_in_rect(pointer.x, pointer.y, wx, wy, ww, wh)
                    local b = {
                        idx = idx,
                        label = "Key:" .. (NUMKEY_LABELS[idx] or tostring(idx)),
                        x = wx,
                        y = wy,
                        w = ww,
                        h = wh,
                        hit = is_hit,
                    }
                    table.insert(boxes, b)
                    if is_hit and not hit_box then hit_box = b end
                end
            end
        end
    end

    return boxes, hit_box
end

-- ============================================================================
-- Install Hooks
-- ============================================================================
local function install_hook(type_name, method_name, pre_fn, post_fn)
    local td = sdk.find_type_definition(type_name)
    if not td then
        log.warn("[" .. MOD_NAME .. "] Type not found: " .. type_name)
        return
    end
    local method = td:get_method(method_name)
    if not method then
        log.warn("[" .. MOD_NAME .. "] Method not found: " .. type_name .. "." .. method_name)
        return
    end
    sdk.hook(method, pre_fn, post_fn)
    log.info("[" .. MOD_NAME .. "] Hooked " .. type_name .. "." .. method_name)
end

local function get_active_pad_mask()
    local mask = 0
    if pad_inject.active then mask = mask | pad_inject.mask end
    if ds_pulse.mask ~= 0 then mask = mask | ds_pulse.mask end
    return mask
end

-- ============================================================================
-- Game MKB Suppression & Forwarding Hooks (keeps Gamepad & Launcher 100% intact)
-- ============================================================================
local apply_mkb_stack = {}
install_hook("ace.cGameInput", "applyFromMouseKeyboard",
    function(args)
        local obj = sdk.to_managed_object(args[2])
        local is_ingame_mkb = false
        if obj and td_mkb_ingame then
            local ok_td, obj_td = pcall(function() return obj:get_type_definition() end)
            if ok_td and obj_td == td_mkb_ingame then
                is_ingame_mkb = true
                local addr = sdk.to_int64(args[2])
                if addr ~= 0 then
                    ctx.cached_mkb_ingame_addr = addr
                end
            end
        end
        table.insert(apply_mkb_stack, is_ingame_mkb and obj or false)
    end,
    function(retval)
        local obj = table.remove(apply_mkb_stack)
        if obj and cfg.enabled and cfg.enable_custom_keybinds then
            local mask = compute_custom_pad_mask()
            if cfg.override_game_mkb then
                -- Clear ONLY the 12 DS ingame keys (preserve _TouchPos / _MouseDeltaPos!)
                for k = 0, 11 do
                    safe_call(obj, "clearKey", k)
                end
                ctx.mkb_suppressed_count = ctx.mkb_suppressed_count + 1
            end
            -- Forward our context-split custom keybinds into _Keys so direct readers see them too
            for k = 0, 11 do
                local bit = INGAME_KEY_TO_DS_BIT[k]
                if bit and (mask & bit) ~= 0 then
                    safe_call(obj, "enableSuccess", k)
                end
            end
        end
        return retval
    end
)

local ingame_success_stack = {}
install_hook("app.cIngameInputBase", "success",
    function(args)
        local entry = false
        if cfg.enabled and cfg.enable_custom_keybinds and ctx.cached_mkb_ingame_addr ~= 0 then
            if sdk.to_int64(args[2]) == ctx.cached_mkb_ingame_addr then
                entry = sdk.to_int64(args[3]) & 0xFFFFFFFF
            end
        end
        table.insert(ingame_success_stack, entry)
    end,
    function(retval)
        local key_enum = table.remove(ingame_success_stack)
        if key_enum ~= false then
            local bit = INGAME_KEY_TO_DS_BIT[key_enum]
            if bit then
                local mask = (key_enum == 0) and compute_custom_pad_mask() or ctx.last_custom_mask
                local active = (mask & bit) ~= 0
                if cfg.override_game_mkb then
                    return sdk.to_ptr(active and 1 or 0)
                elseif active then
                    return sdk.to_ptr(1)
                end
            end
        end
        return retval
    end
)

-- SF1 story minigames and SF2 touch screens. Keep the game's own timing,
-- scoring and pad handling.
do
    local drag_star, drag, stroke
    function pointer.cancel_gestures()
        drag_star, drag, stroke = nil, nil, nil
    end

    local function track_pointer(hit)
        -- Music checks multiple prompts in one tick. Keep any matching target.
        if state.last_minigame_frame ~= state.frame_count then state.minigame_hit = false end
        state.last_minigame_frame = state.frame_count
        if hit then state.minigame_hit = true end
    end

    local function on_prompt(type_name, method, hit_test, is_active)
        install_hook(type_name, method, function(args)
            if not cfg.enabled or not (cfg.show_custom_cursor or state.pending_lclick) then return end
            local game = sdk.to_managed_object(args[2])
            if is_active and not is_active(game) then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            local key = inside and hit_test(game, x, y)
            track_pointer(key)
            if key and state.pending_lclick then
                state.pending_lclick = false
                inject_dialog_key(key, nil)
            end
        end, function(retval) return retval end)
    end

    -- Rodeo positions in main-panel DS coordinates, indexed by mDir.
    local prompts = {[0] = {196, 83}, {128, 29}, {61, 86}, {127, 144}}
    on_prompt("app.rr1.cGameIcon00", "checkKEY", function(icon, x, y)
        local center = prompts[safe_field(icon, "mDir")]
        if center and math.abs(x - center[1]) <= 22 and math.abs(y - center[2]) <= 22 then
            return safe_field(icon, "mKeyType")
        end
    end)

    -- Music checks each arrow separately. Include the key labels next to them.
    on_prompt("app.rr1.cGameIcon01", "chkTouch", function(icon, x, y)
        local index = safe_field(safe_field(icon, "mGameIcon01Work"), "mSeqNo")
        local positions = safe_field(icon, "touchPosTbl")
        if not positions or not index or index < 0 or index >= 4 then return end
        local target = positions[index]
        local cx, cy = safe_field(target, "PosX"), safe_field(target, "PosY")
        if cx and cy and math.abs(x - cx) <= 28 and math.abs(y - cy) < 18 then
            return safe_field(target, "Key")
        end
    end)

    -- Duck Drop stacks the panels. Only the lower (main) panel fires the rocket.
    on_prompt("app.rr1.cAhiruOtosiGame", "moveShotWait", function() return KEY_X end, function(game)
        return safe_field(game, "mRno0") == 5
    end)

    -- Gemini's sonar and its key prompt sit above Mega Man on the field.
    on_prompt("app.rr1.cRescueDenpaGame", "checkSearch", function(_, x, y)
        if math.abs(x - 128) <= 16 and math.abs(y - 49) <= 13 then return KEY_Y end
    end, function(game)
        return safe_field(game, "isShowSonerIcon") and safe_field(game, "isShowIcon")
    end)

    -- Constellations share 13 panels. Unused panels overlap the middle of the board.
    local function star_at(gui, x, y)
        local panels = safe_field(gui, "starPanel")
        local nearest, best = nil, 12 * 12
        for i = 0, (safe_call(panels, "get_Length") or 0) - 1 do
            local panel = panels[i]
            if safe_call(panel, "get_Visible") then
                local gx, gy = read_vec(safe_call(panel, "get_GlobalPosition"))
                if gx and gy then
                    local dx, dy = x - gx * NDS_W / BASE_SCREEN_W, y - gy * NDS_H / BASE_SCREEN_H
                    local dist = dx * dx + dy * dy
                    if dist <= best then nearest, best = i, dist end
                end
            end
        end
        return nearest
    end

    -- Writing cursor directly leaves the old highlight and line endpoint in place.
    -- Find a shortest path on this board, then let CursorMove update both.
    local directions = {Up = KEY_UP, Down = KEY_DOWN, Left = KEY_LEFT, Right = KEY_RIGHT}
    local function move_to_star(gui, target)
        local cursor = safe_field(gui, "cursor")
        if cursor == target then return true end
        local moves = safe_field(gui, "cursorMoveDataList")
        local count = safe_call(moves, "get_Length") or 0
        if not cursor or cursor < 0 or cursor >= count or target >= count then return false end
        local queue, paths = {cursor}, {[cursor] = {}}
        for _, from in ipairs(queue) do
            local neighbors = moves[from]
            for dir, key in pairs(directions) do
                local to = safe_field(neighbors, dir)
                if to and to >= 0 and to < count and not paths[to] then
                    local path = {table.unpack(paths[from])}
                    path[#path + 1] = key
                    if to == target then
                        for _, step in ipairs(path) do safe_call(gui, "CursorMove", step) end
                        return safe_field(gui, "cursor") == target
                    end
                    paths[to] = path
                    queue[#queue + 1] = to
                end
            end
        end
        return false
    end

    local function star_target(gui, x, y)
        if x >= 181 and x <= 249 then
            if math.abs(y - 40) <= 16 then return KEY_B end
            if math.abs(y - 96) <= 16 then return KEY_Y end
            if math.abs(y - 152) <= 16 then return KEY_START end
        else
            local index = star_at(gui, x, y)
            if index then return KEY_A, index end
        end
    end

    -- A tap selects one end. Releasing a drag on a different star selects the other.
    -- Let the game handle duplicates, undo, validation and all button transitions.
    install_hook("app.rr1.cStarGame", "move", function(args)
        if not cfg.enabled or state.clicks_blocked_by_ui or rebind.active then
            drag_star = nil
            return
        end
        local click = state.pending_lclick
        local releasing = drag_star ~= nil and not pointer.down
        if not click and not releasing and not cfg.show_custom_cursor then return end
        local origin = drag_star
        if click or releasing then drag_star = nil end
        local game = sdk.to_managed_object(args[2])
        local mode = safe_field(safe_field(game, "mParam"), "mRno0")
        if mode ~= 0 and mode ~= 1 then return end
        local gui = safe_field(game, "mConstellationMiniGameGUI")
        if not gui then return end
        local _, inside, _, _, x, y = get_screen_mouse_coords(0)
        local key, index
        if inside then key, index = star_target(gui, x, y) end
        track_pointer(key)
        if not key then return end
        if not click and (not releasing or not index or mode ~= 1
            or index == origin or safe_field(gui, "startIndex") ~= origin) then return end
        if index then
            if not move_to_star(gui, index) then return end
            if click and pointer.down and mode == 0 then drag_star = index end
        end
        state.pending_lclick = false
        inject_dialog_key(key, nil)
    end, function(retval) return retval end)

    local function scroll_target(layout, first, count, x, y, inside)
        local group = layout.group or layout
        local steps = state.scroll_list == group and kb_state.scroll_steps or 0
        state.scroll_list, state.scroll_frame = group, state.frame_count
        kb_state.scroll_steps = 0
        local cols = layout.cols or 1
        local last = math.ceil(count / cols) - layout.rows
        if drag and (drag.layout ~= layout or drag.kind ~= pointer.type
            or state.frame_count - drag.frame > 1 or state.pending_lclick) then drag = nil end
        if last <= 0 then drag = nil; return end

        local row = first // cols
        local track = inside and math.abs(x - layout.arrow) <= 8
            and y > layout.up + 9 and y < layout.down - 9
        -- Short lists have a taller thumb. Keep the grab point fixed.
        local track_height = layout.down - layout.up - 22
        local half = layout.thumb_half or math.max(11, math.floor(track_height * layout.rows / (last + layout.rows) / 2))
        local start, finish = layout.up + 11 + half, layout.down - 11 - half
        local travel = finish - start
        local center = start + travel * row / last
        -- A fast mouse drag can leave the thumb before the button edge is
        -- sampled. Use the preceding hover only for movement within the list.
        local grab = track and y
        if pointer.trig and pointer.type == "mouse" and layout.thumb_frame == state.frame_count - 1
            and inside and x >= layout.left and y >= layout.top and y <= layout.down - 9
            and (x < layout.arrow - 12 or track or (layout.wheel_right and x > layout.arrow + 12
                and x <= layout.wheel_right)) and math.abs(y - layout.thumb_y) >= 3 then
            grab = layout.thumb_y
        end
        if track and not pointer.down and pointer.type == "mouse" and math.abs(y - center) <= half then
            layout.thumb_y, layout.thumb_frame = y, state.frame_count
        end
        if grab and state.pending_lclick then
            state.pending_lclick = false
            local offset = grab - center
            drag = {layout = layout, kind = pointer.type, offset = math.abs(offset) <= half and offset or 0}
        end
        if track or drag then track_pointer(true) end
        local target, wheel
        if drag then
            target = math.floor((y - drag.offset - start) * last / travel + 0.5)
            drag.frame = state.frame_count
            if not pointer.down then drag = nil end
        elseif steps ~= 0 and not state.pending_lclick then
            target, wheel = row + steps, true
        else
            return
        end
        return math.max(0, math.min(last, target)) * cols, wheel
    end

    local function face_target(screen, grid, x, y, inside, page, col, row)
        if not col or not row then return end
        local view = safe_field(screen, "_FaceSelectMenu")
        -- _FaceIndexes only covers loaded rows. The resource array includes every slot except the trailing gap.
        local count = safe_call(safe_field(screen, "_HighresUVResources"), "get_Length")
        local top = safe_call(view, "getCurrentTopIndex", grid.cols)
        if not count or count <= 0 or not top then return end
        local first = top * grid.cols
        local target, wheel = scroll_target(grid, first, count, x, y, inside)
        if not target and inside and math.abs(x - grid.arrow) <= 8 then
            if math.abs(y - grid.up) <= 9 then page(true); return end
            if math.abs(y - grid.down) <= 9 then page(false); return end
        end
        local dx, dy = x - grid.left, y - grid.top
        local c, r = math.floor(dx / 35), math.floor(dy * 3 / 124)
        local slot = inside and c >= 0 and c < grid.cols and r >= 0 and r < grid.rows
            and dx - c * 35 < 32 and dy - r * 124 / 3 < 38.5 and r * grid.cols + c
        local hit = slot and (target or first) + slot < count
        if hit then track_pointer(true) end
        if not target and not (hit and (state.pending_lclick or should_hover_move_cursor())) then return end
        if target and not (wheel and cfg.hover_moves_cursor and hit) then
            slot = (row - top) * grid.cols + col
        end
        local index = math.min(count - 1, (target or first) + slot)
        return index % grid.cols, index // grid.cols, target and target ~= first and target // grid.cols, hit and not target
    end

    -- SF1 Transer menus.
    ;(function()
        local function active_screen(args)
            if not state.focused or not cfg.enabled or state.clicks_blocked_by_ui or rebind.active then return end
            return sdk.to_managed_object(args[2])
        end

        -- MainMenu._ButtonList uses three rows with different origins and a short Exit button.
        local function menu_target(x, y)
            local row, first, cols, left
            if y >= 38 and y < 252 then
                row, first, cols, left = 0, 0, 3, 40
            elseif y >= 399 and y < 613 then
                row, first, cols, left = 1, 3, 4, 28
            elseif y >= 653 and y < 867 then
                row, first, cols, left = 2, 7, 3, 28
            else
                return
            end
            local col = math.floor((x - left) / 356)
            if col < 0 or col >= cols or x - left - col * 356 >= 316 then return end
            if first + col == 9 and math.abs(y - 760) > 64 then return end
            return first + col, row, col
        end

        install_hook("app.rr1.cSubscrn", "moveSubscrn", function(args)
            local screen = active_screen(args)
            local menu = safe_field(screen, "_MainMenu")
            if not safe_call(menu, "isOpened") then return end
            local _, inside, u, v = get_screen_mouse_coords(0)
            local index, row, col
            if inside then
                index, row, col = menu_target(u * BASE_SCREEN_W, v * BASE_SCREEN_H)
            else
                local _, in_sub, _, _, x, y = get_screen_mouse_coords(1)
                if not in_sub then return end
                -- The personal status panel has a second Exit shortcut.
                if math.abs(x - 220) <= 12 and math.abs(y - 168) <= 6 then
                    index, row, col = 9, 2, 2
                end
            end
            track_pointer(index)
            local key
            if state.pending_rclick and cfg.right_click_cancel then
                state.pending_rclick = false
                key = KEY_B
            elseif index and (state.pending_lclick or should_hover_move_cursor()) then
                local previous = safe_field(screen, "mSelNo")
                if previous ~= index then
                    -- selNoSub rebuilds the active button from the row's remembered column.
                    local lines = safe_field(screen, "mLine")
                    local old_row = safe_field(screen, "mLineCtr")
                    local ok, old_col = pcall(function() return lines[row] end)
                    if not ok or not old_row or not previous then return end
                    if not pcall(function() lines[row] = col end) then return end
                    local moved = safe_set_field(screen, "mLineCtr", row)
                    if moved then safe_call(screen, "selNoSub") end
                    if not moved or safe_field(screen, "mSelNo") ~= index then
                        pcall(function() lines[row] = old_col end)
                        safe_set_field(screen, "mLineCtr", old_row)
                        safe_set_field(screen, "mSelNo", previous)
                        state.pending_lclick = false
                        return
                    end
                    safe_call(menu, "setSelectedIndex", index)
                end
                if state.pending_lclick then
                    state.pending_lclick = false
                    key = index == 9 and KEY_B or KEY_A
                end
            end
            if key then
                local trg = safe_field(screen, "mKeyTrg")
                if trg and safe_set_field(screen, "mKeyTrg", trg | key) then
                    state.injected_count = state.injected_count + 1
                end
            end
        end, function(retval) return retval end)

        local key_items = {sub = true, left = 9, top = 40, bottom = 104, rows = 4, cols = 2,
            arrow = 243, up = 33, down = 111, thumb_half = 8}

        install_hook("app.rr1.cSubItem", "move", function(args)
            local screen = active_screen(args)
            local p = safe_field(screen, "mParam")
            -- Some item descriptions wait for a page turn while the list stays interactive.
            if safe_field(p, "mRno0") ~= 3 or state.in_choice_dialog then return end
            local sub = safe_field(p, "isSubCardWindow")
            if sub == nil then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(1)
            local footer = y >= 115 and y < 124
            local switch = inside and ((y < 16 and math.abs(x - (sub and 239 or 16)) <= 10)
                or (footer and x >= (sub and 195 or 201) and x < 232))
            local exit = inside and footer and x >= 232
            track_pointer(switch or exit)
            if inside and state.pending_rclick and cfg.right_click_cancel then
                state.pending_rclick = false
                inject_dialog_key(KEY_B, nil)
                return
            elseif state.pending_lclick and (switch or exit) then
                state.pending_lclick = false
                inject_dialog_key(exit and KEY_B or (sub and KEY_R or KEY_L), nil)
                return
            end

            -- Each tab remembers its top row, visible row and column independently.
            local side = sub and "L" or "R"
            local count = safe_field(p, sub and "mSubCardNum" or "mKeyItemNum")
            local first = safe_field(p, "mSelNo" .. side)
            if not count or count <= 0 or not first then return end
            local target, wheel
            if not sub then target, wheel = scroll_target(key_items, first * 2, count, x, y, inside) end
            local top = target and target // 2 or first
            local row, col = math.floor((y - 40) / 16), x >= 121 and 1 or 0
            local hit = inside and x >= 9 and x < 234 and row >= 0 and row < (sub and 3 or 4)
                and (top + row) * 2 + col < count
            if hit then track_pointer(true) end
            if not target and not (hit and (state.pending_lclick or should_hover_move_cursor())) then return end
            local old_row, old_col = safe_field(p, "mCurNo" .. side), safe_field(p, "mCurFlag" .. side)
            if not old_row or not old_col then return end
            if target and not (wheel and cfg.hover_moves_cursor and hit) then
                row, col = old_row, old_col
                if (top + row) * 2 + col >= count then col = 0 end
            end
            if top ~= first or row ~= old_row or col ~= old_col then
                if not safe_set_field(p, "mSelNo" .. side, top)
                    or not safe_set_field(p, "mCurNo" .. side, row)
                    or not safe_set_field(p, "mCurFlag" .. side, col) then return end
                safe_call(safe_field(screen, "mItemWindowGUI"),
                    sub and "setSubCardSelectItem" or "setKeyItemSelectItem", top, row, col)
                local refresh = safe_field(p, "mRefleshMess")
                if refresh then pcall(function() refresh[sub and 0 or 1] = true end) end
            end
            if not target and state.pending_lclick then
                state.pending_lclick = false
                if sub then inject_dialog_key(KEY_A, nil) end
            end
        end, function(retval) return retval end)

        -- Cards share a five-row list. The Card Box mirrors the scrollbar.
        local function card_layout(left, right, arrow)
            return {sub = true, left = math.min(left, arrow - 8), top = 20, bottom = 182,
                rows = 5, x1 = left, x2 = right, arrow = arrow, up = 23, down = 179,
                wheel_right = arrow < left and right or nil, thumb_half = 9}
        end
        local preview = card_layout(129, 236, 246)
        local deck = card_layout(132, 239, 247)
        local box = card_layout(20, 128, 11)

        local confirm_frame = -100
        local function menu_button(hit, key)
            if not hit then return end
            track_pointer(true)
            if state.pending_lclick then
                state.pending_lclick = false
                if key == KEY_A then confirm_frame = state.frame_count end
                inject_dialog_key(key, nil)
            end
            return true
        end

        local function menu_screen(args, engine)
            local screen = active_screen(args)
            if not screen or state.in_choice_dialog then return end
            state.sf1_menu_frame = state.frame_count
            -- A queued confirm must reach the native handler before hover can change its target.
            if state.frame_count - confirm_frame <= 1 and not state.pending_lclick then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(engine or 1)
            if inside and state.pending_rclick and cfg.right_click_cancel then
                state.pending_rclick = false
                inject_dialog_key(KEY_B, nil)
                return
            end
            return screen, x, y, inside
        end

        -- Let the native handler take the last step so it rebuilds the card
        -- images and stats before a queued confirm reaches the new selection.
        local function step_to(screen, field, index)
            local old, rep = safe_field(screen, field), safe_field(screen, "mKeyRep")
            local dir = index == 0 and KEY_UP or KEY_DOWN
            if not old or not rep or not safe_set_field(screen, field, index == 0 and 1 or index - 1) then return end
            if safe_set_field(screen, "mKeyRep", dir) and safe_set_field(screen, "mKeyTrg", dir) then return true end
            safe_set_field(screen, "mKeyRep", rep)
            safe_set_field(screen, field, old)
        end

        local function dragging(list)
            return drag and drag.layout == list and drag.kind == pointer.type
                and state.frame_count - drag.frame <= 1 and not state.pending_lclick
        end

        local function card_scroll(screen, list, suffix, count, x, y, inside)
            local first = safe_field(screen, "mSelNo" .. suffix)
            if not first or not count or count <= 0 then return end
            local target, wheel = scroll_target(list, first, count, x, y, inside)
            if not target and inside and math.abs(x - list.arrow) <= 8 and (y >= 20 and y <= 32 or y >= 170 and y <= 182) then
                if list ~= preview then
                    menu_button(true, y <= 32 and KEY_L or KEY_R)
                    return
                end
                track_pointer(true)
                if not state.pending_lclick then return end
                state.pending_lclick = false
                target = math.max(0, math.min(count - list.rows, first + (y <= 32 and -list.rows or list.rows)))
            end
            if list == preview then
                local gui, cards = safe_field(screen, "_BattleCardDeckMenu"), safe_field(screen, "mpDeck")
                if not target or target == first or not gui or not cards then return end
                if not safe_set_field(screen, "mSelNo", target) then return end
                -- Native paging moves the list, then fills the recycled rows.
                safe_call(gui, "updateBattleCardList", target, 0)
                safe_call(gui, "setBattleCardInfo", cards, target)
                return
            end
            local row = math.floor((y - list.top) * list.rows / (list.bottom - list.top))
            local top = target or first
            local hit = inside and x >= list.x1 and x < list.x2 and row >= 0 and row < list.rows
                and top + row < count
            if hit then track_pointer(true) end
            if not target and not (hit and (state.pending_lclick or should_hover_move_cursor())) then return end
            local old = safe_field(screen, "mCurNo" .. suffix)
            if not old then return end
            if target and not (wheel and cfg.hover_moves_cursor and hit) then row = old end
            if top ~= first or row ~= old then
                if not safe_set_field(screen, "mSelNo" .. suffix, top) then return end
                if not safe_set_field(screen, "mCurNo" .. suffix, row) then
                    safe_set_field(screen, "mSelNo" .. suffix, first)
                    return
                end
                return top, row, hit and not target
            end
            return nil, nil, hit and not target
        end

        local function folders(args, options)
            local screen, x, y, inside = menu_screen(args)
            if not screen then return end
            if dragging(preview) then
                card_scroll(screen, preview, "", safe_field(screen, "mDeckChipNum"), x, y, inside)
                return
            end
            if inside and menu_button(math.abs(x - 48) <= 12 and math.abs(y - 173) <= 5, KEY_B) then return end
            local gui = safe_field(screen, "_BattleCardDeckMenu")
            if inside and options and x >= 10 and x < 108 and y >= 114 and y < 157 then
                local index = math.floor((y - 114) / 14.4)
                -- The spare folder hides Edit but keeps all three GUI slots.
                if index == 2 and safe_field(screen, "mDeckNo") == 2 then return end
                if state.pending_lclick or should_hover_move_cursor() then
                    if not safe_set_field(screen, "mMenuSel", index) then return end
                    safe_call(gui, "setSelectedFolderMenuIndex", index)
                end
                menu_button(true, KEY_A)
            elseif inside and not options and x >= 6 and x < 112 and y >= 22 and y < 101 then
                local index = y < 50 and 0 or y < 74 and 1 or 2
                if index >= (safe_field(screen, "mDeckNum") or 0) then return end
                if (state.pending_lclick or should_hover_move_cursor()) and index ~= safe_field(screen, "mDeckNo") then
                    if not step_to(screen, "mDeckNo", index) then return end
                end
                menu_button(true, KEY_A)
            else
                card_scroll(screen, preview, "", safe_field(screen, "mDeckChipNum"), x, y, inside)
            end
        end
        install_hook("app.rr1.cSubdeckSel", "selectFolder", function(args) folders(args, false) end, function(v) return v end)
        install_hook("app.rr1.cSubdeckSel", "selectMenu", function(args) folders(args, true) end, function(v) return v end)

        install_hook("app.rr1.cSubdeck", "editFolder", function(args)
            local screen, x, y, inside = menu_screen(args)
            if not screen then return end
            local page = safe_field(screen, "mView")
            if page ~= 0 and page ~= 1 then return end
            local back = page == 1
            if inside and not dragging(back and box or deck) then
                if menu_button(y < 16 and math.abs(x - (back and 18 or 238)) <= 10,
                    back and KEY_LEFT or KEY_RIGHT) then return end
                if y >= 175 and y < 185 then
                    if menu_button(math.abs(x - (back and 226 or 88)) <= 11, KEY_B)
                        or menu_button(math.abs(x - (back and 201 or 64)) <= 11, KEY_X)
                        or menu_button(back and x >= 149 and x < 188, KEY_Y)
                        or menu_button(not back and x >= 28 and x < 50, KEY_START) then return end
                end
            end
            local suffix = back and "2" or ""
            local count = safe_field(screen, "mMaxNum" .. suffix)
            local top, row, hit = card_scroll(screen, back and box or deck, suffix, count, x, y, inside)
            if top then
                -- A direction key starts a multi-frame animation that skips
                -- editFolder. Refresh directly so drag and wheel stay live.
                local gui = safe_field(screen, "_BattleCardDeckEdit")
                local cards = safe_field(screen, back and "mpBack" or "mpDeck")
                local order = safe_field(screen, back and "_BACK_IDX_BUFF" or "_FOLDER_IDX_BUFF")
                safe_call(gui, "updateCardListOffset", page, top)
                if cards and order then
                    safe_call(gui, "updateCardList", page, cards, order, top, count)
                    -- The visible order can differ from the backing array after sorting.
                    local index = top + row < #order and safe_field(order[top + row], "m_value")
                    if index and index < #cards then safe_call(gui, "viewBattleCardInfo", page, cards[index]) end
                end
            end
            menu_button(hit, KEY_A)
        end, function(v) return v end)

        install_hook("app.rr1.cSubdeck", "sortEditFolder", function(args)
            local screen, x, y, inside = menu_screen(args)
            if not screen or not inside then return end
            local back = safe_field(screen, "mView") == 1
            local left = back and 168 or 8
            if x < left or x >= left + 75 or y < 49 or y >= 158 then return end
            local row = math.floor((y - 49) / 15.6)
            if state.pending_lclick or should_hover_move_cursor() then
                if not safe_set_field(screen, back and "mSortCurNo2" or "mSortCurNo", row) then return end
                safe_call(safe_field(screen, "_BattleCardDeckEdit"), "setSortMenuSelectedIndex", row)
            end
            menu_button(true, row == 6 and KEY_B or KEY_A)
        end, function(v) return v end)

        local function library_page(kind, page, suffix)
            install_hook("app.rr1.cSubLibrary", "move" .. kind .. "Lib", function(args)
                local screen, x, y, inside = menu_screen(args)
                if not screen or safe_field(screen, "mViewMode") ~= page then return end
                if inside and not dragging(deck) then
                    if menu_button(y < 16 and page > 0 and x < 19, KEY_LEFT)
                        or menu_button(y < 16 and page < 2 and x >= 237, KEY_RIGHT)
                        or menu_button(math.abs(x - 63) <= 11 and math.abs(y - 180) <= 5, KEY_B) then return end
                end
                local top, row, hit = card_scroll(screen, deck, suffix,
                    safe_field(screen, "mMaxNum" .. suffix), x, y, inside)
                if top then
                    local gui = safe_field(screen, "_Library")
                    safe_call(gui, "updateCardListOffset", page, top)
                    -- A jump can skip every cached row. Refill from the same
                    -- buffer as native paging before displaying the selection.
                    local buffer = safe_field(screen, "_SUBLIBRARY_" .. kind:upper() .. "_BUFF")
                    if buffer then
                        safe_call(gui, "updateCardList", page, buffer, top, safe_field(screen, "mMaxNum" .. suffix), false)
                    end
                    safe_call(gui, "setSelectedIndex", page, top + row)
                    safe_call(screen, "view" .. kind .. "Card")
                end
                menu_button(hit, KEY_A)
            end, function(v) return v end)
        end
        library_page("Standard", 0, "")
        library_page("Mega", 1, "2")
        library_page("Giga", 2, "3")

        -- The status page in the Transer has only an Exit guide. The editable
        -- profile is opened from the centre slot of the Brother screen.
        install_hook("app.rr1.cSubscrn", "waitMenuSubscrn", function(args)
            if safe_field(active_screen(args), "mSelNo") ~= 0 then return end
            local screen, x, y, inside = menu_screen(args)
            if screen and inside then
                menu_button(math.abs(x - 220) <= 12 and math.abs(y - 168) <= 6, KEY_B)
            end
        end, function(v) return v end)

        -- Inline RR1 menus use the text manager without entering a choice
        -- command. Only accept indices backed by the current set of panels.
        local function inline_menu(x, y)
            local ok, tm = pcall(function() return fn_get_rr_text:call(nil) end)
            if not ok or not tm then return end
            local count = safe_field(tm, "mCursolNum")
            if not count or count <= 0 then return end
            local players = safe_field(tm, "_MessagePlayer")
            local win = players and safe_field(players[1], "_TextWindow")
            local panels = safe_field(win, "_Panels")
            if not panels then return end
            for i = 0, math.min(count, #panels) - 1 do
                local panel = panels[i]
                local px, py = read_vec(safe_call(panel, "get_GlobalPosition"))
                local width = safe_field(win, "_CurrentSelectionMaxWidth") or 360
                if px and py and safe_call(panel, "get_ActualVisible") ~= false
                    and x * 5.625 >= px - 72 and x * 5.625 <= px + math.max(width, 360)
                    and math.abs(y * 5.625 - py) <= 36 then
                    if state.pending_lclick or should_hover_move_cursor() then
                        if not safe_set_field(tm, "mCursolSelectIndex", i) then return end
                        safe_call(win, "setSelectedIndex(System.UInt32)", i)
                    end
                    return menu_button(true, KEY_A)
                end
            end
        end

        local function brother_slot(x, y)
            if x >= 101 and x <= 155 and y >= 52 and y <= 133 then return 6, 1 end
            local row = math.floor((y - 10) / 54.5)
            if row < 0 or row > 2 or math.abs(y - 37.5 - row * 54.5) > 24 then return end
            if x >= 6 and x <= 81 then return row, 0, row end
            if x >= 176 and x <= 251 then return row + 3, 2, row end
        end

        install_hook("app.rr1.cSubBrotherView", "normalBrotherView", function(args)
            local s = active_screen(args)
            local mode = safe_field(s, "mRno")
            if safe_field(s, "mType") ~= 0 or (mode ~= 2 and mode ~= 3) then return end
            local screen, x, y, inside = menu_screen(args)
            if not screen or not inside then return end
            if mode == 3 then inline_menu(x, y); return end
            if menu_button(safe_field(s, "mCurNo") ~= 6 and x >= 104 and x <= 139 and math.abs(y - 157.5) <= 5, KEY_X)
                or menu_button(x >= 104 and x <= 127 and math.abs(y - 168) <= 5, KEY_B) then return end
            local index, column, row = brother_slot(x, y)
            if not index then return end
            if (state.pending_lclick or should_hover_move_cursor()) and safe_field(screen, "mCurNo") ~= index then
                if not safe_set_field(screen, "mLineNo", column)
                    or (row and not safe_set_field(screen, "mSelNo", row))
                    or not safe_set_field(screen, "mCurNo", index) then return end
                safe_call(safe_field(screen, "_BrotherCard"), "setSelectedIndex", index == 6 and 0 or index + 1)
            end
            menu_button(true, KEY_A)
        end, function(v) return v end)

        local function select_entry(screen, field, gui, method, index)
            if (state.pending_lclick or should_hover_move_cursor()) and safe_field(screen, field) ~= index then
                if not safe_set_field(screen, field, index) then return end
                safe_call(safe_field(screen, gui), method, index)
            end
            menu_button(true, KEY_A)
        end

        install_hook("app.rr1.cSubInfoScrn", "moveContensCursor", function(args)
            if safe_field(active_screen(args), "mRno") ~= 2 then return end
            local s, x, y, inside = menu_screen(args)
            if not inside then return end
            if menu_button(safe_field(s, "mType") == 0 and x <= 27 and y <= 16, KEY_X) then return end
            if x < 205 or x > 252 then return end
            local index = y < 53.5 and 0 or 1
            if math.abs(y - 41 - 25 * index) <= 11 then
                select_entry(s, "mCurNo2", "_PersonalPage", "setMenuSelectedIndex", index)
            end
        end, function(v) return v end)

        install_hook("app.rr1.cSubInfoScrn", "moveEditCursor", function(args)
            if safe_field(active_screen(args), "mRno") ~= 2 then return end
            local s, x, y, inside = menu_screen(args)
            if not inside or x < 90 or x > 166 then return end
            local index = math.floor((y * 5.625 - 296) / 88)
            if index >= 0 and index < 6 then
                select_entry(s, "mCurNo", "_PersonalPage", "setEditMenuSelectedIndex", index)
            end
        end, function(v) return v end)

        local faces = {left = 34.7, top = 39, bottom = 160, cols = 5, rows = 3, arrow = 219.5, up = 39, down = 160, thumb_half = 7}
        install_hook("app.rr1.cSubFace", "selectMoveMain", function(args)
            local p = safe_field(active_screen(args), "mParam")
            if safe_field(p, "mRno0") ~= 3 then return end
            local s, x, y, inside = menu_screen(args, 0)
            if not s or menu_button(inside and math.abs(x - 242) <= 12 and math.abs(y - 180) <= 6, KEY_B) then return end
            local col, row = safe_field(p, "mCurNo_X"), safe_field(p, "mCurNo_Y")
            local cx, cy, offset, hit = face_target(s, faces, x, y, inside, function(up)
                menu_button(true, up and KEY_L or KEY_R)
            end, col, row)
            if not cx then return end
            if not safe_set_field(p, "mCurNo_X", cx) or not safe_set_field(p, "mCurNo_Y", cy) then return end
            if offset then safe_call(safe_field(s, "_FaceSelectMenu"), "updateGridOffset", offset) end
            if cx ~= col or cy ~= row or offset then safe_call(s, "updateFaceIcon") end
            menu_button(hit, KEY_A)
        end, function(v) return v end)

        local weapon = {sub = true, left = 115, wheel_right = 246, top = 31, bottom = 55}
        local function warrock(method, mode, view, handle)
            install_hook("app.rr1.cSubWarRockScrn", method, function(args)
                local s = active_screen(args)
                if safe_field(s, "mRno") ~= mode or safe_field(s, "mView") ~= view then return end
                local screen, x, y, inside = menu_screen(args)
                if not inside then return end
                if view == 0 and menu_button(x >= 47 and x <= 68 and math.abs(y - 170) <= 6, KEY_B) then return end
                handle(screen, x, y)
            end, function(v) return v end)
        end

        warrock("moveWarRockScrn", 3, 0, function(s, x, y)
            if menu_button(x >= 227 and y <= 21, KEY_RIGHT)
                or menu_button(x <= 45 and math.abs(y - 170) <= 6, KEY_X) then return end
            -- War Rock draws these two lines without selection panels.
            if x < 64 or x > 200 or y < 130 or y >= 158 then return end
            local ok, tm = pcall(function() return fn_get_rr_text:call(nil) end)
            if not ok or safe_field(tm, "mCursolNum") ~= 2 then return end
            local index = y < 144 and 0 or 1
            if (state.pending_lclick or should_hover_move_cursor()) and safe_field(tm, "mCursolSelectIndex") ~= index then
                if not safe_set_field(tm, "mCursolSelectIndex", index) then return end
                safe_call(safe_field(s, "_TextWindow"), "setSelectedIndex(System.UInt32)", index)
            end
            menu_button(true, KEY_A)
        end)
        warrock("weaponSelMove", 5, 0, function(s, x, y)
            local steps = state.scroll_list == weapon and kb_state.scroll_steps or 0
            state.scroll_list, state.scroll_frame = weapon, state.frame_count
            kb_state.scroll_steps = 0
            if math.abs(y - 43) > 11 or x < 115 or x > 246 then return end
            if steps ~= 0 and not state.pending_lclick then
                inject_dialog_key(steps < 0 and KEY_LEFT or KEY_RIGHT, nil)
            else
                menu_button(true, x < 132 and KEY_LEFT or x >= 228 and KEY_RIGHT or KEY_A)
            end
        end)
        warrock("abilityScrnMove", 23, 1, function(s, x, y)
            if menu_button(y <= 21 and x <= 28, KEY_LEFT)
                or menu_button(y <= 21 and x >= 227, KEY_RIGHT) then return end
            menu_button(x >= 38 and x <= 200 and math.abs(y - 142) <= 7, KEY_A)
        end)
        warrock("pulseScrnMove", 24, 2, function(s, x, y)
            if menu_button(y <= 21 and x <= 28, KEY_LEFT) then return end
            local index = math.floor((y - 121) / 14.5)
            if x >= 6 and x <= 53 and index >= 0 and index < 3 then
                select_entry(s, "mPulseSelNo", "_WarRockCard", "setRockmanSelectedIndex", index)
            end
        end)

        local records = {sub = true, left = 21, top = 28, bottom = 176, rows = 4, arrow = 248, up = 28, down = 172}
        install_hook("app.rr1.cSubRecord", "move", function(args)
            local p = safe_field(active_screen(args), "mParam")
            if safe_field(p, "mRno0") ~= 1 then return end
            local s, x, y, inside = menu_screen(args)
            if not s then return end
            local first, count = safe_field(p, "mSelNo"), safe_field(p, "mRecordNum")
            if not first or not count then return end
            local top, wheel = scroll_target(records, first, count, x, y, inside)
            if inside and not top and x >= 240 and (math.abs(y - 28) <= 8 or math.abs(y - 172) <= 8) then
                menu_button(true, y < 100 and KEY_L or KEY_R)
                return
            end
            local row = math.floor((y - 28) / (112 / 3))
            local hit = inside and x >= 21 and x <= 238 and row >= 0 and row < 4
                and y - 28 - row * (112 / 3) <= 33 and (top or first) + row < count
            if hit then track_pointer(true) end
            if not top and not (hit and (state.pending_lclick or should_hover_move_cursor())) then return end
            if top and not (wheel and cfg.hover_moves_cursor and hit) then row = safe_field(p, "mCurNo") end
            if not safe_set_field(p, "mSelNo", top or first) or not safe_set_field(p, "mCurNo", row) then return end
            safe_set_field(p, "mRefleshFlag", true)
            menu_button(hit, KEY_A)
        end, function(v) return v end)

        install_hook("app.rr1.cSubRecord", "edit", function(args)
            local p = safe_field(active_screen(args), "mParam")
            if safe_field(p, "mRno0") ~= 8 or not safe_field(p, "mRankFlag") then return end
            local _, _, _, inside = menu_screen(args)
            menu_button(inside, KEY_B)
        end, function(v) return v end)
    end)()

    ;(function()
        -- SF2 main menu. The displayed order is the inverse of cSubMenu._MenuTbl.
        local menu_ids = {0, 1, 8, 4, 2, 3, 5, 6, 7}
        local function menu_target(x, y)
            if math.abs(x - 214) <= 24 and math.abs(y - 176) <= 7 then return KEY_B end
            local col, row = math.floor((x - 60) / 64), math.floor((y - 23) / 46)
            if col < 0 or col > 2 or row < 0 or row > 2 then return end
            if math.abs(x - 92 - 64 * col) > 27 or math.abs(y - 46 - 46 * row) > 19 then return end
            local index = row * 3 + col
            return KEY_A, menu_ids[index + 1], index
        end

        -- Deliver a trigger to this subscreen only, after its pad state has been sampled.
        local function press_key(screen, key)
            local pad = safe_field(screen, "member")
            local trg = safe_field(pad, "mKeyTrg")
            if trg and safe_set_field(pad, "mKeyTrg", trg | key) then
                safe_set_field(pad, "mKeyOn", (safe_field(pad, "mKeyOn") or 0) | key)
                safe_set_field(pad, "mKeyRep", (safe_field(pad, "mKeyRep") or 0) | key)
                state.injected_count = state.injected_count + 1
            end
        end

        local function active_screen(args)
            if not state.focused or not cfg.enabled or state.clicks_blocked_by_ui or rebind.active then return end
            local screen = sdk.to_managed_object(args[2])
            local flags = safe_field(safe_field(screen, "member"), "mTutorialFlg")
            if flags and (flags & 1) == 0 then return screen end
        end

        local function activate(screen, action, ...)
            if type(action) == "string" then
                safe_call(screen, action, ...)
            else
                press_key(screen, action)
            end
        end

        local function cancel_screen(screen, inside, action)
            if inside and state.pending_rclick and cfg.right_click_cancel then
                state.pending_rclick = false
                activate(screen, action or KEY_B)
                return true
            end
        end

        install_hook("app.rr2.cSubMenu", "move_move", function(args)
            local screen = active_screen(args)
            if not screen then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            local key, id, index
            if inside then key, id, index = menu_target(x, y) end
            track_pointer(key)
            if cancel_screen(screen, inside) or not key then return end
            if id and (state.pending_lclick or should_hover_move_cursor()) then
                local history = safe_field(safe_field(screen, "mMember"), "mHistry")
                if safe_field(history, "SelNo") ~= id then
                    if not safe_set_field(history, "SelNo", id) then return end
                    safe_call(safe_field(screen, "_MainMenu"), "setSelectedIndex", index)
                end
            end
            if state.pending_lclick then
                state.pending_lclick = false
                press_key(screen, key)
            end
        end, function(retval) return retval end)

        local function button(screen, hit, action, ...)
            if not hit then return false end
            track_pointer(true)
            if state.pending_lclick then
                state.pending_lclick = false
                activate(screen, action, ...)
            end
            return true
        end

        local function exit_button(screen, inside, x, y, cx, cy, action)
            if cancel_screen(screen, inside, action) or button(screen, inside and math.abs(x - cx) <= 24
                and math.abs(y - cy) <= 7, action or KEY_B) then
                drag = nil
                return true
            end
        end

        local function menu_selection(screen, index, gui, method, gui_index)
            if not index then return end
            local history = safe_field(safe_field(screen, "mMember"), "mHistry")
            if safe_field(history, "SelNo") ~= index and (state.pending_lclick or should_hover_move_cursor()) then
                if not safe_set_field(history, "SelNo", index) then return end
                safe_call(safe_field(screen, gui), method, gui_index or index)
            end
            button(screen, true, KEY_A)
        end

        install_hook("app.rr2.cSubPersonal", "movePlayerEdit", function(args)
            local screen = active_screen(args)
            local page = safe_field(screen, "mMember")
            if safe_field(page, "mRno") ~= 1 or safe_field(page, "mStopCursor") ~= 0 then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if not inside or exit_button(screen, inside, x, y, 227, 20) then return end
            local index
            if x >= 103 and x <= 175 and y >= 24 and y <= 125 then index = 0
            elseif x >= 5 and x <= 99 and y >= 60 and y <= 125 then index = 1
            elseif x >= 179 and x <= 251 and y >= 60 and y <= 125 then index = 2
            elseif x >= 3 and x < 191 and y >= 128 and y <= 190 then index = 3 + (x - 3) // 48 end
            menu_selection(screen, index, "_PersonalView", "setSelectedIndex")
        end, function(retval) return retval end)

        -- The portrait handlers read confirm/change before calling keySelectSub.
        install_hook("app.rr2.cSubBrother", "main", function(args)
            local screen = active_screen(args)
            local page = safe_field(screen, "mMember")
            if safe_field(page, "mRno") ~= 0 or safe_field(page, "mCursorView") ~= 1 then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if not inside or exit_button(screen, inside, x, y, 128, 183) then return end
            if math.abs(x - 128) <= 34 and math.abs(y - 168) <= 7 then
                local selected = safe_field(safe_field(page, "mHistry"), "SelNo")
                if selected and selected >= 1 and selected <= 6 then button(screen, true, KEY_X) end
                return
            end
            local index
            if x >= 105 and x <= 150 and y >= 66 and y <= 120 then
                index = 0
            elseif y >= 21 and y < 183 then
                local row = (y - 21) // 55
                if x >= 4 and x <= 82 then index = 1 + row
                elseif x >= 174 and x <= 252 then index = 4 + row end
            end
            menu_selection(screen, index, "_BrotherMenu", "setSelectedIndex")
        end, function(retval) return retval end)

        -- cSubMyPage.CURSOR_ID. The four favorite cards share one selection.
        local function my_page_target(x, y)
            if x >= 16 and x <= 72 and y >= 24 and y <= 90 then return 0 end
            if x >= 76 and x <= 242 and y >= 32 and y <= 52 then return 1 end
            if x >= 15 and x <= 110 and y >= 104 and y <= 169 then return 2 end
            if x >= 134 and x <= 216 and y >= 111 and y <= 133 then return 3 end
            if y >= 147 and y <= 169 then
                if x >= 120 and x <= 170 then return 4 end
                if x >= 177 and x <= 227 then return 5 end
            end
        end

        install_hook("app.rr2.cSubMyPage", "main", function(args)
            -- The page stays active behind greetings and Secret dialogue.
            if state.in_dialog_wait or state.in_choice_dialog then return end
            local screen = active_screen(args)
            local page = safe_field(screen, "mMember")
            if safe_field(page, "mRno") ~= 0 or safe_field(page, "mRno2") ~= 0 then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if not inside then return end
            local view = safe_field(screen, "_MyPageView")
            local kind = safe_field(page, "mType")
            local player = kind == 0
            if not player and kind ~= 3 then
                exit_button(screen, inside, x, y, 64, 180)
                return
            end
            local page_type = player and "isPlPageChangeType" or "isNpcPageChangeType"
            local profile = safe_call(view, page_type, 1)
            -- Only accept input on a settled page, not during the slide animation.
            if not profile and not safe_call(view, page_type, 0) then return end
            if exit_button(screen, inside, x, y, 64, profile and 170 or 180) then return end
            local show_profile = not profile and x >= 200 and x <= 252 and y >= 170 and y <= 187
            if not player then
                -- Story partners have a single Secret button and a read-only profile.
                if profile or button(screen, show_profile, KEY_DOWN) then return end
                button(screen, x >= 148 and x <= 202 and y >= 146 and y <= 170, KEY_A)
                return
            end
            if show_profile or (profile and x >= 236 and x <= 252 and y >= 6 and y <= 23) then
                track_pointer(true)
                if not state.pending_lclick then return end
                state.pending_lclick = false
                -- The slide changes the view only. Keep keyboard selection in sync.
                local history = safe_field(page, "mHistry")
                if profile then
                    local previous = safe_call(safe_field(view, "_PlMypageList"), "get_SelectedIndex")
                        or safe_field(page, "mSelNoKeep") or 0
                    safe_call(screen, "changeMainScrn")
                    safe_set_field(history, "SelNo", previous)
                    safe_call(view, "setPlSelectedIndex", previous)
                else
                    safe_set_field(page, "mSelNoKeep", safe_field(history, "SelNo"))
                    safe_call(screen, "changeProFileScrn")
                    safe_set_field(history, "SelNo", 6)
                    safe_call(view, "setPlProfileSelectedIndex", 0)
                end
                return
            end
            if profile then
                if x >= 44 and x <= 214 and y >= 38 and y < 156 and (y - 38) % 24 < 22 then
                    -- Profile cursor IDs start at 6, but the GUI expects a zero-based UInt32.
                    local row = math.floor((y - 38) / 24)
                    menu_selection(screen, 6 + row, "_MyPageView", "setPlProfileSelectedIndex", row)
                end
                return
            end
            menu_selection(screen, my_page_target(x, y), "_MyPageView", "setPlSelectedIndex")
        end, function(retval) return retval end)

        install_hook("app.rr2.cSubWarrock", "moveMenuSel", function(args)
            local screen = active_screen(args)
            if not screen then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if not inside or exit_button(screen, inside, x, y, 99, 176) then return end
            if button(screen, x >= 236 and y <= 17, KEY_RIGHT)
                or button(screen, math.abs(x - 46) <= 42 and math.abs(y - 160) <= 7, KEY_Y)
                or button(screen, math.abs(x - 37) <= 34 and math.abs(y - 176) <= 7, KEY_X) then return end
            if x >= 130 and x < 244 and y >= 118 and y < 183 then
                menu_selection(screen, (y - 118) // 22, "mWarrockWindow", "setButtonCursol")
            end
        end, function(retval) return retval end)

        install_hook("app.rr2.cSubWarrock", "moveStrength", function(args)
            local screen = active_screen(args)
            if not screen then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if not inside or exit_button(screen, inside, x, y, 223, 20) then return end
            button(screen, x <= 20 and y <= 17, KEY_LEFT)
        end, function(retval) return retval end)

        install_hook("app.rr2.cSubWarrock", "moveWeaponSel", function(args)
            local screen = active_screen(args)
            if not screen then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if not inside or cancel_screen(screen, inside) or math.abs(y - 40) > 10 then return end
            if button(screen, math.abs(x - 132) <= 8, KEY_LEFT)
                or button(screen, math.abs(x - 241) <= 8, KEY_RIGHT) then return end
            button(screen, math.abs(x - 187) <= 43, KEY_A)
        end, function(retval) return retval end)

        -- Each tab has its own scroll offset and layout, in 256 x 192 screen space.
        local item_tabs = {
            [0] = {name = "Material", left = 132, top = 41, cols = 1, rows = 4, arrow = 238, up = 51, down = 111},
            [1] = {name = "SubCard", left = 5, top = 46, cols = 2, rows = 3, arrow = 243, up = 52, down = 107},
            [2] = {name = "KeyItem", left = 5, top = 34, cols = 2, rows = 4, arrow = 243, up = 41, down = 106},
        }

        local function item_target(x, y, tab, layout, first, count)
            if tab ~= 0 and x >= 9 and x <= 53 and math.abs(y - 25) <= 8 then return KEY_LEFT end
            if tab ~= 2 and x >= 199 and x <= 247 and math.abs(y - (tab == 0 and 20 or 25)) <= 8 then
                return KEY_RIGHT
            end
            if math.abs(x - layout.arrow) <= 8 then
                if math.abs(y - layout.up) <= 9 then return KEY_L end
                if math.abs(y - layout.down) <= 9 then return KEY_R end
            end
            if math.abs(x - 95) <= 24 and math.abs(y - 123) <= 7 then return KEY_B end
            local row = math.floor((y - layout.top) / 20)
            if row < 0 or row >= layout.rows or x < layout.left or x >= layout.arrow - 12 then return end
            local col = (layout.cols == 2 and x >= 118) and 1 or 0
            local index = first + row * layout.cols + col
            if index < count then return KEY_A, index end
        end

        local function select_item(page, tab, history, field, index)
            if safe_field(history, field) == index then return true end
            if not safe_set_field(history, field, index) then return false end
            -- Direct selection bypasses the native cursor's description refresh.
            local refresh = safe_field(page, "mRefleshMess")
            if refresh then pcall(function() refresh[tab] = true end) end
            return true
        end

        local icon_grid = {left = 33, top = 39, bottom = 160, cols = 5, rows = 3, arrow = 217.5, up = 58, down = 141}

        install_hook("app.rr2.cSubMyIconSelect", "moveSelect", function(args)
            local screen = active_screen(args)
            if not screen then drag = nil; return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if exit_button(screen, inside, x, y, 128, 183, "clickExitBtn") then return end
            -- mSelNo holds the equipped portrait. Only move the browsing cursor.
            local history = safe_field(safe_field(screen, "mMember"), "mHistry")
            local col, row = safe_field(history, "SelNo_X"), safe_field(history, "SelNo_Y")
            local cx, cy, offset, hit = face_target(screen, icon_grid, x, y, inside, function(up)
                button(screen, true, up and "clickToLBtn" or "clickToRBtn")
            end, col, row)
            if not cx then return end
            if cx ~= col or cy ~= row then
                if not safe_set_field(history, "SelNo_X", cx) or not safe_set_field(history, "SelNo_Y", cy) then return end
            end
            if offset then safe_call(safe_field(screen, "_FaceSelectMenu"), "updateGridOffset", offset) end
            if cx ~= col or cy ~= row or offset then safe_call(screen, "viewCursor") end
            if hit then button(screen, true, "clickMyIconBtn") end
        end, function(retval) return retval end)

        -- Only the idle item handlers accept these keys. Dialogs keep their own input.
        local function item_controls(args, tab)
            local screen = active_screen(args)
            if not screen then drag = nil; return end
            local page = safe_field(screen, "mMember")
            local layout = item_tabs[tab]
            if not layout then return end
            local history = safe_field(page, "mHistry")
            local first = safe_field(history, layout.name .. "TopNo")
            local count = safe_field(page, "m" .. layout.name .. "Num")
            if not first or not count then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            local key, index
            if inside then key, index = item_target(x, y, tab, layout, first, count) end
            track_pointer(key)
            if cancel_screen(screen, inside) then drag = nil; return end
            local selection = layout.name .. "SelNo"
            local target, wheel = scroll_target(layout, first, count, x, y, inside)
            if target then
                -- Keep the same visible slot, including on a partial last row.
                local current = (wheel and cfg.hover_moves_cursor and index) or safe_field(history, selection) or first
                local selected = math.min(count - 1, target + math.max(0, current - first))
                if target == first or safe_set_field(history, layout.name .. "TopNo", target) then
                    select_item(page, tab, history, selection, selected)
                end
                return
            end
            if not key then return end
            -- A horizontal key switches tabs only from the outer column.
            if state.pending_lclick and layout.cols == 2 and (key == KEY_LEFT or key == KEY_RIGHT) and count > 0 then
                local current = safe_field(history, selection) or first
                index = current - current % 2 + (key == KEY_RIGHT and 1 or 0)
                if index >= count then index = current end
            end
            if index and (state.pending_lclick or should_hover_move_cursor()) then
                if not select_item(page, tab, history, selection, index) then return end
            end
            if state.pending_lclick then
                state.pending_lclick = false
                press_key(screen, key)
            end
        end
        -- mScreenNo can stay on Sub Cards after a tab change. The running
        -- handler identifies the visible tab even before history is saved.
        for method, tab in pairs({moveMaterial = 0, moveSubCard = 1, moveKeyItem = 2}) do
            install_hook("app.rr2.cSubItem", method, function(args) item_controls(args, tab) end, function(retval) return retval end)
        end

        -- One-column lists keep their selection on the same visible row.
        local function list_position(layout, first, current, count, x, y, inside)
            if not first or not current or not count then return end
            local target, wheel = scroll_target(layout, first, count, x, y, inside)
            if inside and math.abs(x - layout.arrow) <= 8 and count > layout.rows then
                local up = math.abs(y - layout.up) <= 9
                if up or math.abs(y - layout.down) <= 9 then
                    track_pointer(true)
                    if state.pending_lclick then
                        state.pending_lclick = false
                        target = math.max(0, math.min(count - layout.rows, first + (up and -layout.rows or layout.rows)))
                    end
                end
            end
            if (not target or wheel) and layout.pitch and inside and x >= layout.left and x < layout.arrow - 10 then
                local row = math.floor((y - (layout.row_top or layout.top)) / layout.pitch)
                local index = (target or first) + row
                if row >= 0 and row < layout.rows and index < count then
                    track_pointer(true)
                    if state.pending_lclick or should_hover_move_cursor() or (wheel and cfg.hover_moves_cursor) then
                        -- A nil top skips the redraw (which restarts card art loading).
                        -- Keep the hit for clicks and ability column changes.
                        if (target or first) == first and index == current then return nil, index, true end
                        return target or first, index, true
                    end
                end
            end
            if not target or target == first then return end
            local offset = math.max(0, math.min(layout.rows - 1, current - first))
            return target, target + offset
        end

        local function scroll_fields(layout, data, top, sel, count, x, y, inside)
            local first, current = safe_field(data, top), safe_field(data, sel)
            local target, selected, pointed = list_position(layout, first, current, count, x, y, inside)
            if not target then return nil, selected, pointed end
            if safe_set_field(data, top, target) then
                if safe_set_field(data, sel, selected) then return target, selected, pointed end
                safe_set_field(data, top, first)
            end
        end

        local library = {left = 124, top = 20, pitch = 31, bottom = 175, rows = 5, arrow = 243, up = 39, down = 156}
        local function library_controls(args, suffix)
            local screen = active_screen(args)
            if not screen then return end
            local lists = safe_field(safe_field(screen, "mMember"), "mLists")
            local index = safe_call(screen, "getActiveList")
            if not lists or not index then return end
            local list = lists[index]
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if exit_button(screen, inside, x, y, 128, 184, "clickExit" .. suffix) then return end
            if inside and y <= 17 and (button(screen, x <= 20, "clickLeft" .. suffix)
                or button(screen, x >= 236, "clickRight" .. suffix)) then return end
            local top, sel, pointed = scroll_fields(library, list, "Top", "Sel", safe_field(list, "TotalNum"), x, y, inside)
            if top then
                local gui = safe_field(screen, "library")
                safe_call(gui, "updateCardList", index, top)
                safe_call(gui, "viewCardList", index, list)
                safe_call(gui, "setSelectedIndex", index, sel)
                safe_call(screen, "setCardInfo", index, false)
            end
            if pointed then state.pending_lclick = false end
        end
        for _, suffix in ipairs({"", "_Net"}) do
            install_hook("app.rr2.cSubLibrary", "moveList" .. suffix, function(args)
                library_controls(args, suffix)
            end, function(retval) return retval end)
        end

        local mail = {left = 8, top = 25, row_top = 28, pitch = 20.5, bottom = 110, rows = 4, arrow = 243, up = 31, down = 109}
        install_hook("app.rr2.cSubMail", "moveSelect", function(args)
            local screen = active_screen(args)
            if not screen then return end
            local page = safe_field(screen, "mMember")
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if exit_button(screen, inside, x, y, 208, 120, "clickExit") then return end
            if inside and math.abs(y - 120) <= 7 and (button(screen, math.abs(x - 72) <= 34, "clickGetList")
                or button(screen, math.abs(x - 145) <= 34, "clickSetBody")) then return end
            local top, sel, pointed = scroll_fields(mail, page, "mMailBoxTop", "mMailBoxCur", safe_field(page, "mMailBoxMax"), x, y, inside)
            if top then
                local gui = safe_field(screen, "_MailGUI")
                safe_call(gui, "updateCardListOffset", top)
                safe_call(gui, "setSelectedIndex", sel)
            end
            button(screen, pointed, "clickMailBoxList", sel)
        end, function(retval) return retval end)

        local abilities = {left = 1, top = 32, pitch = 21.2, bottom = 138, rows = 5, arrow = 137, up = 42, down = 125}
        local equipped = {left = 160, top = 32, pitch = 16, bottom = 115, rows = 5, arrow = 244, up = 37, down = 103}
        local function ability_column(x) return x >= equipped.left and equipped or abilities end
        abilities.group, equipped.group = ability_column, ability_column
        install_hook("app.rr2.cSubAbility", "moveSelect", function(args)
            local screen = active_screen(args)
            if not screen then return end
            local page = safe_field(screen, "mMember")
            local history = safe_field(page, "mHistry")
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if exit_button(screen, inside, x, y, 30, 178, "clickExitBtn") then return end
            if inside and math.abs(y - 178) <= 7 and (button(screen, math.abs(x - 83) <= 24, "clickInfoBtn")
                or button(screen, math.abs(x - 135) <= 24, "clickAllClear")) then return end
            local layout = ability_column(x)
            if drag and (drag.layout == abilities or drag.layout == equipped) then layout = drag.layout end
            local equip = layout == equipped
            local prefix = equip and "Equip" or "Get"
            local count = safe_field(page, equip and "mEquipIdListViewNum" or "mGetListViewNum")
            local top, sel, pointed = scroll_fields(layout, history, prefix .. "TopNo", prefix .. "SelNo", count, x, y, inside)
            local column = equip and 1 or 0
            local switch = pointed and safe_field(history, "SelListId") ~= column
            if top or switch then
                safe_set_field(page, equip and "mRefreshEquipList" or "mRefreshItemList", 1)
                safe_set_field(page, "mRefreshInfo", 1)
                local gui = safe_field(screen, "ability")
                if top then safe_call(gui, equip and "updateEquipList" or "updateAbilityList", top) end
                if switch then
                    safe_call(screen, "setSelectListId", column)
                    safe_call(screen, "setCursorSeqActive")
                end
                if safe_field(history, "SelListId") == column then
                    safe_call(gui, equip and "setEquipSelectedIndex" or "setAbilitySelectedIndex", sel)
                else
                    -- Redrawing an inactive column can reveal a second cursor.
                    safe_call(screen, "setCursorSeqActive")
                end
            end
            if pointed and safe_field(history, "SelListId") == column then button(screen, true, KEY_A) end
        end, function(retval) return retval end)

        local records = {left = 10, top = 19, row_top = 22, pitch = 37, bottom = 173, rows = 4, arrow = 244, up = 42, down = 151}
        install_hook("app.rr2.cSubRecord2", "moveSelect", function(args)
            local screen = active_screen(args)
            if not screen then return end
            local page = safe_field(screen, "mMember")
            if safe_field(page, "mRankFlag") then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if exit_button(screen, inside, x, y, 128, 184) then return end
            local count = safe_field(page, "mRecordNum")
            local top, sel, pointed = scroll_fields(records, page, "mSelNoTop", "mSelNo", count, x, y, inside)
            if top then
                safe_set_field(page, "mRefleshFlag", true)
                local gui = safe_field(screen, "_Record")
                safe_call(gui, "updateOffset", count, top)
                safe_call(gui, "updateRecord", page)
                safe_call(gui, "setSelectedIndex", sel)
            end
            button(screen, pointed, KEY_A)
        end, function(retval) return retval end)

        install_hook("app.rr2.cSubdeck", "moveSelSubMenu", function(args)
            local screen = active_screen(args)
            if not screen then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if not inside or exit_button(screen, inside, x, y, 128, 184, "clickSelMenuCancelProc") then return end
            local page = safe_field(screen, "mMember")
            local row = math.floor((y - 105) / 20.5)
            if x < 17 or x > 88 or row < 0 or row >= (safe_field(page, "mMenuCnt") or 0) then return end
            if (state.pending_lclick or should_hover_move_cursor()) and row ~= safe_field(page, "mSelMenuNo") then
                if not safe_set_field(page, "mSelMenuNo", row) then return end
                safe_call(safe_field(screen, "_BattleCardDeckMenu"), "setFolderMenuSelectedIndex", row)
            end
            button(screen, true, "clickSelMenuProc")
        end, function(retval) return retval end)

        install_hook("app.rr2.cSubdeck", "moveEditSort", function(args)
            local screen = active_screen(args)
            if not screen then return end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            if not inside or cancel_screen(screen, inside, "clickEditCloseSort") then return end
            local page = safe_field(screen, "mMember")
            -- mSelList stays at zero on both pages. The Card Box scrolls
            -- the editor left and omits the Favorites sort option.
            local in_box = (safe_field(page, "mScrOfsXNext") or 0) < 0
            local cx, cancel = in_box and 180 or 68, in_box and 6 or 7
            local row = (y - 33) // 16
            if math.abs(x - cx) > 40 or row < 0 or row > cancel then return end
            if (state.pending_lclick or should_hover_move_cursor()) and row ~= safe_field(page, "mSortCurIdx") then
                if not safe_set_field(page, "mSortCurIdx", row) then return end
                safe_call(safe_field(screen, "_BattleCardDeckEdit"), "setSortMenuSelectedIndex", row)
            end
            button(screen, true, row == cancel and "clickEditCloseSort" or "clickEditSortMenuProc")
        end, function(retval) return retval end)

        local preview = {left = 116, top = 20, bottom = 175, rows = 5, arrow = 246, up = 42, down = 154}
        local folder = {left = 116, top = 20, pitch = 31, bottom = 175, rows = 5, arrow = 246, up = 41, down = 153}
        local bag = {left = 10, top = 20, pitch = 31, bottom = 175, rows = 5, arrow = 126, up = 40, down = 152}
        local function deck_controls(args, layout)
            local screen = active_screen(args)
            if not screen or safe_field(screen, "_IsOpenSortMenu") then return end
            local page = safe_field(screen, "mMember")
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            local index = layout == bag and 1 or 0
            if layout ~= preview then
                if safe_field(page, "mCardDragFlg") ~= 0 then
                    exit_button(screen, inside, x, y, 190, 184, "clickEditSelectCanselProc")
                    return
                end
                if exit_button(screen, inside, x, y, 190, 184, "clickEditExitProc") then return end
                if inside then
                    if layout == folder and button(screen, y <= 17 and x >= 236, "clickEditToBagProc") then return end
                    if layout == bag and button(screen, y <= 17 and x <= 20, "clickEditToFolderProc") then return end
                    if math.abs(y - 184) <= 7 then
                        if layout == folder then
                            if button(screen, math.abs(x - 66) <= 24, "clickEditOpenSortProc")
                                or button(screen, math.abs(x - 128) <= 33, KEY_Y) then return end
                        elseif button(screen, math.abs(x - 140) <= 24, "clickEditOpenSortProc")
                            or button(screen, math.abs(x - 76) <= 36, "clickTakaraCradWrite") then return end
                    end
                end
            end
            local tops, cursors, counts = safe_field(page, "mCardTopIdx"), safe_field(page, "mCardCurIdx"), safe_field(page, "mCardMaxNum")
            if not tops or not cursors or not counts then return end
            local first, current, count = safe_field(tops[index], "m_value"), safe_field(cursors[index], "m_value"), safe_field(counts[index], "m_value")
            if layout == preview then
                if exit_button(screen, inside, x, y, 128, 184, "clickSelExitProc") then return end
                if not drag and inside and x >= 5 and x <= 102 and y >= 30 then
                    local row = (y - 30) // 24
                    if row < (safe_field(page, "mDeckNum") or 0) then
                        if (state.pending_lclick or should_hover_move_cursor()) and row ~= safe_field(page, "mSelFolderNo") then
                            safe_set_field(page, "mSelFolderNo", row)
                            safe_call(safe_field(screen, "_BattleCardDeckMenu"), "setFolderSelectedIndex", row)
                        end
                        button(screen, true, "clickSelFolderProc")
                        return
                    end
                end
            end
            local top, sel, pointed = list_position(layout, first, current, count, x, y, inside)
            if top then
                tops[index], cursors[index] = top, sel
                if layout ~= preview then
                    local gui = safe_field(screen, "_BattleCardDeckEdit")
                    safe_call(gui, "updateCardListOffset", index, top)
                    safe_call(gui, "setCardListSelectedIndex", index, sel)
                    safe_call(screen, "setCardInfo", index)
                end
            end
            button(screen, pointed, "clickEditCardProc")
        end
        for method, layout in pairs({moveSelSubFolder = preview, moveEditBag = bag, moveEditFolder = folder}) do
            install_hook("app.rr2.cSubdeck", method, function(args) deck_controls(args, layout) end, function(retval) return retval end)
        end

        -- SF2 stone monuments. DENPA has four small character grids, ERAND has
        -- one larger timed grid. Coordinates are in the main screen's DS space.
        local function stone_target(x, y, denpa, selecting, current)
            local slot, dx, dy, spacing
            if denpa then
                if math.abs(y - 101) <= 10 then
                    if math.abs(x - 47) <= 37 then return KEY_START end
                    if math.abs(x - 128) <= 37 then return KEY_SELECT end
                    if math.abs(x - 208) <= 37 then return KEY_B end
                end
                slot = math.floor((x - 35) / 61.2 + 0.5)
                if slot < 0 or slot > 3 or (not selecting and slot ~= current) then return end
                dx, dy, spacing = x - 35 - 61.2 * slot, y - 44, 21.5
            else
                if math.abs(x - 210) <= 37 then
                    if math.abs(y - 21) <= 10 then return KEY_SELECT end
                    if math.abs(y - 47) <= 10 then return KEY_START end
                end
                slot, dx, dy, spacing = 0, x - 127, y - 123, 27
            end
            if math.abs(dx) > spacing + 7 or math.abs(dy) > spacing + 7 then return end
            local col = math.floor(dx / spacing + 1.5)
            local row = math.floor(dy / spacing + 1.5)
            return KEY_A, slot, row * 3 + col
        end

        local function stone_cursor(screen, gui, kind, slot, index)
            local col, row = index % 3, index // 3
            if not safe_set_field(screen, "cursorLR", col)
                or not safe_set_field(screen, "cursorUD", row) then return false end
            -- The GUI takes the row first. Preview the same segment as D-pad movement.
            safe_call(gui, "setSelectedIndex", row, col, kind, slot)
            if safe_field(screen, "isStart") == false then
                safe_call(gui, "setEndPoint", safe_field(screen, "startPoint"), index, kind, slot)
            end
            return true
        end

        local function stone_controls(args)
            if not cfg.enabled or state.clicks_blocked_by_ui or rebind.active then
                stroke = nil
                return
            end
            local screen = sdk.to_managed_object(args[2])
            local params = safe_field(screen, "mMember")
            local gui = safe_field(screen, "monument")
            local mode = safe_field(params, "mRno0")
            local kind = safe_field(screen, "gameType")
            local denpa = kind == 1
            local selecting = denpa and mode == 1
            local waiting = mode == (denpa and 3 or 4)
            if not gui or (not waiting and not selecting and mode ~= (denpa and 2 or 3)) then
                stroke = nil
                return
            end
            local _, inside, _, _, x, y = get_screen_mouse_coords(0)
            local key, slot, index
            local current = safe_field(params, "mCurNo")
            if inside then key, slot, index = stone_target(x, y, denpa, selecting, current) end
            track_pointer(key)

            -- Keep the release point even if the game is still pausing after
            -- the first tap. Moving the pointer afterwards must not change it.
            if stroke and (selecting or stroke.kind ~= kind or (denpa and current ~= stroke.slot)) then
                stroke = nil
            end
            if stroke and not pointer.down and not stroke.finish then
                if slot == stroke.slot and index ~= stroke.index then
                    stroke.finish = index
                else
                    stroke = nil
                end
            end
            if waiting then return end
            if denpa and cancel_screen(screen, inside) then
                stroke = nil
                return
            end
            local click = state.pending_lclick
            if click then stroke = nil end
            if stroke and stroke.finish then
                local line = stroke
                stroke = nil
                if safe_field(screen, "isStart") == false and safe_field(screen, "startPoint") == line.index
                    and stone_cursor(screen, gui, kind, line.slot, line.finish) then
                    press_key(screen, KEY_A)
                end
                return
            end
            if not key then return end
            if slot and (click or (stroke and pointer.moved) or should_hover_move_cursor()) then
                if selecting then
                    if not safe_set_field(params, "mCurNo", slot) then return end
                    safe_call(gui, "setKeywordSelected", slot)
                elseif not stone_cursor(screen, gui, kind, slot, index) then
                    return
                end
            end
            if click then
                if not selecting and slot and pointer.down and safe_field(screen, "isStart") then
                    stroke = {kind = kind, slot = slot, index = index}
                end
                state.pending_lclick = false
                press_key(screen, key)
            end
        end
        for _, method in ipairs({"moveDenpa", "moveErand"}) do
            install_hook("app.rr2.cErandGameScrn", method, stone_controls, function(retval) return retval end)
        end
    end)()
end

-- Hardware-level DS pad injection: makePad(UInt16) is called by BOTH cPad.read() and cPad.read(UInt16)!
install_hook("app.cPad", "makePad",
    function(args)
        if ds_pulse.mask ~= 0 then
            if ds_pulse.fired_frame < 0 then
                ds_pulse.fired_frame = state.frame_count
            end
            state.makepad_hits = state.makepad_hits + 1
            local orig = sdk.to_int64(args[3]) & 0xFFFF
            args[3] = sdk.to_ptr(orig | ds_pulse.mask)
        end
    end,
    function(retval) return retval end
)

install_hook("app.cPad", "PadReadDS",
    function(args) end,
    function(retval)
        local orig = sdk.to_int64(retval) & 0xFFFF
        ctx.last_pad_orig = orig
        local extra = 0
        if cfg.enabled and cfg.enable_custom_keybinds then
            extra = extra | compute_custom_pad_mask()
        end
        if ds_pulse.mask ~= 0 then
            if ds_pulse.fired_frame < 0 then
                ds_pulse.fired_frame = state.frame_count
            end
            extra = extra | ds_pulse.mask
        end
        if extra ~= 0 then
            return sdk.to_ptr(orig | extra)
        end
        return retval
    end
)

install_hook("app.RRTextManager", "setKeyData",
    function(args) end,
    function(retval)
        if ds_pulse.mask ~= 0 and fn_get_rr_text then
            local ok_t, tmgr = pcall(function() return fn_get_rr_text:call(nil) end)
            if ok_t and tmgr then
                local mp = safe_field(tmgr, "mMojiCommonParam")
                if mp then
                    local kt = safe_field(mp, "mKeyTrg") or 0
                    local ko = safe_field(mp, "mKeyOn") or 0
                    safe_set_field(mp, "mKeyTrg", kt | ds_pulse.mask)
                    safe_set_field(mp, "mKeyOn", ko | ds_pulse.mask)
                end
            end
        end
        return retval
    end
)

install_hook("app.cPad", "readTrg",
    function(args) end,
    function(retval)
        local mask = get_active_pad_mask()
        if mask ~= 0 then
            if ds_pulse.mask ~= 0 and ds_pulse.fired_frame < 0 then
                ds_pulse.fired_frame = state.frame_count
            end
            state.pad_read_trg_hits = state.pad_read_trg_hits + 1
            local orig = sdk.to_int64(retval) & 0xFFFF
            return sdk.to_ptr(orig | mask)
        end
        return retval
    end
)

install_hook("app.cPad", "readOn",
    function(args) end,
    function(retval)
        local mask = get_active_pad_mask()
        if mask ~= 0 then
            state.pad_read_on_hits = state.pad_read_on_hits + 1
            local orig = sdk.to_int64(retval) & 0xFFFF
            return sdk.to_ptr(orig | mask)
        end
        return retval
    end
)

-- ============================================================================
-- Context-Tracking Hooks (Battle / Pause / Custom / Result / Field / SubMenu)
-- ============================================================================
-- Active Battle Hooks (SF1 / SF2 / SF3)
install_hook("app.rr1.cBattle", "battleMoveBattling",
    function(args)
        ctx.last_battle_frame = state.frame_count
        ctx.battle_game = "RR1"
    end,
    function(retval) return retval end
)

install_hook("app.rr2.cBattle", "battleMoveBattling",
    function(args)
        ctx.last_battle_frame = state.frame_count
        ctx.battle_game = "RR2"
    end,
    function(retval) return retval end
)

install_hook("app.rr3.cBattle", "btlMain",
    function(args)
        ctx.last_battle_frame = state.frame_count
        ctx.battle_game = "RR3"
    end,
    function(retval) return retval end
)

-- Battle Pause Hooks (SF1 / SF2 / SF3) -> route to MENU context
install_hook("app.rr1.cBattle", "battlePauseProc",
    function(args) ctx.last_battle_pause_frame = state.frame_count end,
    function(retval) return retval end
)

install_hook("app.rr2.cBattle", "battlePauseProc",
    function(args) ctx.last_battle_pause_frame = state.frame_count end,
    function(retval) return retval end
)

install_hook("app.rr3.cPhaseBattle", "movePause",
    function(args) ctx.last_battle_pause_frame = state.frame_count end,
    function(retval) return retval end
)

-- Custom Screen Any-State Hooks (covers Card Info, Escape, Roulette, Best Combo, etc.)
install_hook("app.rr1.cCustom", "moveCustom",
    function(args) ctx.last_custom_any_frame = state.frame_count end,
    function(retval) return retval end
)

install_hook("app.rr2.cCustom", "moveCustom",
    function(args) ctx.last_custom_any_frame = state.frame_count end,
    function(retval) return retval end
)

-- Battle Result Hooks (SF1 / SF2 / SF3) -> route to MENU context
install_hook("app.rr1.cBattle", "battleMoveResult",
    function(args) ctx.last_result_frame = state.frame_count end,
    function(retval) return retval end
)

install_hook("app.rr2.cBattle", "battleMoveResult",
    function(args) ctx.last_result_frame = state.frame_count end,
    function(retval) return retval end
)

install_hook("app.rr3.cPhaseBattle", "moveResult",
    function(args) ctx.last_result_frame = state.frame_count end,
    function(retval) return retval end
)

-- Field Exploration Hooks (SF3 only; SF1/SF2 Field is detected passively via S_cGame.mRno0 to avoid hooking cPlayer)
install_hook("app.rr3.cPhaseField", "mainField",
    function(args) ctx.last_field_frame = state.frame_count end,
    function(retval) return retval end
)

install_hook("app.rr3.cPhaseField", "mainFieldOnly",
    function(args) ctx.last_field_frame = state.frame_count end,
    function(retval) return retval end
)

install_hook("app.rr3.cFieldPlayer", "main",
    function(args) ctx.last_field_frame = state.frame_count end,
    function(retval) return retval end
)

-- RR3 Field Sub-Menus & Pause Hooks -> route to MENU context
for _, mname in ipairs({ "mainSubMenu", "mainSubFolder", "mainSubInput", "mainPause_00", "mainPause_01", "mainSubscrnTutoWait" }) do
    install_hook("app.rr3.cPhaseField", mname,
        function(args) ctx.last_submenu_frame = state.frame_count end,
        function(retval) return retval end
    )
end

-- Battle Custom Screen Hooks
local rr12_move_inj_stack = {}
local rr12_sel_inj_stack = {}

install_hook("app.rr1.cCustom", "moveCustomMove",
    function(args)
        local obj = sdk.to_managed_object(args[2])
        local armed = obj and handle_rr12_custom_move_pre(obj, false) or false
        table.insert(rr12_move_inj_stack, armed)
    end,
    function(retval)
        handle_rr12_custom_move_post(table.remove(rr12_move_inj_stack))
        return retval
    end
)

install_hook("app.rr2.cCustom", "moveCustomMove",
    function(args)
        local obj = sdk.to_managed_object(args[2])
        local armed = obj and handle_rr12_custom_move_pre(obj, true) or false
        table.insert(rr12_move_inj_stack, armed)
    end,
    function(retval)
        handle_rr12_custom_move_post(table.remove(rr12_move_inj_stack))
        return retval
    end
)

install_hook("app.rr1.cCustom", "moveCustomMoveSelect",
    function(args)
        local obj = sdk.to_managed_object(args[2])
        local armed = obj and handle_rr12_custom_select_pre(obj, false) or false
        table.insert(rr12_sel_inj_stack, armed)
    end,
    function(retval)
        handle_rr12_custom_select_post(table.remove(rr12_sel_inj_stack))
        return retval
    end
)

install_hook("app.rr2.cCustom", "moveCustomMoveSelect",
    function(args)
        local obj = sdk.to_managed_object(args[2])
        local armed = obj and handle_rr12_custom_select_pre(obj, true) or false
        table.insert(rr12_sel_inj_stack, armed)
    end,
    function(retval)
        handle_rr12_custom_select_post(table.remove(rr12_sel_inj_stack))
        return retval
    end
)

install_hook("app.rr3.cBattleCustom", "moveCardSelect01",
    function(args)
        local obj = sdk.to_managed_object(args[2])
        if obj then handle_rr3_custom_pre(obj) end
    end,
    function(retval)
        handle_rr3_custom_post()
        return retval
    end
)

-- Master Choice & Message Hooks
install_hook("app.MessageDataPlayer", "playMessage",
    function(args)
        local player = sdk.to_managed_object(args[2])
        local moji_param = sdk.to_managed_object(args[3])
        if player then handle_play_message(player, moji_param) end
    end,
    function(retval) return retval end
)

-- Main-screen inline prompts (e.g. choosing a shopping service) have
-- already cleared _CurrentTextCommand by the time the cursor is active.
install_hook("app.MessageDataPlayer", "procSelectCtrl_01",
    function(args)
        local player = sdk.to_managed_object(args[2])
        local talk = safe_field(player, "_MsgTalk")
        if talk and safe_field(player, "_EngineType") == 0 then
            handle_rr3_choice_unified(player, talk, nil, nil, true)
        end
    end,
    function(retval) return retval end
)

install_hook("app.MessageDataPlayer", "procSelect2",
    function(args)
        local player = sdk.to_managed_object(args[2])
        if player then
            local msg_talk = safe_field(player, "_MsgTalk")
            local msg_sel = msg_talk and safe_field(msg_talk, "mMsgSel") or nil
            handle_rr3_choice_unified(player, msg_talk, msg_sel, nil)
        end
    end,
    function(retval) return retval end
)

install_hook("app.rr3.cMsgSelect", "main",
    function(args)
        local msg_sel = sdk.to_managed_object(args[2])
        if msg_sel then
            local key_en = safe_field(msg_sel, "mKeyCtrlEnable") or 0
            local sel_win = safe_field(msg_sel, "_SelectionWindow")
            if key_en ~= 0 or (sel_win and is_gui_visible(sel_win)) then
                handle_rr3_choice_unified(nil, nil, msg_sel, nil)
            end
        end
    end,
    function(retval) return retval end
)

install_hook("app.MessageDataPlayer", "waitKeyFunc_key",
    function(args)
        local player = sdk.to_managed_object(args[2])
        local moji_param = sdk.to_managed_object(args[3])
        if player then handle_dialog_wait_key(player, moji_param) end
    end,
    function(retval) return retval end
)

install_hook("app.MessageDataPlayer", "waitKeyFunc_key_nc",
    function(args)
        local player = sdk.to_managed_object(args[2])
        local moji_param = sdk.to_managed_object(args[3])
        if player then handle_dialog_wait_key(player, moji_param) end
    end,
    function(retval) return retval end
)

-- ============================================================================
-- Native Touch Event Hook (ace.cTouchInputInfo.onTouchEvent)
-- ============================================================================
install_hook("ace.cTouchInputInfo", "onTouchEvent",
    function(args)
        if not state.focused or not cfg.enabled or cfg.input_modality_mode == 3 then return end
        local ok, ginfo = pcall(function()
            return sdk.to_valuetype(args[3], "via.hid.TouchGestureInfo")
        end)
        if not ok or not ginfo then return end
        local gstate = safe_field(ginfo, "state")
        local gpos = safe_field(ginfo, "position")
        local px, py = convert_touch_point_to_window(gpos)
        if px and py then
            native_touch.x = px
            native_touch.y = py
            native_touch.has_pos = true
        end
        native_touch.last_event_frame = state.frame_count
        -- via.hid.GestureState: Update=0, Begin=1, End=2, Cancel=3, BeginOneShot=4
        if gstate == 1 or gstate == 4 then
            native_touch.down = true
            native_touch.trig_latch = true
        elseif gstate == 0 then
            native_touch.down = true
        elseif gstate == 2 or gstate == 3 then
            native_touch.down = false
            native_touch.rel_latch = true
        end
    end,
    function(retval) return retval end
)

-- ============================================================================
-- SF1 / SF2 Field Touch Access Hook (app.cTouchAccessManager.IsTouchCheck only;
-- _AccessList is polled passively in re.on_frame to avoid hooking Update)
-- ============================================================================
local field_access_check_stack = {}
install_hook("app.cTouchAccessManager", "IsTouchCheck",
    function(args)
        if cfg.enabled and cfg.enable_field_touch_access then
            local id = sdk.to_int64(args[3]) & 0xFFFF
            local atype = sdk.to_int64(args[4]) & 0xFFFFFFFF
            field_access_trig.calls = field_access_trig.calls + 1
            field_access_trig.last_call = string.format("id=%d type=%d", id, atype)
            table.insert(field_access_check_stack, { id = id, atype = atype })
        else
            table.insert(field_access_check_stack, false)
        end
    end,
    function(retval)
        local entry = table.remove(field_access_check_stack)
        if entry then
            local orig = sdk.to_int64(retval) & 0xFF
            if field_access_trig.active and (state.frame_count - field_access_trig.armed_frame) <= 4 then
                local id_match = (entry.id == field_access_trig.touch_id) or (entry.id == field_access_trig.id)
                local type_match = (entry.atype == field_access_trig.access_type) or (field_access_trig.access_type == 0)
                local is_target = id_match and type_match and (not field_access_trig.matched_once)
                if is_target then
                    field_access_trig.matched_once = true
                    field_access_trig.matched_frame = state.frame_count
                    field_access_trig.matches = field_access_trig.matches + 1
                    return sdk.to_ptr(1)
                else
                    -- Suppress unrelated _CurrentCursor while routing our explicit click
                    return sdk.to_ptr(0)
                end
            elseif orig ~= 0 then
                field_access_trig.orig_true = field_access_trig.orig_true + 1
                field_access_trig.last_orig_true = string.format("id=%d type=%d @f%d",
                    entry.id, entry.atype, state.frame_count)
            end
        end
        return retval
    end
)

-- ============================================================================
-- SF3 SubScreens, Field Popups, MainMenu, Fingerprint Hold & 10-Key Numkey Hooks
-- ============================================================================
install_hook("app.rr3.cSubPopup", "moveWait",
    function(args)
        local sub_popup = sdk.to_managed_object(args[2])
        if sub_popup then handle_rr3_subpopup_wait(sub_popup) end
    end,
    function(retval) return retval end
)

install_hook("app.rr3.cSubPopup", "moveMenuMain",
    function(args)
        local sub_popup = sdk.to_managed_object(args[2])
        if sub_popup then handle_rr3_subpopup_menu_main(sub_popup) end
    end,
    function(retval) return retval end
)

-- All SF3 list screens share pointer ownership, wheel sampling and thumb dragging.
function rr3_ui.list_boxes()
    local boxes = {}
    local function add(kind, idx, rect, label)
        local x, y, w, h = rr3_ui.fixed_rect(rect)
        if not x then return end
        local b = {kind=kind, idx=idx, x=x, y=y, w=w, h=h, label=label,
            hit=state.in_sub and point_in_rect(pointer.x, pointer.y, x, y, w, h)}
        boxes[#boxes+1] = b
        if b.hit then boxes.hit = b end
    end
    return boxes, add
end

do
    local drag
    function rr3_ui.list_input(boxes, add, layout, dir, limit, top, always_page, visible_rows)
        -- Both screens share the same pad, even when a menu updates behind a prompt.
        if state.in_choice_dialog or state.in_dialog_wait then
            drag, state.scroll_list, kb_state.scroll_steps = nil, nil, 0
            state.rr3_touch_hitboxes, state.rr3_touch_hit = {}, nil
            return
        end
        if layout and (limit > 0 or always_page) then
            add("key", KEY_L, {layout.x,layout.up,88,96}, "PgUp")
            add("key", KEY_R, {layout.x,layout.down,88,96}, "PgDn")
        end
        local first, span, half
        if layout and limit > 0 then
            -- Menu thumbs grow when fewer rows are off screen. Cards use a fixed thumb.
            local y = layout.track_top
            local height = layout.track_bottom-y
            half = visible_rows and math.max(58, height*visible_rows/(visible_rows+limit)/2) or 58
            first, span = y+half, height-2*half
            add("track", 0, {layout.x,y+height/2,88,height}, "Scroll")
        end
        local hit = boxes.hit
        state.rr3_touch_hitboxes, state.rr3_touch_hit = boxes, hit
        state.rr3_subscrn_active, state.active_game = true, "RR3"
        state.last_rr3_sub_frame, state.rr3_cancel_frame = state.frame_count, state.frame_count

        local wheel = layout and (layout.wheel or layout)
        local steps = wheel and state.scroll_list == wheel and kb_state.scroll_steps or 0
        state.scroll_list, state.scroll_frame = wheel, state.frame_count
        kb_state.scroll_steps = 0
        if not state.in_sub or state.clicks_blocked_by_ui or rebind.active then drag = nil return end
        if cfg.right_click_cancel and state.pending_rclick then
            drag = nil
            state.pending_lclick, state.pending_rclick = false, false
            inject_dialog_key(KEY_B, nil)
            return
        end
        local click = state.pending_lclick
        if click then state.pending_lclick = false end
        -- A simultaneous wheel tick must not change the item under a click.
        if click and hit then steps = 0 end
        if drag and (click or layout ~= drag.layout or dir ~= drag.dir or state.frame_count - drag.frame > 1) then drag = nil end
        local focus = hit and (click or should_hover_move_cursor())
        if layout and limit > 0 and (drag or (click and hit and hit.kind == "track")) then
            local y = state.nds_y * BASE_SCREEN_H / NDS_H
            if not drag then
                local offset = y - (first + span*top/limit)
                drag = {layout=layout, dir=dir, offset=math.abs(offset) <= half and offset or 0}
            end
            drag.frame = state.frame_count
            steps = math.floor((y-first-drag.offset)*limit/span+0.5) - top
            if not pointer.down then drag = nil end
            return hit, false, false, steps, true
        end
        return hit, click, focus, steps, false
    end
end

-- Battle Cards, Card Trader and Library share five-row lists with pad navigation.
function rr3_ui.install_card_lists()
    -- Wheel bounds are DS coordinates. The scrollbar and buttons use GUI pixels.
    local preview = {sub=true, left=117, arrow=247, top=20, bottom=175, x=1390, up=225, down=848, track_top=292, track_bottom=784}
    local folder = {sub=true, left=117, arrow=247, top=20, bottom=175, x=1387, up=225, down=862, track_top=292, track_bottom=796}
    local box = {sub=true, left=10, arrow=126, top=20, bottom=175, x=711, up=225, down=862, track_top=292, track_bottom=796}
    local trader = {sub=true, left=10, arrow=120, top=24, bottom=172, x=675, up=254, down=842, track_top=315, track_bottom=782}
    local library = {sub=true, left=126, arrow=243, top=22, bottom=174, x=1368, up=220, down=882, track_top=287, track_bottom=813}

    local function handle(f, mode)
        if not cfg.enabled or not cfg.enable_rr3_subscreen_touch then return end
        local m = safe_field(f, "mMember")
        local editing = mode == "edit" or mode == "sort"
        local browsing = mode == "library"
        local trading = mode == "trader" or mode == "trader_sort"
        local sorting = mode == "sort" or mode == "trader_sort"
        local gui = safe_field(f, (browsing or trading) and "_ScreenGUI" or editing and "subfolder_EditGUI" or "subfolder_SelGUI")
        if not m or not is_gui_visible(gui) then return end
        if editing and safe_call(gui, "IsFinishChangePage") == false then return end

        local dir, list, layout
        if browsing then
            if safe_call(gui, "isFinishPageSwitch") == false then return end
            dir = safe_field(m, "mSelectListIdx")
            local lists = safe_field(m, "mLists")
            if not lists or not dir or dir < 0 or dir >= #lists then return end
            list, layout = lists[dir], library
        else
            dir = safe_field(m, "mActiveCardListDir")
            list = safe_field(m, "mpActiveCardList")
            if mode == "select" then layout = preview end
            if mode == "edit" then layout = dir == 1 and box or folder end
            if mode == "trader" then layout = trader end
        end
        local selection = browsing and "Sel" or "SelectIdx"
        local count = safe_field(list, browsing and "TotalNum" or "IdxNum") or 0
        local top = safe_field(list, "TopIdx") or 0
        local selected = safe_field(list, selection) or 0

        local boxes, add = rr3_ui.list_boxes()
        if browsing then
            if dir > 0 then add("key", KEY_LEFT, {70,51,88,86}, "Previous") end
            if dir < 2 then add("key", KEY_RIGHT, {1375,51,88,86}, "Next") end
            for i=0,math.min(5,count-top)-1 do
                add("card", i, {999,202+172*i,570,166}, "Card "..(top+i+1))
            end
        elseif mode == "select" then
            for i=0,math.min(4, safe_field(m, "mFolderNum") or 0)-1 do
                add("folder", i, {298,230+136*i,530,116}, "Folder "..(i+1))
            end
        elseif mode == "menu" then
            local n = safe_call(safe_field(gui, "folderMenuList"), "get_ItemCount")
                or (safe_field(m, "mSelMenuType") == 1 and 2 or 3)
            for i=0,n-1 do add("action", i, {254,782+108*i,440,96}, "Action "..(i+1)) end
        elseif sorting then
            local n = safe_call(safe_field(gui, "sortMenuScr"), "get_ItemCount") or 7
            local x = (trading or dir == 1) and 1012 or 382
            for i=0,n-1 do add("sort", i, {x,230+90*i,440,74}, "Sort "..(i+1)) end
        elseif trading then
            for i=0,math.min(5,count-top)-1 do
                add("card", i, {330,218+165*i,548,160}, "Card "..(top+i+1))
            end
            -- B removes only the last card. Earlier slots must not undo it.
            local queued = safe_field(m, "mTradeNum") or 0
            if queued > 0 and safe_field(m, "mCardInfoView") == false then
                add("key", KEY_B, {1128,177+83*(queued-1),524,80}, "Undo")
            end
            add("key", KEY_Y, {624,1034,266,76}, "Info")
            add("key", KEY_X, {918,1034,266,76}, "Sort")
        else
            for i=0,math.min(5,count-top)-1 do
                add("card", i, {dir == 1 and 360 or 984,202+172*i,dir == 1 and 570 or 668,166}, "Card "..(top+i+1))
            end
            if dir == 1 then
                add("key", KEY_LEFT, {70,51,88,86}, "Folder")
                for i=0,3 do add("filter", i, {178+90*i,54,84,84}, "Filter "..i) end
                add("key", KEY_Y, {545,54,86,86}, "Next")
                add("key", KEY_START, {426,1034,448,76}, "Download")
                add("key", KEY_X, {810,1034,266,76}, "Sort")
            else
                add("key", KEY_RIGHT, {1375,51,88,86}, "Box")
                add("key", KEY_X, {426,1034,266,76}, "Sort")
                add("key", KEY_Y, {1068,1034,378,76}, "REG")
            end
        end
        if not sorting and not trading then
            add("key", KEY_B, mode == "edit" and dir == 1 and {1103,1034,266,76} or rr3_ui.library_exit, "Exit")
        end
        local limit = math.max(0, count-5)
        -- GIGA still has page buttons even when every card fits on screen.
        local hit, click, focus, steps, dragging = rr3_ui.list_input(boxes, add, layout, dir, limit, top, browsing)
        if not steps then return end
        local old_top, old_selected = top, selected
        if layout and limit > 0 and (steps ~= 0 or dragging) then
            local next_top = math.max(0, math.min(limit, top+steps))
            local row = layout == preview and 0 or math.max(0, math.min(4, selected-top))
            if hit and hit.kind == "card" and cfg.hover_moves_cursor then row = hit.idx end
            top, selected = next_top, next_top + row
        elseif browsing and steps ~= 0 and count > 0 then
            selected = math.max(0, math.min(count-1, selected+steps))
        elseif focus and hit.kind == "card" then
            selected = top + hit.idx
        elseif focus and hit.kind == "folder" then
            if safe_field(m, "mCurCtrlId") ~= 64+hit.idx then
                safe_set_field(m, "mCurCtrlId", 64+hit.idx)
                safe_call(gui, "SetFolderListSelectIdx", hit.idx)
                safe_call(f, "callbackSelFolder", 64+hit.idx)
            end
        elseif focus and hit.kind == "action" then
            safe_set_field(m, "mCurCtrlId", 68+hit.idx)
            safe_call(gui, "SetFolderMenuListSelectIdx", hit.idx)
        elseif focus and hit.kind == "sort" then
            if not safe_set_field(m, "mSortCur", hit.idx) then return end
            safe_call(gui, "SetSortMenuListSelectIdx", hit.idx)
        end
        if layout and list and (top ~= old_top or selected ~= old_selected) then
            if not safe_set_field(list, "TopIdx", top) or not safe_set_field(list, selection, selected) then return end
            if browsing then
                safe_call(gui, "updateCardList", dir, top)
                safe_call(gui, "setSelectedIndex", dir, selected)
            elseif trading then
                safe_call(gui, "SetBattleCardListSelectIdx", dir, selected, top)
            elseif editing then
                safe_call(f, "setSelectedIndex", list, dir)
            else
                safe_call(gui, "SetBattleCardListSelectIdx", top, selected)
            end
        end
        if not click or not hit or hit.kind == "track" then return end
        if browsing and hit.kind == "card" then return end
        if hit.kind == "filter" then
            safe_call(f, "callbackEditMenu", 58+hit.idx, 0)
        else
            inject_dialog_key(hit.kind == "key" and hit.idx or KEY_A, nil)
        end
    end

    for method, mode in pairs({moveSelFolder="select", moveSelMenu="menu", moveEditSelectCard="edit", moveEditSort="sort",
                              moveTraderSelectCard="trader", moveTraderSort="trader_sort"}) do
        install_hook("app.rr3.cSubFolder", method,
            function(args) handle(sdk.to_managed_object(args[2]), mode) end,
            function(retval) return retval end)
    end
    install_hook("app.rr3.cSubLibrary", "moveCardSel",
        function(args) handle(sdk.to_managed_object(args[2]), "library") end,
        function(retval) return retval end)
end
rr3_ui.install_card_lists()

-- These FluentScrollList/Grid controls report content sizes that exclude parts
-- of the button art. Use the visible slots and resolve indices from the live top.
function rr3_ui.install_menu_lists()
    local message = {sub=true, left=5, arrow=243, top=32, bottom=161, x=1369, up=234, down=849, track_top=299, track_bottom=785,
        row={665,246,1208,104}, dy=118, exit={168,1000,270,80}}
    local keyword = {sub=true, left=29, arrow=241, top=28, bottom=165, x=1358, up=202, down=880, track_top=270, track_bottom=810,
        row={661,246,930,104}, dy=118, exit=message.exit}
    local sub = {sub=true, left=11, arrow=230, top=45, bottom=105,
        row={380,311,626,100}, dy=112, exit={191,690,270,80}}
    local key = {sub=true, left=4, arrow=243, top=30, bottom=115, x=1368, up=218, down=601, track_top=287, track_bottom=532,
        row={340,248,627,100}, dy=107, exit=sub.exit}
    local rockman = {sub=true, left=99, arrow=241, top=27, bottom=165, x=1358, up=234, down=849, track_top=300, track_bottom=786,
        row={918,202,660,70}, dy=74, exit={1262,1013,270,80}}
    local record = {sub=true, left=15, arrow=247, top=20, bottom=176, x=1388, up=220, down=839, track_top=283, track_bottom=787,
        row={697,221,1214,211}, dy=220, exit={868,1034,270,76}}
    local shop = {sub=true, left=16, arrow=242, top=15, bottom=103, x=1359, up=128, down=507, track_top=190, track_bottom=456,
        row={675,142,1168,90}, detail_row={389,142,596,90}, dy=96, exit={1168,676,270,76}}

    local function handle(f, mode)
        if not cfg.enabled or not cfg.enable_rr3_subscreen_touch then return end
        local gui, list, top_field, sel_field, count, layout
        local m = safe_field(f, "mMember")
        local boxes, add = rr3_ui.list_boxes()
        local cols, capacity = 1, 6
        local key_items, detail = false, false

        if mode == "message" then
            gui, layout = safe_field(f, "_MessageMenu"), message
            list, top_field, sel_field = safe_field(m, "mHistory"), "mListTop", "mListSel"
            count = safe_field(m, "mListMax")
        elseif mode == "keyword" or mode == "sort" then
            gui, layout = safe_field(f, "_KeywordList"), keyword
            m = safe_field(f, "member_keyword")
            list, top_field, sel_field = m, "mListTop", "mListSel"
            count = safe_field(m, "mListMax")
        elseif mode == "item" then
            gui = safe_field(f, "_ScreenGUI")
            list = safe_field(m, "mHistory")
            local tab = safe_field(list, "mListIdx")
            if tab ~= 0 and tab ~= 1 then return end
            key_items = tab == 1
            local prefix = key_items and "mKeyItem" or "mSubItem"
            top_field, sel_field = prefix.."Top", prefix.."Sel"
            count = safe_field(m, prefix.."Max")
            cols, capacity = 2, key_items and 8 or 6
            layout = key_items and key or sub
            -- Use the native page buttons. Left/right also navigate within a row.
            if key_items then add("page", 3, {98,112,92,92}, "Sub Cards")
            else add("page", 2, {1340,112,92,92}, "Key Items") end
        elseif mode == "shop" then
            if safe_field(m, "mRno") ~= 0 then return end
            gui, layout = safe_field(f, "_ScreenGUI"), shop
            list, top_field, sel_field = m, "mListTop", "mListSel"
            count, capacity = safe_field(m, "mListMax"), 5
            detail = (safe_field(m, "mFlag") or 0) & 1 ~= 0
            if detail then
                -- The card detail covers the prices and both bottom buttons.
                add("key", KEY_Y, {998,450,620,856}, "Close Info")
            else
                add("key", KEY_Y, {874,676,270,76}, "Info")
            end
        elseif mode == "rockman" then
            gui, layout = safe_field(f, "_ScreenGUI"), rockman
            list, top_field, sel_field = f, "mListTop", "mListSelIdx"
            count, capacity = safe_field(f, "mListNum"), 10
            for i=0,math.min(5, safe_field(f, "mMenuNum") or 0)-1 do
                add("Menu", i, {278,533+i*118,442,100}, "Menu "..(i+1))
            end
            add("key", KEY_Y, {688,1013,270,80}, "Noise")
            add("key", KEY_X, {976,1013,270,80}, "Noise Card")
        elseif mode == "ranking" then
            if not is_gui_visible(safe_field(f, "_GuiRanking")) then return end
            -- Only the dimmed margins dismiss the ranking. Leave the table inert.
            add("key", KEY_B, {720,67.5,1440,135}, "Back")
            add("key", KEY_B, {720,1012.5,1440,135}, "Back")
            add("key", KEY_B, {40,540,80,810}, "Back")
            add("key", KEY_B, {1395,540,90,810}, "Back")
            local hit, click = rr3_ui.list_input(boxes, add)
            if click and hit then inject_dialog_key(KEY_B, nil) end
            return
        elseif mode == "record" then
            gui, layout = safe_field(f, "_GuiRecord"), record
            list, top_field, sel_field = f, "mListTopIdx", "mListSelIdx"
            count, capacity = safe_field(f, "mListNum"), 4
            add("key", KEY_Y, {574,1034,270,76}, "Info")
        end
        if not is_gui_visible(gui) or not count then return end
        if mode == "sort" then
            for i=0,2 do add("Sort", i, {313,232+90*i,442,78}, "Sort "..(i+1)) end
            local hit, click, focus = rr3_ui.list_input(boxes, add, nil, mode, 0, 0)
            if focus and safe_set_field(m, "mSortCur", hit.idx) then
                safe_call(gui, "setSortMenuSelectedIndex", hit.idx)
                if click then inject_dialog_key(KEY_A, nil) end
            end
            return
        end

        if mode == "keyword" then add("key", KEY_X, {462,1000,270,80}, "Sort") end
        local first, selected = safe_field(list, top_field), safe_field(list, sel_field)
        if not first or not selected then return end
        if not detail then add("key", KEY_B, layout.exit, "Exit") end
        local limit = layout.x and math.max(0, (count-capacity+cols-1)//cols) or 0
        local top = first//cols
        local r = detail and layout.detail_row or layout.row
        for i=0,math.min(capacity, count-first)-1 do
            add("Row", i, {r[1]+(i%cols)*643,r[2]+(i//cols)*layout.dy,r[3],r[4]}, "Row "..(first+i+1))
        end
        local hit, click, focus, steps, dragging = rr3_ui.list_input(boxes, add, layout, mode, limit, top, false, capacity//cols)
        if not steps then return end
        if hit and hit.kind == "key" and click then
            inject_dialog_key(hit.idx, nil)
            return
        end
        if click and hit and hit.kind == "page" then
            safe_call(f, "callbackTouch", hit.idx)
            return
        end
        if focus and hit.kind == "Menu" then
            local history = safe_field(f, "mHistory")
            if safe_set_field(history, "mMenuSel", hit.idx) then
                safe_call(gui, "setSelectedIndexMenu", hit.idx)
                if click then inject_dialog_key(KEY_A, nil) end
            end
            return
        end
        if count == 0 then return end
        local row = hit and hit.kind == "Row"
        local start, index = first, selected
        if steps ~= 0 or dragging then
            if limit > 0 then
                start = math.max(0, math.min(limit, top+steps))*cols
                local slot = math.max(0, math.min(capacity-1, selected-first))
                if row and cfg.hover_moves_cursor and not dragging then slot = hit.idx end
                index = math.min(count-1, start+slot)
            else
                local next_row = math.max(0, math.min((count-1)//cols, selected//cols+steps))
                index = math.min(count-1, next_row*cols+selected%cols)
            end
        elseif focus and row then
            index = first+hit.idx
        else
            return
        end

        if first ~= start or selected ~= index then
            if not safe_set_field(list, top_field, start) or not safe_set_field(list, sel_field, index) then return end
            if mode == "message" then
                safe_call(gui, "updateListOffset", start)
                if first ~= start then safe_call(gui, "updateMessageList", m) end
                safe_call(gui, "setSelectedIndex", index)
            elseif mode == "keyword" then
                safe_call(gui, "updateScrollOffset", start)
                safe_call(gui, "setKeywordSelectedIndex", index)
            elseif mode == "item" then
                safe_set_field(m, key_items and "mKeyRedraw" or "mSubRedraw", 1)
                safe_call(f, "setSelectInfo")
            elseif mode == "shop" then
                if first ~= start then safe_call(gui, "updateList", start) end
                safe_call(gui, "setSelectedIndexList", index)
                if selected ~= index then safe_call(f, "setMessInfo") end
            elseif mode == "rockman" then
                safe_set_field(f, "mRedrawList", 1)
                safe_call(gui, "updateList", start)
                safe_call(gui, "setSelectedIndexList", index)
            elseif mode == "record" then
                safe_set_field(f, "mReqDrwaList", 1)
                safe_call(gui, "updateBossList", start)
                safe_call(gui, "setSelectedIndex", index)
            end
        end
        if click and row and mode ~= "rockman" then inject_dialog_key(KEY_A, nil) end
    end

    local function hook(screen, method, mode)
        install_hook("app.rr3.cSub"..screen, method,
            function(args) handle(sdk.to_managed_object(args[2]), mode) end,
            function(retval) return retval end)
    end
    hook("LogMail", "moveListSel", "message")
    hook("Keyword", "moveListSel", "keyword")
    hook("Keyword", "moveSort", "sort")
    hook("Item", "moveSelect", "item")
    -- checkTouch follows the snapshot of the old selection. Changing it here
    -- lets the game populate the newly exposed rows.
    hook("Shop", "checkTouch", "shop")
    hook("Rockman", "moveSelect", "rockman")
    hook("Record", "moveSelect", "record")
    hook("Record", "moveRank", "ranking")
end
rr3_ui.install_menu_lists()

-- SF3 character menus. Only own the pointer while the corresponding selection is active.
function rr3_ui.install_character_menus()
    local function hook(screen, method, field, handle)
        install_hook("app.rr3.cSub"..screen, method, function(args)
            if not cfg.enabled or not cfg.enable_rr3_subscreen_touch then return end
            local f = sdk.to_managed_object(args[2])
            local m = screen == "WBFile" and f or safe_field(f, "mMember")
            local gui = safe_field(f, field)
            if m and is_gui_visible(gui) then handle(f, m, gui) end
        end, function(retval) return retval end)
    end

    hook("Brother", "moveBrotherNormalSelect", "_BrotherMenu", function(f, m, gui)
        local history = safe_field(m, "mHistry")
        local current = safe_field(history, "SelNo")
        if not current then return end
        local boxes, add = rr3_ui.list_boxes()
        add("Brother", 66, {720,570,250,296}, "Self")
        for i=0,5 do
            add("Brother", 67+i, {i<3 and 241 or 1198,279+309*(i%3),448,296}, "Brother "..(i+1))
        end
        if current ~= 66 then
            add("key", KEY_Y, {720,166,397,78}, "Satellite Server")
            add("key", KEY_X, {720,269,397,78}, "Change Brother")
        end
        add("key", KEY_B, {720,1001,266,76}, "Exit")
        local hit, click, focus = rr3_ui.list_input(boxes, add)
        if not focus then return end
        if hit.kind == "key" then
            if click then inject_dialog_key(hit.idx, nil) end
            return
        end
        if current ~= hit.idx then
            if not safe_set_field(history, "SelNo", hit.idx) then return end
            safe_call(f, "setCursor")
        end
        if click then inject_dialog_key(KEY_A, nil) end
    end)

    local profile = {sub=true, left=5, arrow=245, top=16, bottom=185}
    local function profile_input(f, mine)
        local upper = safe_call(f, "isUpPageNow")
        if upper == nil then return end
        local boxes, add = rr3_ui.list_boxes()
        if upper then
            if mine then
                add("key", KEY_Y, {729,43,266,76}, "Rezon Card")
                add("key", KEY_X, {1008,43,266,76}, "White Card")
            end
            add("key", KEY_B, {1287,43,266,76}, "Exit")
            add("key", KEY_R, {1350,990,96,106}, "PgDn")
        else
            add("key", KEY_B, {1112,872,267,76}, "Exit")
            add("key", KEY_L, {1350,73,96,106}, "PgUp")
        end
        local hit, click, _, steps = rr3_ui.list_input(boxes, add, profile, 0, 0, 0)
        if click and hit then inject_dialog_key(hit.idx, nil)
        elseif steps and ((upper and steps > 0) or (not upper and steps < 0)) then
            inject_dialog_key(upper and KEY_R or KEY_L, nil)
        end
    end
    hook("WBFile", "moveSelect", "_ProfileMenu", function(f) profile_input(f, true) end)
    hook("WBFile", "moveMainBrother", "_ProfileMenu", function(f)
        -- RNO_BRO_SEL follows the greeting and excludes page transitions.
        local rno = safe_field(f, "mRno")
        if rno and #rno > 0 and safe_field(rno[0], "m_value") == 2 then profile_input(f, false) end
    end)

    local ability = {sub=true, left=2, arrow=137, top=33, bottom=137, x=769, up=238, down=711, track_top=298, track_bottom=652}
    local equip = {sub=true, left=163, arrow=246, top=36, bottom=123, x=1384, up=253, down=641, track_top=314, track_bottom=586}
    -- Sample the new column even when the wheel and pointer move in the same frame.
    local function column_at(_, x) return (x or 0) >= 157 and equip or ability end
    ability.wheel, equip.wheel = column_at, column_at
    hook("Ability", "moveSelect", "_Ability", function(f, m, gui)
        local lists, active = safe_field(m, "mListData"), safe_field(m, "mActiveDir")
        if not lists or #lists < 2 or (active ~= 0 and active ~= 1) then return end
        local boxes, add = rr3_ui.list_boxes()
        local info = safe_field(m, "mInfoShow")
        local layout = column_at(nil, state.nds_x)
        local dir = layout == equip and 1 or 0
        if info and dir ~= active then layout = nil end
        for side=0,1 do
            if not info or side == active then
                local count, top = safe_field(lists[side], "DataNum"), safe_field(lists[side], "TopIdx")
                if not count or not top then return end
                for i=0,math.min(5, count-top)-1 do
                    local rect = side == 0 and {358,241+119*i,684,97} or {1119,271+90*i,383,78}
                    add("Row", i, rect, (side == 0 and "Ability " or "Equip ")..(top+i+1))
                end
            end
        end
        add("key", KEY_B, {167,1001,267,76}, "Exit")
        add("key", KEY_Y, {462,1001,268,76}, "Info")
        add("key", KEY_X, {757,1001,267,76}, "Sort")
        add("key", KEY_START, {167,905,267,76}, "Remove All")
        local list = lists[dir]
        local count, top, sel = safe_field(list, "DataNum"), safe_field(list, "TopIdx"), safe_field(list, "SelIdx")
        if not count or not top or not sel then return end
        local limit = math.max(0, count-5)
        local hit, click, focus, steps, dragging = rr3_ui.list_input(boxes, add, layout, dir, limit, top, false, 5)
        if not steps then return end
        if click and hit and hit.kind == "key" then
            if dir ~= active and (hit.idx == KEY_L or hit.idx == KEY_R) then safe_call(f, "setActiveList", dir) end
            inject_dialog_key(hit.idx, nil)
            return
        end
        local row = hit and hit.kind == "Row"
        if not layout or count == 0 or not (steps ~= 0 or dragging or (focus and row)) then return end
        -- Confirm the row that was visible at mouse-down if a wheel event arrived with it.
        local start = click and top or math.max(0, math.min(limit, top+steps))
        local slot = math.max(0, math.min(4, sel-top))
        if row and (focus or cfg.hover_moves_cursor) and not dragging then slot = hit.idx end
        if not click and limit == 0 and steps ~= 0 then slot = math.max(0, sel+steps) end
        local index = math.min(count-1, start+slot)
        if dir ~= active or top ~= start or sel ~= index then
            local data = safe_field(list, "Ability")
            local id = data and index < #data and safe_field(data[index], "Id")
            if not id or not safe_set_field(list, "TopIdx", start) or not safe_set_field(list, "SelIdx", index) then return end
            if dir ~= active then safe_call(f, "setActiveList", dir) end
            local prefix = dir == 0 and "Ability" or "Equip"
            if start ~= top then
                safe_call(gui, "update"..prefix.."ScrollOffset", start)
                safe_call(gui, "update"..prefix.."List", list, safe_field(f, "mAbilityInfo"))
            end
            safe_call(gui, "set"..prefix.."SelectedIndex", index)
            safe_call(f, "setInfoAbilityId", id)
        end
        if click and row and safe_field(m, "mActiveDir") == dir then inject_dialog_key(KEY_A, nil) end
    end)

    hook("Ability", "moveSort", "_Ability", function(f, m, gui)
        local boxes, add = rr3_ui.list_boxes()
        for i=0,2 do add("Sort", i, {1106,177+i*90,438,77}, "Sort "..(i+1)) end
        local hit, click, focus = rr3_ui.list_input(boxes, add)
        if focus and safe_set_field(m, "mSortCur", hit.idx) then
            safe_call(gui, "setSortSelectedIndex", hit.idx)
            if click then inject_dialog_key(KEY_A, nil) end
        end
    end)

    local weapon = {sub=true, left=125, arrow=241, top=27, bottom=105}
    local function warrock()
        local boxes, add = rr3_ui.list_boxes()
        add("key", KEY_B, {1270,642,268,76}, "Exit")
        return boxes, add
    end
    hook("Warrock", "moveSelMenu", "_ScreenGUI", function()
        local boxes, add = warrock()
        add("Menu", 0, {470,893,329,83}, "Change Equipment")
        add("Menu", 1, {470,983,329,83}, "Cancel")
        local hit, click, focus = rr3_ui.list_input(boxes, add)
        if not focus then return end
        if hit.kind == "key" or (click and hit.idx == 1) then
            if click then inject_dialog_key(KEY_B, nil) end
            return
        end
        -- The inline prompt keeps its live cursor in MsgTalk, not in menu history.
        if not fn_get_rr_text then return end
        local ok, manager = pcall(function() return fn_get_rr_text:call(nil) end)
        local players = ok and safe_field(manager, "_MessagePlayer")
        local player = players and #players > 1 and players[1]
        if not player then return end
        local talk = safe_field(player, "_MsgTalk")
        local row = safe_field(talk, "mSelItemCurY")
        if row == nil then return end
        if click then
            if safe_set_field(talk, "mSelItemCurY", hit.idx) then inject_dialog_key(KEY_A, nil) end
        elseif row ~= hit.idx then
            -- Let the game move the inline arrow along with the selection.
            inject_dialog_key(hit.idx == 1 and KEY_DOWN or KEY_UP, nil)
        end
    end)
    hook("Warrock", "moveSelWeapon", "_ScreenGUI", function()
        local boxes, add = warrock()
        add("key", KEY_LEFT, {750,228,86,86}, "Previous")
        add("key", KEY_RIGHT, {1351,228,86,86}, "Next")
        add("key", KEY_A, {1049,228,490,104}, "Equip")
        local hit, click, _, steps = rr3_ui.list_input(boxes, add, weapon, 0, 0, 0)
        if click and hit then inject_dialog_key(hit.idx, nil)
        elseif steps and steps ~= 0 then inject_dialog_key(steps < 0 and KEY_LEFT or KEY_RIGHT, nil) end
    end)

    local noise = {sub=true, left=18, arrow=244, top=22, bottom=161}
    hook("LagNoise", "moveSelect", "_NoisedCardView", function(f, m, gui)
        local count, sel = safe_field(m, "mListMax"), safe_field(m, "mListSel")
        if not count or not sel then return end
        local boxes, add = rr3_ui.list_boxes()
        add("key", KEY_B, {236,1001,268,76}, "Exit")
        for i=0,math.min(count,5)-1 do add("Row", i, {759,207+i*156,1295,148}, "Noise Card "..(i+1)) end
        local hit, click, focus, steps = rr3_ui.list_input(boxes, add, noise, 0, 0, 0)
        if not steps then return end
        if click and hit and hit.kind == "key" then inject_dialog_key(KEY_B, nil) return end
        if count == 0 or not (focus and hit.kind == "Row" or steps ~= 0) then return end
        local index = hit and hit.idx
        if steps ~= 0 and not (click and hit) then index = math.max(0, math.min(count-1, sel+steps)) end
        if index ~= sel then
            if not safe_set_field(m, "mListSel", index) then return end
            safe_call(gui, "setCardListIndex", index)
        end
        if click and hit then inject_dialog_key(KEY_A, nil) end
    end)
end
rr3_ui.install_character_menus()

install_hook("app.rr3.cSubControl", "move",
    function(args)
        local sub_ctrl = sdk.to_managed_object(args[2])
        if sub_ctrl then collect_rr3_subscrn_touch_boxes(sub_ctrl) end
    end,
    function(retval) return retval end
)

install_hook("app.rr3.cSubscrnPopFinger", "movePopup",
    function(args)
        local pop = sdk.to_managed_object(args[2])
        if not pop or not cfg.enabled or not cfg.enable_rr3_subscreen_touch then return end
        rr3_diag.finger_calls = rr3_diag.finger_calls + 1
        state.last_rr3_finger_frame = state.frame_count
        if state.active_game == "None" then state.active_game = "RR3" end

        local eng = 1
        local nx, ny, nw, nh = 48.0, 32.0, 160.0, 144.0
        local m_touch = safe_field(pop, "mTouch")
        if m_touch then
            local e = safe_call(m_touch, "getEngineId")
            if e == 0 or e == 1 then eng = e end
            local l = safe_call(m_touch, "getGlobalTouchLeft") or 0
            local t = safe_call(m_touch, "getGlobalTouchTop") or 0
            local r = safe_call(m_touch, "getGlobalTouchRight") or 0
            local b = safe_call(m_touch, "getGlobalTouchBottom") or 0
            if (r - l) >= 16 and (b - t) >= 16 then
                nx, ny, nw, nh = l, t, r - l, b - t
            end
        end

        local wx, wy, ww, wh = nds_rect_to_window(eng, nx, ny, nw, nh)
        local inside = wx and point_in_rect(pointer.x, pointer.y, wx, wy, ww, wh) or false
        if wx then
            rr3_numkey_state.finger_box = { x = wx, y = wy, w = ww, h = wh, hit = inside }
        end
        -- Hold DS KEY_A continuously while mouse button or touch finger is held inside the scanner box
        if pointer.down and inside then
            state.pending_lclick = false
            inject_dialog_key(KEY_A, nil)
        end
    end,
    function(retval) return retval end
)

install_hook("app.rr3.cSubscrnPopNumkey", "updateSelection",
    function(args)
        local pop = sdk.to_managed_object(args[2])
        if pop and cfg.enabled and cfg.enable_rr3_subscreen_touch then
            rr3_diag.numkey_calls = rr3_diag.numkey_calls + 1
            handle_rr3_numkey_instance(pop)
        end
    end,
    function(retval) return retval end
)

re.on_config_save(function()
    save_config()
end)

-- ============================================================================
-- Frame Loop & Overlay Drawing
-- ============================================================================
re.on_frame(function()
    poll_mouse_and_screen()
    if not state.focused then return end
    poll_field_touch_access_passive()

    if not cfg.enabled then return end

    if cfg.debug_overlay then
        if state.main_rect then
            local mr = state.main_rect
            draw.outline_rect(mr.x, mr.y, mr.w, mr.h, 0x88FFAA00)
        end
        if state.sub_rect then
            local r = state.sub_rect
            draw.outline_rect(r.x, r.y, r.w, r.h, 0xFF00FF00)

            if state.in_custom_select then
                for _, b in ipairs(state.custom_hitboxes) do
                    local bx = r.x + (b.x / NDS_W) * r.w
                    local by = r.y + (b.y / NDS_H) * r.h
                    local bw = (b.w / NDS_W) * r.w
                    local bh = (b.h / NDS_H) * r.h
                    local is_hov = (state.hovered_id == b.id)
                    local col = is_hov and 0xFF00FFFF or (b.enabled and 0xAA00FF88 or 0xAA4444FF)
                    draw.outline_rect(bx, by, bw, bh, col)
                    draw.text(b.label, bx + 4, by + 4, col)
                end
            end

            local hud = string.format("[%s/%s | Ptr:%s | Ctx:%s(%s)] NDS:(%.1f, %.1f) Out:[%s]",
                state.active_game, state.active_mode, pointer.type, ctx.current, ctx.source,
                state.nds_x, state.nds_y, format_ds_mask(ctx.last_custom_mask))
            draw.text(hud, r.x + 6, r.y + 6, 0xFFFFFFFF)
            if (state.frame_count - rr12_custom_diag.last_frame) <= 3 then
                local hud12 = string.format("RR12Custom[%s] rno=%d/%d/%d cur=%d(L%d) sel=%d br=%d rlt=%d(%d) %s | %s",
                    rr12_custom_diag.game, rr12_custom_diag.rno1, rr12_custom_diag.rno2, rr12_custom_diag.rno3,
                    rr12_custom_diag.cursor_idx, rr12_custom_diag.cursor_line, rr12_custom_diag.select_num,
                    rr12_custom_diag.brother_id, rr12_custom_diag.roulette_id, rr12_custom_diag.roulette_cnt,
                    rr12_custom_diag.star_or_tribe, rr12_custom_diag.last_action)
                draw.text(hud12, r.x + 6, r.y + 22, 0xFF00FFFF)
            end
        end

        if state.in_choice_dialog then
            for _, b in ipairs(state.choice_hitboxes) do
                local col = b.hit and 0xFF00FFFF or 0xFFFF00FF
                draw.outline_rect(b.x, b.y, b.w, b.h, col)
                draw.text(b.label, b.x + 4, b.y + 4, col)
            end
        end

        if #state.field_access_hitboxes > 0 then
            for _, b in ipairs(state.field_access_hitboxes) do
                local col = b.hit and 0xFF00FFFF or ((b.status ~= 0) and 0xFF00FF88 or 0x8800AAFF)
                draw.outline_rect(b.x, b.y, b.w, b.h, col)
                draw.text(b.label, b.x + 4, b.y + 4, col)
            end
        end

        if #state.rr3_touch_hitboxes > 0 then
            for _, b in ipairs(state.rr3_touch_hitboxes) do
                local is_win = (state.rr3_touch_hit == b)
                local col = is_win and 0xFF00FFFF or (b.hit and 0xFFFFFF00 or 0xAA88FF44)
                draw.outline_rect(b.x, b.y, b.w, b.h, col)
                draw.text(b.label, b.x + 4, b.y + 4, col)
            end
        end

        if #rr3_numkey_state.boxes > 0 then
            for _, b in ipairs(rr3_numkey_state.boxes) do
                local col = b.hit and 0xFF00FFFF or 0xFFFFAA00
                draw.outline_rect(b.x, b.y, b.w, b.h, col)
                draw.text(b.label, b.x + 4, b.y + 4, col)
            end
        end

        if rr3_numkey_state.finger_box then
            local fb = rr3_numkey_state.finger_box
            local col = (fb.hit and pointer.down) and 0xFF00FF00 or (fb.hit and 0xFF00FFFF or 0xFFFF8800)
            draw.outline_rect(fb.x, fb.y, fb.w, fb.h, col)
            draw.text(string.format("FINGER HOLD (f=%d)", pointer.hold_frames), fb.x + 4, fb.y + 4, col)
        end
    end

    local minigame_active = (state.frame_count - state.last_minigame_frame) <= 3
    local px, py = pointer.x, pointer.y
    local show_mouse = pointer.type == "mouse"
        and px >= 0 and px < state.win_w and py >= 0 and py < state.win_h
    local show_touch = pointer.type == "touch" and pointer.down and (
        state.in_custom_select
        or minigame_active
        or state.in_choice_dialog
        or state.in_dialog_wait
        or state.rr3_subscrn_active
        or (#state.field_access_hitboxes > 0)
        or (#rr3_numkey_state.boxes > 0)
        or (rr3_numkey_state.finger_box ~= nil))

    if cfg.show_custom_cursor and (show_mouse or show_touch) and not reframework:is_drawing_ui() then
        local is_over_target = (state.hovered_id ~= nil)
            or (minigame_active and state.minigame_hit)
            or (state.hovered_choice_label ~= nil)
            or (state.rr3_touch_hit ~= nil)
            or (rr3_numkey_state.hit ~= nil)
            or (rr3_numkey_state.finger_box ~= nil and rr3_numkey_state.finger_box.hit)
        if not is_over_target and #state.field_access_hitboxes > 0 then
            for _, b in ipairs(state.field_access_hitboxes) do
                if b.hit then is_over_target = true; break end
            end
        end

        if show_mouse then
            local col = is_over_target and 0xFF00FFFF or 0xFFFFFFFF
            draw.filled_rect(px - 3, py - 3, 6, 6, col)
            draw.outline_rect(px - 5, py - 5, 10, 10, 0xFF000000)
            draw.line(px - 9, py, px - 5, py, col)
            draw.line(px + 5, py, px + 9, py, col)
            draw.line(px, py - 9, px, py - 5, col)
            draw.line(px, py + 5, px, py + 9, col)
        else
            -- Touch contact ring (visible ONLY while touching screen; zero lingering cursor on touch)
            local col = is_over_target and 0xFF00FFAA or 0xAAFFFFFF
            draw.outline_rect(px - 14, py - 14, 28, 28, col)
            draw.outline_rect(px - 12, py - 12, 24, 24, 0xCC000000)
            draw.filled_rect(px - 2, py - 2, 4, 4, col)
        end
    end
end)

-- ============================================================================
-- REFramework Settings, Keybind Editor & Calibration UI
-- ============================================================================
local function start_rebind(action_id, action_label, slot)
    rebind.active = true
    rebind.stage = "WAIT_RELEASE"
    rebind.action_id = action_id
    rebind.action_label = action_label
    rebind.slot = slot
    rebind.start_frame = state.frame_count
end

local function key_label(kid)
    local kd = KEY_BY_ID[kid]
    return kd and kd.label or "---"
end

local function draw_keybind_group(ctx_key, title)
    if imgui.tree_node(title) then
        local actions = CONTEXT_ACTIONS[ctx_key]
        for _, act in ipairs(actions) do
            local pair = cfg.keybinds[act.id]
            if not pair then
                pair = { "NONE", "NONE" }
                cfg.keybinds[act.id] = pair
            end

            local is_cap_1 = rebind.active and rebind.action_id == act.id and rebind.slot == 1
            local is_cap_2 = rebind.active and rebind.action_id == act.id and rebind.slot == 2

            local lbl1 = is_cap_1 and "[ Press Key / Mouse... ]" or key_label(pair[1])
            local lbl2 = is_cap_2 and "[ Press Key / Mouse... ]" or key_label(pair[2])

            imgui.text(string.format("%-28s", act.label))
            imgui.same_line()
            if imgui.button(string.format(" %s ##kb_%s_1", lbl1, act.id)) then
                start_rebind(act.id, act.label, 1)
            end
            imgui.same_line()
            if imgui.button(string.format(" %s ##kb_%s_2", lbl2, act.id)) then
                start_rebind(act.id, act.label, 2)
            end
            imgui.same_line()
            if imgui.button(string.format("Clr##clr_%s", act.id)) then
                pair[1] = "NONE"
                pair[2] = "NONE"
                rebuild_bound_keys()
                save_config()
            end
        end
        imgui.tree_pop()
    end
end

re.on_draw_ui(function()
    if imgui.tree_node(MOD_NAME) then
        local changed
        local any_changed = false
        local function chk(label, val)
            local c, nv = imgui.checkbox(label, val)
            if c then any_changed = true end
            return nv
        end

        cfg.enabled = chk("Enable Mod", cfg.enabled)

        -- ====================================================================
        -- Context-Split Custom Keybinds Section (v0.6)
        -- ====================================================================
        if imgui.tree_node("Custom Keybinds (Battle / Field / Menu + Mouse Buttons)") then
            cfg.enable_custom_keybinds = chk("Enable Context-Split Custom Keybinds", cfg.enable_custom_keybinds)
            cfg.override_game_mkb = chk("Replace Game MKB Ingame Binds (Prevent Conflicts, Gamepad OK)", cfg.override_game_mkb)
            cfg.context_switch_guard = chk("Context-Switch Anti-Misfire Guard (Wait Release on Mode Switch)", cfg.context_switch_guard)

            imgui.text(string.format("Active Context: %s (%s) | DS Out: [%s] | PadOrig: [%s]",
                ctx.current, ctx.source, format_ds_mask(ctx.last_custom_mask), format_ds_mask(ctx.last_pad_orig)))

            if rebind.active then
                imgui.separator()
                imgui.text(string.format(">> LISTENING [%s] (%s Slot %d): Press any Key, Mouse M1-M5, or Wheel! <<",
                    rebind.stage, rebind.action_label, rebind.slot))
                imgui.text("   (Press Esc to Cancel, Delete to Unbind)")
                if imgui.button("Cancel Rebind") then
                    rebind.active = false
                    rebind.stage = "IDLE"
                end
                imgui.separator()
            end

            if imgui.button("Preset: Action MKB (WASD + M1 Buster + M2 Card)") then
                cfg.keybinds = clone_keybinds(PRESET_ACTION_MKB)
                rebuild_bound_keys()
                save_config()
            end
            imgui.same_line()
            if imgui.button("Preset: Classic Keyboard (WASD + J/K/L)") then
                cfg.keybinds = clone_keybinds(PRESET_CLASSIC_KB)
                rebuild_bound_keys()
                save_config()
            end

            if imgui.button("Save Config") then
                save_config()
            end
            imgui.same_line()
            if imgui.button("Reload Config") then
                load_config()
            end
            if config_status_msg ~= "" then
                imgui.same_line()
                imgui.text(config_status_msg)
            end

            imgui.text("Click any slot button [Primary] [Secondary] to bind Keyboard or Mouse (M1-M5 / Wheel):")
            draw_keybind_group("BATTLE", "1. Battle Controls (Active Combat: Buster / Card / Shield / Custom)")
            draw_keybind_group("FIELD",  "2. Field Controls (Exploration: Move / Interact / Dash / Menu)")
            draw_keybind_group("MENU",   "3. Menu / Custom / Dialog / Result Controls (Confirm / Cancel)")

            imgui.tree_pop()
        end

        -- ====================================================================
        -- Dual-Modality Input (Mouse + Touchscreen Coexistence) (v0.7)
        -- ====================================================================
        if imgui.tree_node("Input Modality (Mouse + Native Touchscreen)") then
            changed, cfg.input_modality_mode = imgui.combo("Pointer Modality Mode", cfg.input_modality_mode, {
                "1: Auto (Mouse Hover + Native Touch Direct)",
                "2: Direct Touch Only (Zero-Hover Stylus)",
                "3: Mouse Only (Ignore Native Touch API)",
            })
            if changed then any_changed = true end

            changed, cfg.touch_slop_px = imgui.drag_float("Touch Drag Slop (Window px)", cfg.touch_slop_px, 0.5, 2.0, 48.0)
            if changed then any_changed = true end

            changed, cfg.touch_promotion_guard_frames = imgui.slider_int("Mouse Promotion Guard (Frames)", cfg.touch_promotion_guard_frames, 0, 20)
            if changed then any_changed = true end

            imgui.text(string.format("Active Pointer: %s | NativeTouchSeen: %s (%s) | PromoSuppressed: %d",
                pointer.type, tostring(pointer.native_touch_seen), pointer.native_touch_src, pointer.promoted_suppressed))
            imgui.text(string.format("Pointer Down:%s Drag:%s Hold:%df | Pos:(%.1f, %.1f)",
                tostring(pointer.down), tostring(pointer.is_dragging), pointer.hold_frames, pointer.x, pointer.y))

            imgui.tree_pop()
        end

        -- ====================================================================
        -- Stylus & Touch Controls Section
        -- ====================================================================
        if imgui.tree_node("Stylus & Touch Controls (Custom / Field Access / SF3 SubScreens / Dialog)") then
            cfg.enable_custom_screen = chk("Enable Battle Custom Screen (SF1/SF2/SF3)", cfg.enable_custom_screen)
            cfg.enable_choice_dialogs = chk("Enable Choice Dialogs (Support/Noise/Yes-No)", cfg.enable_choice_dialogs)
            cfg.enable_dialog_advance = chk("Click/Tap Dialogue Box to Advance Text", cfg.enable_dialog_advance)
            cfg.enable_field_touch_access = chk("Enable SF1/SF2 Field Touch Access (Wave Holes / Comps / Warps)", cfg.enable_field_touch_access)
            if cfg.enable_field_touch_access then
                local fa_eng_idx = (cfg.field_access_engine == 1) and 2 or 1
                local c_fa, nv_fa = imgui.combo("SF1/SF2 Field Access Target Screen", fa_eng_idx, {
                    "1: Main Screen (2DA / 3D Field)",
                    "2: Sub Screen (2DB / Bottom)",
                })
                if c_fa then
                    cfg.field_access_engine = (nv_fa == 2) and 1 or 0
                    any_changed = true
                end
                cfg.field_access_center_anchor = chk("SF1/SF2 Field Access: Center Anchor (Toggle if hitboxes offset)", cfg.field_access_center_anchor)
                cfg.field_access_only_live = chk("SF1/SF2 Field Access: Only Active/Live Targets (Hide s=0)", cfg.field_access_only_live)
            end
            cfg.enable_rr3_subscreen_touch = chk("Enable SF3 Universal SubScreens & Popups (Transer / Finger / 10-Key)", cfg.enable_rr3_subscreen_touch)
            if cfg.enable_rr3_subscreen_touch then
                cfg.rr3_touch_higher_z_on_top = chk("SF3 SubScreen Touch: Higher zOrder On Top", cfg.rr3_touch_higher_z_on_top)
            end
            cfg.hover_moves_cursor = chk("Mouse Hover Moves Cursor (Always Zero-Hover on Touch)", cfg.hover_moves_cursor)
            cfg.right_click_cancel = chk("Right Click = Cancel / Back (B)", cfg.right_click_cancel)
            cfg.middle_click_info = chk("Middle Click = Card Info (Y)", cfg.middle_click_info)
            cfg.show_custom_cursor = chk("Show Stylus Pointer / Touch Ring", cfg.show_custom_cursor)
            cfg.debug_overlay = chk("Show Debug Overlay (Hitboxes)", cfg.debug_overlay)
            cfg.allow_click_with_menu = chk("Allow Game Clicks While Menu Open (Debug)", cfg.allow_click_with_menu)

            changed, cfg.pivot_mode = imgui.combo("Screen Anchor Mode", cfg.pivot_mode, {
                "1: Top-Left Anchor (Default / Auto-Scale)",
                "2: Center Anchor",
            })
            if changed then any_changed = true end
            cfg.rr3_higher_prio_on_top = chk("SF3 Overlapping Cards: Higher Prio On Top", cfg.rr3_higher_prio_on_top)
            changed, cfg.offset_x = imgui.drag_float("Manual Offset X (Virtual 1920)", cfg.offset_x, 1.0, -960.0, 960.0)
            if changed then any_changed = true end
            changed, cfg.offset_y = imgui.drag_float("Manual Offset Y (Virtual 1080)", cfg.offset_y, 1.0, -540.0, 540.0)
            if changed then any_changed = true end

            imgui.tree_pop()
        end

        if any_changed then
            save_config()
        end

        imgui.separator()
        if state.clicks_blocked_by_ui then
            imgui.text("NOTE: Inputs paused while REFramework menu is open (press Insert to close)")
        end
        imgui.text(string.format("Context: %s (%s) | Ptr: %s | Game: %s | Mode: %s",
            ctx.current, ctx.source, pointer.type, state.active_game, state.active_mode))
        imgui.text(string.format("Active: Custom:%s Choice:%s Dialog:%s FieldAcc:%d RR3Sub:%d NumKey:%d",
            tostring(state.in_custom_select), tostring(state.in_choice_dialog), tostring(state.in_dialog_wait),
            #state.field_access_hitboxes, #state.rr3_touch_hitboxes, #rr3_numkey_state.boxes))
        imgui.text(string.format("Window: %.0fx%.0f | PtrPos: (%.1f, %.1f) | SubNDS: (%.1f, %.1f)",
            state.win_w, state.win_h, pointer.x, pointer.y, state.nds_x, state.nds_y))
        imgui.text(string.format("Hover Custom:%s | Choice:%s | RR3Ctrl:%s | DS Out:[%s] | Suppressed:%d",
            tostring(state.hovered_id), tostring(state.hovered_choice_label),
            tostring(state.rr3_touch_hit and state.rr3_touch_hit.ctrl_id or nil),
            format_ds_mask(ctx.last_custom_mask), ctx.mkb_suppressed_count))
        if state.last_msg_debug ~= "" then
            imgui.text("MsgPlayer: " .. state.last_msg_debug)
        end
        if state.last_choice_debug ~= "" then
            imgui.text("ChoiceInfo: " .. state.last_choice_debug)
        end
        imgui.text(string.format("Clicks L:%d R:%d M:%d | Injected:%d | MakePad:%d Trg:%d On:%d",
            state.click_count_l, state.click_count_r, state.click_count_m,
            state.injected_count, state.makepad_hits, state.pad_read_trg_hits, state.pad_read_on_hits))
        if #state.field_access_hitboxes > 0 or field_access_trig.calls > 0 then
            imgui.text(string.format("FieldAcc IsTouchCheck: calls=%d match=%d orig1=%d | last=%s | orig1=%s",
                field_access_trig.calls, field_access_trig.matches, field_access_trig.orig_true,
                field_access_trig.last_call, field_access_trig.last_orig_true))
            imgui.text("FieldAcc LastClick: " .. field_access_trig.last_click)
        end
        if rr3_diag.sub_ctrl_calls > 0 or rr3_diag.sub_popup_wait_calls > 0 then
            imgui.text(string.format("RR3Sub: wait=%d menu=%d boxes=%d | kw=%d mnu=%d ns=%d | fng=%d num=%d",
                rr3_diag.sub_popup_wait_calls, rr3_diag.sub_popup_menu_calls, #state.rr3_touch_hitboxes,
                rr3_diag.kw_idx, rr3_diag.menu_idx, rr3_diag.noise_idx,
                rr3_diag.finger_calls, rr3_diag.numkey_calls))
            if rr3_diag.last_click ~= "none" then
                imgui.text("RR3Sub LastClick: " .. rr3_diag.last_click)
            end
        end
        if rr12_custom_diag.move_calls > 0 or rr12_custom_diag.select_key_calls > 0 then
            imgui.text(string.format("RR12Custom[%s]: rno=%d/%d/%d move=%d selKey=%d | cur=%d(L%d) sel=%d | %s",
                rr12_custom_diag.game, rr12_custom_diag.rno1, rr12_custom_diag.rno2, rr12_custom_diag.rno3,
                rr12_custom_diag.move_calls, rr12_custom_diag.select_key_calls,
                rr12_custom_diag.cursor_idx, rr12_custom_diag.cursor_line,
                rr12_custom_diag.select_num, rr12_custom_diag.star_or_tribe))
            imgui.text(string.format("RR12Custom Act: %s | CardList: %s",
                rr12_custom_diag.last_action, rr12_custom_diag.card_list_text))
            imgui.text("RR12Custom Icons: " .. rr12_custom_diag.icons_text)
        end

        imgui.tree_pop()
    end
end)
