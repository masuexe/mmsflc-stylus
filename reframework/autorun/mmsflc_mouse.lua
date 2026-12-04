-- mmsflc_mouse.lua
-- Mega Man Star Force Legacy Collection - Mouse / Stylus Control Mod (v0.2)
-- Target: Battle Custom Screen card selection for SF1 (rr1), SF2 (rr2), SF3 (rr3)

local MOD_NAME = "MMSFLC Mouse Control (Custom Screen v0.2)"

-- ============================================================================
-- Configuration
-- ============================================================================
local cfg = {
    enabled = true,
    hover_moves_cursor = true,      -- true: hover moves cursor + left click selects; false: click-only (classic stylus)
    right_click_cancel = true,      -- right click cancels last selected card (KEY_B)
    middle_click_info = true,       -- middle click opens card info (KEY_Y)
    show_custom_cursor = true,      -- draw stylus crosshair on custom screen (game hides OS cursor)
    debug_overlay = false,          -- draw subscreen rect, card hitboxes & NDS coords
    allow_click_with_menu = false,  -- allow clicking SubScreen even while REFramework menu is open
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

-- ============================================================================
-- Cached Type Definitions & Methods
-- ============================================================================
local td_ga        = sdk.find_type_definition("app.GA")
local td_ace_ga    = sdk.find_type_definition("ace.AceGA")
local td_mouse     = sdk.find_type_definition("via.hid.Mouse")
local td_scene_mgr = sdk.find_type_definition("via.SceneManager")

local fn_get_ingame_mgr = td_ga and td_ga:get_method("get_IngameManager")
local fn_get_rr3_gsys   = td_ga and td_ga:get_method("get_RR3GSYS")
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
    in_custom_select = false,
    last_active_frame = -100,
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

    -- SubScreen rect in window pixels
    sub_rect = nil,
    nds_x = -1.0,
    nds_y = -1.0,
    in_sub = false,

    -- Debug / hitbox snapshots & diagnostics
    hitboxes = {},
    hovered_id = nil,
    debug_info = {},
    clicks_blocked_by_ui = false,
    click_count_l = 0,
    click_count_r = 0,
    click_count_m = 0,
    injected_count = 0,
    pad_read_trg_hits = 0,
    pad_read_on_hits = 0,
    last_hid_mask = 0,
    last_ace_src = "none",
}

