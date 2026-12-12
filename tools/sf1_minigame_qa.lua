-- Optional developer tool. Copy into reframework/autorun only for SF1 testing.
-- The game can autosave the resulting story state. Start from a backed-up save.
local presets = {
    {
        name = "Taurus / Rodeo", stage = 0x80, sce = 4,
        -- St8000MissWarpTbl[0], facing the first pad on route A.
        x = -174, y = -138, z = 0, dir = 1,
        on = {560, 712}, off = {512, 704, 705, 706, 707},
        manager = "S_cRodioMiniGame", work = "mParam",
        fields = {"mWorkId", "mStatus", "mTouchNum", "mTouchTotal"},
    },
    {
        name = "Cygnus / Duck Drop", stage = 0x81, sce = 18,
        -- st8100RocketPosTbl[0] and st8100RocketParam[0..1].
        x = 279, y = -348, z = 0, dir = 1,
        on = {806, 880, 884, 885}, off = {768, 881},
        manager = "S_cAhiruOtosiGame", fields = {"mGameId", "mRno0", "mpUpRocket"},
    },
    {
        name = "Lyra / Music", stage = 0x90, sce = 36,
        -- music_game_start_tbl[0]. St9000sce checks event 16 and flags 1057/1124.
        x = -252, y = 498, z = 192, dir = 4,
        on = {1057}, off = {1024, 1120, 1121, 1122, 1123, 1124},
        manager = "S_cMusicGame", work = "mGameCtrlWork",
        fields = {"mLevel", "mNum", "mPoint", "mFailCnt"},
    },
    {
        name = "Gemini / Radar", stage = 0x84, sce = 0x51,
        -- First rescue target in st8400_digs_list.
        x = -96, y = -180, z = 0, dir = 1,
        on = {1846, 1847, 1964}, off = {1792, 1848, 1849, 1850, 1936, 1937, 1968},
        item = 43, -- ITEM_ID_RESCUE_SONAR
        manager = "S_cRescueDenpaGame", work = "mParam",
        fields = {"mRno0", "mRno1", "mFlushType", "mDigsFlg"},
    },
    {
        name = "Final / Stars", stage = 0x85, sce = 0x61,
        x = 386, y = -170, z = 0, dir = 1,
        on = {2096, 2098}, off = {2048, 2100, 2208},
    },
}

local game_type = sdk.find_type_definition("app.Launcher"):get_method("getGameType")
local rr12 = sdk.find_type_definition("app.GA"):get_method("get_RR12GSYS")
local sub = sdk.find_type_definition("app.rr1.Subroutine")
local get_layer = sub:get_method("GetPlayerScrAtType")
local set_layer = sub:get_method("SetPlayerScrAtType")
local get_char = sub:get_method("GetPlayerCharId")
local set_char = sub:get_method("SetPlayerCharId")
local pending, active, last_sample
local status = "Load SF1 and stand still in the field."
local function report(message)
    status = message
    log.info("[SF1QA] " .. message)
end

local function field()
    if game_type:call(nil) ~= 1 then return nil end
    local sys = rr12:call(nil)
    if not sys or not sys:call("get_SystemReady") then return nil end
    local game = sys:get_field("S_cGame")
    if not game or game:get_field("mRno0") ~= 3 or game:get_field("mRno1") ~= 14 then return nil end
    local script = sys:get_field("Ex_cScript")
    if not script or script:call("checkEventExec") then return nil end
    local save = sys:get_field("Ex_SAVE_DATA_RR1")
    local work = save and save:get_field("GameWork")
    local scenario = sys:get_field("S_cScenario")
    if work and scenario then return sys, game, work, scenario end
end

local function make_warp(p, work)
    -- Entering a different map walks 30 units forward. Keep the
    -- northeast-facing spawns aligned with the targets.
    local new_map = work:get_field("StageNo") ~= p.stage or work:get_field("AreaNo") ~= 0
    local walk_x = new_map and p.dir == 1 and 30 or 0
    local warp = sdk.create_instance("app.WARP_WORK"):add_ref()
    warp:set_field("StageNo", p.stage)
    warp:set_field("AreaNo", 0)
    warp:set_field("Type", 0)
    warp:set_field("PlAng", p.dir)
    warp:set_field("PosX", p.x - walk_x)
    warp:set_field("PosY", p.y)
    warp:set_field("PosZ", p.z)
    local list = sdk.create_managed_array("app.WARP_WORK", 1):add_ref()
    list[0] = warp
    assert(list[0] and list[0]:get_field("StageNo") == p.stage, "Warp table unavailable")
    return list
end

local function set_flag(scenario, id, value)
    scenario:call(value and "setFlagOn(System.UInt16)" or "setFlagOff(System.UInt16)", id)
end

