-- mmsflc_stylus.lua
-- MMSFLC Stylus - Nintendo DS Stylus / Mouse Control Mod for Mega Man Star Force Legacy Collection (v0.5)
-- Features:
--   1. Battle Custom Screen card selection (SF1 / SF2 / SF3)
--   2. In-game Choice Dialogs via MessageDataPlayer / SelectionWindow / cMsgSelect (SF1 / SF2 / SF3)
--   3. Click Dialogue Window to advance text

local MOD_NAME = "MMSFLC Stylus (v0.5)"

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
    show_custom_cursor = true,      -- draw stylus crosshair when mouse-interactive UI is active
    debug_overlay = false,          -- draw screen rects, hitboxes & diagnostic HUD
    allow_click_with_menu = false,  -- allow clicking game UI even while REFramework menu is open
    pivot_mode = 1,                 -- 1 = Top-Left Anchor (Default, auto-adapts to all layouts/scales), 2 = Center Anchor
    rr3_higher_prio_on_top = true,  -- verified in SF3: higher mPrio renders on top
    offset_x = 0.0,                 -- manual calibration fine-tune (virtual 1920x1080 px)
    offset_y = 0.0,
}

-- ============================================================================
-- Constants (verified from il2cpp_dump.json & in-game calibration)
-- ============================================================================
local NDS_W = 256.0
local NDS_H = 192.0
local VIRTUAL_W = 1920.0
local VIRTUAL_H = 1080.0
local BASE_SCREEN_W = 1440.0
local BASE_SCREEN_H = 1080.0

local KEY_A = 1
local KEY_B = 2
local KEY_Y = 2048

local ACE_MKB_L_CLICK = 0
local ACE_MKB_R_CLICK = 1
local ACE_MKB_C_CLICK = 2

local HID_BTN_L = 1
local HID_BTN_R = 2
local HID_BTN_M = 4

local RR12_RNO1_SELECT = 3          -- CUSTOM_RNO_1_SELECT
local RR3_RNO0_CARD_SELECT = 2      -- BTL_CSTM_RNO_0_CARD_SELECT
local RR3_RNO1_CS_SELECT = 1        -- BTL_CSTM_RNO_1_CS_SELECT

local RR3_ITEM_OK = 8
local RR3_ITEM_METEOR = 9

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
local td_ga        = sdk.find_type_definition("app.GA")
local td_ace_ga    = sdk.find_type_definition("ace.AceGA")
local td_mouse     = sdk.find_type_definition("via.hid.Mouse")
local td_scene_mgr = sdk.find_type_definition("via.SceneManager")
local td_point     = sdk.find_type_definition("via.Point")

local fn_get_ingame_mgr = td_ga and td_ga:get_method("get_IngameManager")
local fn_get_rr3_gsys   = td_ga and td_ga:get_method("get_RR3GSYS")
local fn_get_rr_text    = td_ga and td_ga:get_method("get_RRTextManager")
local fn_get_ace_mkb    = td_ace_ga and td_ace_ga:get_method("get_MouseKeyboard")

local fn_mouse_device   = td_mouse and td_mouse:get_method("get_Device")
local fn_mouse_merged   = td_mouse and td_mouse:get_method("get_MergedDevice")
local fn_mouse_view_pos = td_mouse and td_mouse:get_method("get_ViewCursorPosition")
local fn_main_view      = td_scene_mgr and td_scene_mgr:get_method("get_MainView")