-- Active pad injection context (only non-zero during custom select hook execution)
local pad_inject = {
    active = false,
    mask = 0,
    restore_list = {},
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

-- Convert virtual GUI coords (1920x1080, aspect-fitted to window) -> window pixels
local function get_virtual_to_window_transform(win_w, win_h)
    local scale_x = win_w / VIRTUAL_W
    local scale_y = win_h / VIRTUAL_H
    local scale = math.min(scale_x, scale_y)
    local off_x = (win_w - VIRTUAL_W * scale) * 0.5
    local off_y = (win_h - VIRTUAL_H * scale) * 0.5
    return off_x, off_y, scale
end

-- ============================================================================
-- SubScreen Rect Calculation (auto-adapts to all Dual-Screen layouts & scales)
-- ============================================================================
local function compute_sub_screen_rect()
    if not fn_get_ingame_mgr then return nil end
    local ok_mgr, ingame_mgr = pcall(function() return fn_get_ingame_mgr:call(nil) end)
    if not ok_mgr or not ingame_mgr then return nil end

    local gui_screen = safe_field(ingame_mgr, "_GUIIngameScreen")
    if not gui_screen then return nil end

    local panel_sub = safe_field(gui_screen, "_PanelSub")
    local tex_sub = safe_call(gui_screen, "get__TexSub")

    local p_pos_x, p_pos_y = nil, nil
    local p_scl_x, p_scl_y = 1.0, 1.0
    local p_vis = true
    if panel_sub then
        local vis_var = safe_field(panel_sub, "Visible")
        if vis_var then
            local v = safe_call(vis_var, "get_Value")
            if v ~= nil then p_vis = v end
        end
        local pos_var = safe_field(panel_sub, "Position")
        if pos_var then
            p_pos_x, p_pos_y = read_vec(safe_call(pos_var, "get_Value"))
        end
        local scl_var = safe_field(panel_sub, "Scale")
        if scl_var then
            local sx, sy = read_vec(safe_call(scl_var, "get_Value"))
            if sx and sy then p_scl_x, p_scl_y = sx, sy end
        end
    end

    local t_gx, t_gy = nil, nil
    local t_w, t_h = nil, nil
    if tex_sub then
        t_gx, t_gy = read_vec(safe_call(tex_sub, "get_GlobalPosition"))
        t_w, t_h = read_size(safe_call(tex_sub, "get_Size"))
    end

    state.debug_info.panel_vis = p_vis
    state.debug_info.panel_pos = p_pos_x and string.format("%.1f, %.1f", p_pos_x, p_pos_y) or "nil"
    state.debug_info.panel_scl = string.format("%.3f, %.3f", p_scl_x, p_scl_y)
    state.debug_info.tex_gpos  = t_gx and string.format("%.1f, %.1f", t_gx, t_gy) or "nil"
    state.debug_info.tex_size  = t_w and string.format("%.1f x %.1f", t_w, t_h) or "nil"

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
        -- Top-Left Anchor (verified: TexSub GlobalPosition is top-left corner in 1920x1080 space)
        vx = ax
        vy = ay
    else
        -- Center Anchor fallback
        vx = ax - vw * 0.5
        vy = ay - vh * 0.5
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

-- ============================================================================
-- Multi-Source Mouse Button Polling (ace.MouseKeyboardManager + via.hid.Mouse)
-- ============================================================================
local function read_mouse_buttons()
    local down_l, down_r, down_m = false, false, false
    local trig_l, trig_r, trig_m = false, false, false
    local hid_mask = 0
    local src = "none"

    -- Source 1: ace.MouseKeyboardManager -> MainMouseKeyboard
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

    -- Source 2: via.hid.Mouse (MergedDevice & Device raw bitmask)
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

    -- Manual rising-edge detection (never misses a click even if engine clears triggers early)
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
    if state.frame_count - state.last_active_frame > 3 then
        state.in_custom_select = false
        state.active_game = "None"
        state.hitboxes = {}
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

    -- SubScreen mapping (compute before button gating so we know state.in_sub)
    state.sub_rect = compute_sub_screen_rect()
    if state.sub_rect and state.sub_rect.w > 1 and state.sub_rect.h > 1 then
        local u = (state.mx - state.sub_rect.x) / state.sub_rect.w
        local v = (state.my - state.sub_rect.y) / state.sub_rect.h
        state.nds_x = u * NDS_W
        state.nds_y = v * NDS_H
        state.in_sub = (u >= 0.0 and u <= 1.0 and v >= 0.0 and v <= 1.0)
    else
        state.nds_x = -1.0
        state.nds_y = -1.0
        state.in_sub = false
    end

    -- Mouse button polling
    local cl, cr, cm = read_mouse_buttons()
    local ui_open = reframework:is_drawing_ui()
    local allow_clicks = cfg.enabled and (not ui_open or (cfg.allow_click_with_menu and state.in_sub))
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
-- Hit Testing: RR1 & RR2 (mCustomIconWork[0..7])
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
    if not cfg.enabled then return end
    local rno1 = safe_field(custom_obj, "mRno1")
    if rno1 ~= RR12_RNO1_SELECT then return end

    state.active_game = is_rr2 and "RR2" or "RR1"
    state.in_custom_select = true
    state.last_active_frame = state.frame_count

    local boxes = build_rr12_hitboxes(custom_obj, is_rr2)
    state.hitboxes = boxes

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

-- ============================================================================
-- Hit Testing & Pad Injection: RR3 (cBattleCustom)
-- ============================================================================
local function build_rr3_hitboxes(custom_obj)
    local boxes = {}

    -- OK Button (calibrated to the red CUSTOM OK button on SubScreen)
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

    -- Cards mCard[0..7]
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

    -- Meteor Server button (when active)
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

    -- Also patch mRead.Trg & mRead.On directly in case code reads fields without calling readTrg()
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
    if not cfg.enabled then return end

    local main_param = safe_field(custom_obj, "mMainParam")
    local sel_param = safe_field(custom_obj, "mCardSelectParam")
    if not main_param or not sel_param then return end

    local rno0 = safe_field(main_param, "Rno0")
    local rno1 = safe_field(main_param, "Rno1")
    if rno0 ~= RR3_RNO0_CARD_SELECT or rno1 ~= RR3_RNO1_CS_SELECT then return end

    state.active_game = "RR3"
    state.in_custom_select = true
    state.last_active_frame = state.frame_count

    local boxes = build_rr3_hitboxes(custom_obj)
    state.hitboxes = boxes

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
-- Install Hooks for RR1, RR2, RR3 & app.cPad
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

-- Hook app.cPad.readTrg & readOn: injects virtual button bit ONLY while inside moveCardSelect01
install_hook("app.cPad", "readTrg",
    function(args) end,
    function(retval)
        if pad_inject.active and pad_inject.mask ~= 0 then
            state.pad_read_trg_hits = state.pad_read_trg_hits + 1
            local orig = sdk.to_int64(retval) & 0xFFFF
            return sdk.to_ptr(orig | pad_inject.mask)
        end
        return retval
    end
)

install_hook("app.cPad", "readOn",
    function(args) end,
    function(retval)
        if pad_inject.active and pad_inject.mask ~= 0 then
            state.pad_read_on_hits = state.pad_read_on_hits + 1
            local orig = sdk.to_int64(retval) & 0xFFFF
            return sdk.to_ptr(orig | pad_inject.mask)
        end
        return retval
    end
)

-- RR1
install_hook("app.rr1.cCustom", "procCustomSelectKey",
    function(args)
        local obj = sdk.to_managed_object(args[2])
        if obj then handle_rr12_custom(obj, false) end
    end,
    function(retval) return retval end
)

-- RR2
install_hook("app.rr2.cCustom", "procCustomSelectKey",
    function(args)
        local obj = sdk.to_managed_object(args[2])
        if obj then handle_rr12_custom(obj, true) end
    end,
    function(retval) return retval end
)

-- RR3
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

-- ============================================================================
-- Frame Loop & Overlay Drawing
-- ============================================================================
re.on_frame(function()
    poll_mouse_and_screen()

    if not cfg.enabled then return end

    -- Debug overlay (subscreen rect + card hitboxes)
    if cfg.debug_overlay and state.sub_rect then
        local r = state.sub_rect
        draw.outline_rect(r.x, r.y, r.w, r.h, 0xFF00FF00)

        if state.in_custom_select then
            for _, b in ipairs(state.hitboxes) do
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

        local hud = string.format("[%s] NDS:(%.1f, %.1f) InSub:%s Hov:%s | L:%d R:%d Inj:%d",
            state.active_game, state.nds_x, state.nds_y,
            tostring(state.in_sub), tostring(state.hovered_id),
            state.click_count_l, state.click_count_r, state.injected_count)
        draw.text(hud, r.x + 6, r.y + 6, 0xFFFFFFFF)
    end

    -- Custom stylus crosshair during Custom Screen (since game hides system cursor)
    if cfg.show_custom_cursor and state.in_custom_select and not reframework:is_drawing_ui() then
        local col = state.hovered_id ~= nil and 0xFF00FFFF or 0xFFFFFFFF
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
        changed, cfg.enabled = imgui.checkbox("Enable Custom Screen Mouse Control", cfg.enabled)
        changed, cfg.hover_moves_cursor = imgui.checkbox("Hover Moves Cursor (Uncheck = Click-Only Stylus)", cfg.hover_moves_cursor)
        changed, cfg.right_click_cancel = imgui.checkbox("Right Click = Cancel Card (B)", cfg.right_click_cancel)
        changed, cfg.middle_click_info = imgui.checkbox("Middle Click = Card Info (Y)", cfg.middle_click_info)
        changed, cfg.show_custom_cursor = imgui.checkbox("Show Stylus Pointer in Custom Screen", cfg.show_custom_cursor)
        changed, cfg.debug_overlay = imgui.checkbox("Show Debug Overlay (Hitboxes)", cfg.debug_overlay)
        changed, cfg.allow_click_with_menu = imgui.checkbox("Allow SubScreen Clicks While Menu Open (Debug)", cfg.allow_click_with_menu)

        changed, cfg.pivot_mode = imgui.combo("SubScreen Anchor Mode", cfg.pivot_mode, {
            "1: Top-Left Anchor (Default / Auto-Scale)",
            "2: Center Anchor",
        })
        changed, cfg.rr3_higher_prio_on_top = imgui.checkbox("SF3 Overlapping Cards: Higher Prio On Top", cfg.rr3_higher_prio_on_top)
        changed, cfg.offset_x = imgui.drag_float("Manual Offset X (Virtual 1920)", cfg.offset_x, 1.0, -960.0, 960.0)
        changed, cfg.offset_y = imgui.drag_float("Manual Offset Y (Virtual 1080)", cfg.offset_y, 1.0, -540.0, 540.0)

        imgui.separator()
        if state.clicks_blocked_by_ui then
            imgui.text("NOTE: Clicks paused while REFramework menu is open (press Insert to close, or check Debug option above)")
        end
        imgui.text(string.format("Active Game: %s | Custom Select: %s", state.active_game, tostring(state.in_custom_select)))
        imgui.text(string.format("Window: %.0fx%.0f | Mouse: (%.1f, %.1f)", state.win_w, state.win_h, state.mx, state.my))
        imgui.text(string.format("NDS SubScreen: (%.1f, %.1f) | InSub: %s | Hover: %s",
            state.nds_x, state.nds_y, tostring(state.in_sub), tostring(state.hovered_id)))
        imgui.text(string.format("Mouse Down L:%s R:%s M:%s | HidMask:%d Src:%s",
            tostring(state.curr_down_l), tostring(state.curr_down_r), tostring(state.curr_down_m),
            state.last_hid_mask, state.last_ace_src))
        imgui.text(string.format("Clicks L:%d R:%d M:%d | Injected:%d | PadHook Trg:%d On:%d",
            state.click_count_l, state.click_count_r, state.click_count_m,
            state.injected_count, state.pad_read_trg_hits, state.pad_read_on_hits))

        if state.sub_rect then
            imgui.text(string.format("SubRect WinPx: x=%.1f y=%.1f w=%.1f h=%.1f",
                state.sub_rect.x, state.sub_rect.y, state.sub_rect.w, state.sub_rect.h))
        end
        imgui.text("PanelSub Vis=" .. tostring(state.debug_info.panel_vis)
            .. " Pos=" .. tostring(state.debug_info.panel_pos)
            .. " Scale=" .. tostring(state.debug_info.panel_scl))
        imgui.text("TexSub GPos=" .. tostring(state.debug_info.tex_gpos)
            .. " Size=" .. tostring(state.debug_info.tex_size))

        imgui.tree_pop()
    end
end)
