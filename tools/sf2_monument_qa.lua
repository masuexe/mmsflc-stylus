-- Optional test launcher. Use a backed-up save, since the game can autosave.
-- Open the native puzzle directly, without writing map or story flags.
local game_type = sdk.find_type_definition("app.Launcher"):get_method("getGameType")
local rr12 = sdk.find_type_definition("app.GA"):get_method("get_RR12GSYS")
local DENPA_ST9500, FIRE = 5, 1
local pending, status

local function field()
    if game_type:call(nil) ~= 2 then return end
    local sys = rr12:call(nil)
    if not sys or not sys:call("get_SystemReady") then return end
    local game = sys:get_field("S_cGame")
    local script = sys:get_field("Ex_cScript")
    if game and game:get_field("mRno0") == 3 and game:get_field("mRno1") == 14
        and script and script:call("checkEventExec") == false then
        return game
    end
end

local function start(kind)
    local game = field()
    if not game then return "Canceled. Return to SF2 free movement." end
    game:call("enterErandGameScrnSub", kind)
end

re.on_frame(function()
    if not pending or reframework:is_drawing_ui() then return end
    local kind = pending
    pending = nil
    local ok, result = pcall(start, kind)
    status = result and tostring(result) or nil
    if not ok then log.error("[SF2QA] " .. tostring(result)) end
end)

re.on_draw_ui(function()
    if not imgui.tree_node("SF2 Monument QA") then return end
    imgui.text("Use a backed-up save. The game can autosave.")
    imgui.text("Black screen after Fire? Open Denpa and cancel.")
    local ok, game = pcall(field)
    if pending then
        imgui.text("Close REFramework to start the puzzle.")
        if imgui.button("Cancel request") then pending = nil end
    elseif ok and game then
        if imgui.button("Denpa / Four grids") then pending = DENPA_ST9500 end
        if imgui.button("Fire / Timed grid") then pending = FIRE end
    else
        imgui.text(ok and "Waiting for SF2 free movement." or tostring(game))
    end
    if status then imgui.text(status) end
    imgui.tree_pop()
end)
log.info("[SF2QA] loaded")