local music, stars = presets[3], presets[5]
local function at_start(work, p)
    return work:get_field("StageNo") == p.stage and work:get_field("AreaNo") == 0
        and work:get_field("SceNo") == p.sce
end

local function enter(p)
    local sys, game, work, scenario = field()
    if not sys then return report("Canceled. Return to the SF1 field.") end
    if p.start then
        if not at_start(work, p.start) then return report("Return to " .. p.start.name .. " first.") end
        if p.start == stars then
            set_flag(scenario, 2208, true) -- St8500sce consumes this and calls execStarGame.
        else
            sys:get_field(music.manager):call("setMusicGameScript", 0)
        end
        active, last_sample = p.start, nil
        return report("Requested " .. p.name)
    end
    local list = make_warp(p, work)
    local old_char = get_char:call(nil)
    local old_layer = get_layer:call(nil)
    local old_sce, old_flags = work:get_field("SceNo"), {}
    local function apply(flags, value)
        for _, id in ipairs(flags) do
            old_flags[id] = scenario:call("testFlag(System.UInt16)", id)
            set_flag(scenario, id, value)
            assert(scenario:call("testFlag(System.UInt16)", id) == value, "Flag write failed: " .. id)
        end
    end
    local ok, err = pcall(function()
        apply(p.off, false)
        apply(p.on, true)
        apply({3336, 3354}, true) -- SYS_WAVE_DISP_ON_FLAG, SYS_ONAIR_FLAG
        work:set_field("SceNo", p.sce)
        set_char:call(nil, 50) -- CHAR_ID_MAN_ROCKMAN
        set_layer:call(nil, p == music and 1 or 0)
        if p.item then
            local items = sdk.find_type_definition("app.Subroutine")
            if items:get_method("getItemNum"):call(nil, p.item) == 0 then
                items:get_method("getItem(System.Byte)"):call(nil, p.item)
            end
        end
        game:call("setDoorWarp", list, 0, 0)
        assert(game:call("checkStatusDoorEnter"), "Game declined warp")
    end)
    if not ok then
        set_char:call(nil, old_char)
        set_layer:call(nil, old_layer)
        work:set_field("SceNo", old_sce)
        for id, value in pairs(old_flags) do set_flag(scenario, id, value) end
        error(err)
    end
    active, last_sample = p, nil
    report("Requested " .. p.name)
end

local function observe(p)
    if game_type:call(nil) ~= 1 then active = nil return end
    local sys = rr12:call(nil)
    if not sys or not sys:call("get_SystemReady") then active = nil return end
    local save = sys:get_field("Ex_SAVE_DATA_RR1")
    local work = save and save:get_field("GameWork")
    if not work then return end
    local sample = string.format("%02X%02X sce=%d", work:get_field("StageNo"),
        work:get_field("AreaNo"), work:get_field("SceNo"))
    if p.manager and work:get_field("StageNo") == p.stage then
        local obj = sys:get_field(p.manager)
        if obj and p.work then obj = obj:get_field(p.work) end
        if obj then
            for _, key in ipairs(p.fields) do
                local v = obj:get_field(key)
                if key == "mpUpRocket" then v = v ~= nil end
                sample = sample .. "  " .. key .. "=" .. tostring(v)
            end
        end
    end
    if sample ~= last_sample then
        report(sample)
        last_sample = sample
    end
    draw.text("SF1 QA  " .. sample, 12, 64, 0xFF00FFFF)
end

re.on_frame(function()
    if pending and not reframework:is_drawing_ui() then
        local p = pending
        pending = nil
        local ok, err = pcall(enter, p)
        if not ok then report(tostring(err)) end
    elseif active then
        local ok, err = pcall(observe, active)
        if not ok then active = nil report(tostring(err)) end
    end
end)

re.on_draw_ui(function()
    if not imgui.tree_node("SF1 Minigame QA") then return end
    imgui.text("Changes story progress. The game can autosave!")
    local ok, sys, game, work = pcall(field)
    if pending then
        imgui.text("Close REFramework to run " .. pending.name)
        if imgui.button("Cancel request") then pending = nil end
    elseif ok and sys then
        imgui.text(string.format("Map %02X%02X / scenario %d", work:get_field("StageNo"),
            work:get_field("AreaNo"), work:get_field("SceNo")))
        for _, p in ipairs(presets) do
            if imgui.button(p.name) then pending = p end
        end
        if at_start(work, music) and imgui.button("Start Music") then
            pending = {name = "Music", start = music}
        elseif at_start(work, stars) and imgui.button("Start Stars") then
            pending = {name = "Stars", start = stars}
        end
    else
        imgui.text(ok and "Waiting for SF1 free movement." or tostring(sys))
    end
    if active and imgui.button("Stop monitoring") then active = nil end
    imgui.text(status)
    imgui.tree_pop()
end)
log.info("[SF1QA] loaded")