-- ============================================================================
-- Runtime State
-- ============================================================================
local state = {
    active_game = "None",       -- "RR1" | "RR2" | "RR3" | "None"
    active_mode = "None",       -- "Custom" | "Choice" | "Dialog" | "None"
    in_custom_select = false,
    in_choice_dialog = false,
    in_dialog_wait = false,
    last_custom_frame = -100,
    last_choice_frame = -100,
    last_dialog_frame = -100,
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

    -- Latched clicks (consumed inside game logic hooks)
    pending_lclick = false,
    pending_rclick = false,
    pending_mclick = false,

    -- Dual screen rects in window pixels (0 = Main/Top 2DA, 1 = Sub/Bottom 2DB)
    main_rect = nil,
    sub_rect = nil,
    nds_x = -1.0,
    nds_y = -1.0,
    in_sub = false,

    -- Debug / hitbox snapshots & diagnostics
    custom_hitboxes = {},       -- NDS coords on SubScreen
    choice_hitboxes = {},       -- Window px coords (can be on Main or Sub screen)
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
-- Multi-Source Mouse Button Polling
-- ============================================================================
local function read_mouse_buttons()
    local down_l, down_r, down_m = false, false, false
    local trig_l, trig_r, trig_m = false, false, false
    local hid_mask = 0
    local src = "none"

    if fn_get_ace_mkb then
        local ok_m, mkb_mgr = pcall(function() return fn_get_ace_mkb:call(nil) end)
        if ok_m and mkb_mgr then
            local mkb = safe_call(mkb_mgr, "get_MainMouseKeyboard")
            if mkb then
                src = "ace"
                if safe_call(mkb, "isOn", ACE_MKB_L_CLICK) then down_l = true end
                if safe_call(mkb, "isOn", ACE_MKB_R_CLICK) then down_r = true end
                if safe_call(mkb, "isOn", ACE_MKB_C_CLICK) then down_m = true end
                if safe_call(mkb, "isTrigger", ACE_MKB_L_CLICK) then trig_l = true end
                if safe_call(mkb, "isTrigger", ACE_MKB_R_CLICK) then trig_r = true end
                if safe_call(mkb, "isTrigger", ACE_MKB_C_CLICK) then trig_m = true end
            end
        end
    end

    local function poll_hid_dev(fn)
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
            if (bdown & HID_BTN_L) ~= 0 then trig_l = true end
            if (bdown & HID_BTN_R) ~= 0 then trig_r = true end
            if (bdown & HID_BTN_M) ~= 0 then trig_m = true end
        end
    end

    poll_hid_dev(fn_mouse_merged)
    poll_hid_dev(fn_mouse_device)

    state.last_hid_mask = hid_mask
    state.last_ace_src = src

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
-- Per-Frame Update
-- ============================================================================
local function poll_mouse_and_screen()
    state.frame_count = state.frame_count + 1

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

    if state.in_choice_dialog then
        state.active_mode = "Choice"
    elseif state.in_custom_select then
        state.active_mode = "Custom"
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

    -- Cursor position
    local mx, my = nil, nil
    if fn_mouse_view_pos then
        local ok_p, pt = pcall(function() return fn_mouse_view_pos:call(nil) end)
        if ok_p and pt then
            mx, my = pt.x, pt.y
        end
    end
    if not mx then
        local ok_im, mp = pcall(imgui.get_mouse)
        if ok_im and mp then
            mx, my = mp.x, mp.y
        end
    end
    if mx and my then
        state.mouse_moved = (math.abs(mx - state.mx) > 0.5) or (math.abs(my - state.my) > 0.5)
        state.prev_mx, state.prev_my = state.mx, state.my
        state.mx, state.my = mx, my
    else
        state.mouse_moved = false
    end

    update_screen_rects()
    local _, in_sub, _, _, nx, ny = get_screen_mouse_coords(1)
    state.in_sub = in_sub
    state.nds_x = nx
    state.nds_y = ny

    local _, in_main = get_screen_mouse_coords(0)
    local in_any_screen = in_sub or in_main

    local cl, cr, cm = read_mouse_buttons()
    local ui_open = reframework:is_drawing_ui()
    local allow_clicks = cfg.enabled and (not ui_open or (cfg.allow_click_with_menu and in_any_screen))
    state.clicks_blocked_by_ui = (ui_open and not cfg.allow_click_with_menu)

    if allow_clicks then
        if cl then
            state.pending_lclick = true
            state.click_count_l = state.click_count_l + 1
        end
        if cr then
            state.pending_rclick = true
            state.click_count_r = state.click_count_r + 1
        end
        if cm then
            state.pending_mclick = true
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
local function build_rr12_hitboxes(custom_obj, is_rr2)
    local boxes = {}
    local icons = safe_field(custom_obj, "mCustomIconWork")
    if not icons then return boxes end

    local count = safe_call(icons, "get_Length") or 0
    local ok_w = is_rr2 and 64 or 62
    local ok_h = is_rr2 and 32 or 28
    local cancel_w = is_rr2 and 186 or 190
    local cancel_h = 28

    for i = 0, math.min(count - 1, 7) do
        local icon = safe_call(icons, "get_Item", i)
        if icon then
            local be_flag = safe_field(icon, "BeFlag") or 0
            local en_flag = safe_field(icon, "EnableFlag") or 0
            local px = safe_field(icon, "PosX") or 0
            local py = safe_field(icon, "PosY") or 0
            local w, h, label
            if i <= 5 then
                w, h, label = 80, 70, string.format("Card %d", i + 1)
            elseif i == 6 then
                w, h, label = ok_w, ok_h, "OK"
            else
                w, h, label = cancel_w, cancel_h, "CANCEL"
            end
            if be_flag ~= 0 then
                table.insert(boxes, {
                    id = i,
                    label = label,
                    x = px,
                    y = py,
                    w = w,
                    h = h,
                    enabled = (en_flag ~= 0),
                    prio = i,
                })
            end
        end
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

local function handle_rr12_custom(custom_obj, is_rr2)
    if not cfg.enabled or not cfg.enable_custom_screen then return end
    local rno1 = safe_field(custom_obj, "mRno1")
    if rno1 ~= RR12_RNO1_SELECT then return end

    state.active_game = is_rr2 and "RR2" or "RR1"
    state.in_custom_select = true
    state.last_custom_frame = state.frame_count

    local boxes = build_rr12_hitboxes(custom_obj, is_rr2)
    state.custom_hitboxes = boxes

    local hit = find_hit_rr12(boxes, state.nds_x, state.nds_y)
    state.hovered_id = hit and hit.id or nil

    local cur_idx = safe_field(custom_obj, "mCursorIndex")
    local key_trg = safe_field(custom_obj, "mKeyTrg") or 0

    if hit and cfg.hover_moves_cursor and state.mouse_moved and cur_idx ~= hit.id then
        safe_set_field(custom_obj, "mCursorIndex", hit.id)
        safe_call(custom_obj, "setCustomCursorLineIndex")
        safe_call(custom_obj, "transCustomSelectCursor")
    end

    if state.pending_lclick then
        state.pending_lclick = false
        if hit then
            safe_set_field(custom_obj, "mCursorIndex", hit.id)
            safe_call(custom_obj, "setCustomCursorLineIndex")
            safe_call(custom_obj, "transCustomSelectCursor")
            safe_set_field(custom_obj, "mKeyTrg", key_trg | KEY_A)
            state.injected_count = state.injected_count + 1
        end
    end

    if state.pending_rclick then
        state.pending_rclick = false
        if cfg.right_click_cancel and state.in_sub then
            local kt = safe_field(custom_obj, "mKeyTrg") or 0
            safe_set_field(custom_obj, "mKeyTrg", kt | KEY_B)
            state.injected_count = state.injected_count + 1
        end
    end

    if state.pending_mclick then
        state.pending_mclick = false
        if cfg.middle_click_info and hit and hit.id <= 5 then
            safe_set_field(custom_obj, "mCursorIndex", hit.id)
            safe_call(custom_obj, "setCustomCursorLineIndex")
            safe_call(custom_obj, "transCustomSelectCursor")
            local kt = safe_field(custom_obj, "mKeyTrg") or 0
            safe_set_field(custom_obj, "mKeyTrg", kt | KEY_Y)
            state.injected_count = state.injected_count + 1
        end
    end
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

    if hit and cfg.hover_moves_cursor and state.mouse_moved and cur_item ~= hit.id then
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

local function build_textwin_choice_boxes(text_win, engine_id, is_rr3)
    local boxes = {}
    if not is_textwin_choices_visible(text_win) then return boxes, nil end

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
    local function add_panel(panel, ix, iy, idx1d)
        if not panel then return end
        if safe_call(panel, "get_ActualVisible") == false then return end
        local gp = safe_call(panel, "get_GlobalPosition")
        local gx, gy = read_vec(gp)
        if not gx or not gy then return end

        local wx, wy, ww, wh = rtt_rect_to_window(screen_rect, rtt_w, rtt_h, gx, gy, bw, bh, cp)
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
        local rows = safe_call(panels, "get_Length") or 0
        for y = 0, rows - 1 do
            local row_arr = safe_call(panels, "get_Item", y)
            if row_arr then
                local cols = safe_call(row_arr, "get_Length") or 0
                for x = 0, cols - 1 do
                    add_panel(safe_call(row_arr, "get_Item", x), x, y, y * 3 + x)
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
local function handle_rr3_choice_unified(player, msg_talk, msg_sel, moji_param)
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
    if sel_win then
        boxes, hit = build_fsg_choice_boxes(sel_win, engine_id)
        if #boxes > 0 then mode = "fsg" end
    end

    -- Priority 2: TextWindow inline choices (_Panels[][]) - only when genuinely visible
    if #boxes == 0 and text_win then
        boxes, hit = build_textwin_choice_boxes(text_win, engine_id, true)
        if #boxes > 0 then mode = "textwin" end
    end

    -- Priority 3: Fallback geometry for cMsgSelect / select2 command when FSG wasn't readable
    if #boxes == 0 then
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

    if hit and cfg.hover_moves_cursor and state.mouse_moved and (cur_x ~= hit.ix or cur_y ~= hit.iy) then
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
                        if hit and cfg.hover_moves_cursor and state.mouse_moved and cur_idx ~= hit.idx1d then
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
        if ds_pulse.mask ~= 0 then
            if ds_pulse.fired_frame < 0 then
                ds_pulse.fired_frame = state.frame_count
            end
            local orig = sdk.to_int64(retval) & 0xFFFF
            return sdk.to_ptr(orig | ds_pulse.mask)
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

-- Battle Custom Screen Hooks
install_hook("app.rr1.cCustom", "procCustomSelectKey",
    function(args)
        local obj = sdk.to_managed_object(args[2])
        if obj then handle_rr12_custom(obj, false) end
    end,
    function(retval) return retval end
)

install_hook("app.rr2.cCustom", "procCustomSelectKey",
    function(args)
        local obj = sdk.to_managed_object(args[2])
        if obj then handle_rr12_custom(obj, true) end
    end,
    function(retval) return retval end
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
-- Frame Loop & Overlay Drawing
-- ============================================================================
re.on_frame(function()
    poll_mouse_and_screen()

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

            local hud = string.format("[%s/%s] NDS:(%.1f, %.1f) Hov:%s | L:%d R:%d Inj:%d",
                state.active_game, state.active_mode, state.nds_x, state.nds_y,
                tostring(state.hovered_choice_label or state.hovered_id),
                state.click_count_l, state.click_count_r, state.injected_count)
            draw.text(hud, r.x + 6, r.y + 6, 0xFFFFFFFF)
        end

        if state.in_choice_dialog then
            for _, b in ipairs(state.choice_hitboxes) do
                local col = b.hit and 0xFF00FFFF or 0xFFFF00FF
                draw.outline_rect(b.x, b.y, b.w, b.h, col)
                draw.text(b.label, b.x + 4, b.y + 4, col)
            end
        end
    end

    local show_cursor = state.in_custom_select or state.in_choice_dialog or state.in_dialog_wait
    if cfg.show_custom_cursor and show_cursor and not reframework:is_drawing_ui() then
        local is_over_target = (state.hovered_id ~= nil) or (state.hovered_choice_label ~= nil)
        local col = is_over_target and 0xFF00FFFF or 0xFFFFFFFF
        local mx, my = state.mx, state.my
        draw.filled_rect(mx - 3, my - 3, 6, 6, col)
        draw.outline_rect(mx - 5, my - 5, 10, 10, 0xFF000000)
        draw.line(mx - 9, my, mx - 5, my, col)
        draw.line(mx + 5, my, mx + 9, my, col)
        draw.line(mx, my - 9, mx, my - 5, col)
        draw.line(mx, my + 5, mx, my + 9, col)
    end
end)

-- ============================================================================
-- REFramework Settings & Calibration UI
-- ============================================================================
re.on_draw_ui(function()
    if imgui.tree_node(MOD_NAME) then
        local changed
        changed, cfg.enabled = imgui.checkbox("Enable Mod", cfg.enabled)
        changed, cfg.enable_custom_screen = imgui.checkbox("Enable Battle Custom Screen Mouse", cfg.enable_custom_screen)
        changed, cfg.enable_choice_dialogs = imgui.checkbox("Enable Choice Dialogs Mouse (Support/Noise/Yes-No)", cfg.enable_choice_dialogs)
        changed, cfg.enable_dialog_advance = imgui.checkbox("Click Dialogue Box to Advance Text", cfg.enable_dialog_advance)
        changed, cfg.hover_moves_cursor = imgui.checkbox("Hover Moves Cursor (Uncheck = Click-Only Stylus)", cfg.hover_moves_cursor)
        changed, cfg.right_click_cancel = imgui.checkbox("Right Click = Cancel / Back (B)", cfg.right_click_cancel)
        changed, cfg.middle_click_info = imgui.checkbox("Middle Click = Card Info (Y)", cfg.middle_click_info)
        changed, cfg.show_custom_cursor = imgui.checkbox("Show Stylus Pointer", cfg.show_custom_cursor)
        changed, cfg.debug_overlay = imgui.checkbox("Show Debug Overlay (Hitboxes)", cfg.debug_overlay)
        changed, cfg.allow_click_with_menu = imgui.checkbox("Allow Game Clicks While Menu Open (Debug)", cfg.allow_click_with_menu)

        changed, cfg.pivot_mode = imgui.combo("Screen Anchor Mode", cfg.pivot_mode, {
            "1: Top-Left Anchor (Default / Auto-Scale)",
            "2: Center Anchor",
        })
        changed, cfg.rr3_higher_prio_on_top = imgui.checkbox("SF3 Overlapping Cards: Higher Prio On Top", cfg.rr3_higher_prio_on_top)
        changed, cfg.offset_x = imgui.drag_float("Manual Offset X (Virtual 1920)", cfg.offset_x, 1.0, -960.0, 960.0)
        changed, cfg.offset_y = imgui.drag_float("Manual Offset Y (Virtual 1080)", cfg.offset_y, 1.0, -540.0, 540.0)

        imgui.separator()
        if state.clicks_blocked_by_ui then
            imgui.text("NOTE: Clicks paused while REFramework menu is open (press Insert to close)")
        end
        imgui.text(string.format("Game: %s | Mode: %s (Custom:%s Choice:%s Dialog:%s)",
            state.active_game, state.active_mode,
            tostring(state.in_custom_select), tostring(state.in_choice_dialog), tostring(state.in_dialog_wait)))
        imgui.text(string.format("Window: %.0fx%.0f | Mouse: (%.1f, %.1f) | SubNDS: (%.1f, %.1f)",
            state.win_w, state.win_h, state.mx, state.my, state.nds_x, state.nds_y))
        imgui.text(string.format("Hover Custom:%s | Choice:%s",
            tostring(state.hovered_id), tostring(state.hovered_choice_label)))
        if state.last_msg_debug ~= "" then
            imgui.text("MsgPlayer: " .. state.last_msg_debug)
        end
        if state.last_choice_debug ~= "" then
            imgui.text("ChoiceInfo: " .. state.last_choice_debug)
        end
        imgui.text(string.format("Clicks L:%d R:%d M:%d | Injected:%d | MakePad:%d Trg:%d On:%d",
            state.click_count_l, state.click_count_r, state.click_count_m,
            state.injected_count, state.makepad_hits, state.pad_read_trg_hits, state.pad_read_on_hits))

        imgui.tree_pop()
    end
end)
