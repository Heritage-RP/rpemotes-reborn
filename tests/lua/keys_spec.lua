-- Fork checks (PRODUCTION-SERVER#1030): the cancel key gets the player up from crawling and crouching, and pointing
-- has a key mapping of its own, on the key of the config.
-- Run from the resource folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/keys_spec.lua

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local commands, mappings, threads, anims, cancels = {}, {}, {}, {}, 0
local resets = 0

local function noop() end
RegisterCommand = function(name, func) commands[name] = func end
RegisterKeyMapping = function(name, _, _, key) mappings[name] = key end
Translate = function(key) return key end
TriggerEvent = noop
local exports = {}
CreateExport = function(name, func) exports[name] = func end
Wait = noop
CreateThread = function(func) threads[#threads + 1] = func end
local function runThreads()
    local pending = threads
    threads = {}
    for _, func in ipairs(pending) do func() end
end

LocalPlayer = { state = { canEmote = true } }
IsInAnimation = false
InHandsup = false
Pointing = false
PlayerPedId = function() return 1 end
PlayerId = function() return 0 end
IsPauseMenuActive = function() return false end
IsNuiFocused = function() return false end
CanPlayerCrouchCrawl = function() return true end
IsEntityInWater = function() return false end
IsPedHuman = function() return true end
IsInActionWithErrorMessage = function() return false end
IsPedRunning = function() return false end
IsPedSprinting = function() return false end
GetPedStealthMovement = function() return 0 end
GetEntityCoords = function() return { x = 0, y = 0, z = 0 } end
GetEntityHeading = function() return 0.0 end
GetControlInstructionalButton = function(_, control) return 'key' .. tostring(control) end
GetFollowPedCamViewMode = function() return 1 end
GetResourceKvpString = function() return nil end
PlayAnimOnce = function(_, dict) anims[#anims + 1] = dict end
ResetPedMovementClipset = function() resets = resets + 1 end
for _, name in ipairs({ 'SetPedConfigFlag', 'LoadAnim', 'TaskPlayAnimAdvanced', 'RemoveAnimDict', 'RemoveAnimSet',
    'RequestWalking', 'SetPedStealthMovement', 'SetFollowPedCamViewMode', 'SetPedMovementClipset', 'SetPedStrafeClipset',
    'ResetPedStrafeClipset', 'ResetPedWeaponMovementClipset', 'SetPedMaxMoveBlendRatio', 'SetPedCanPlayAmbientAnims',
    'DebugPrint' }) do
    _G[name] = noop
end
EmoteCancel = function() cancels = cancels + 1 end

Config = {
    CrouchEnabled = true, CrouchKeybindEnabled = true, CrouchKeybind = 'LCONTROL',
    CrawlEnabled = true, CrawlKeybindEnabled = true, CrawlKeybind = 'RCONTROL',
    EnableCancelKeybind = true, CancelEmoteKey = 'X', MenuKeybindEnabled = false, Keybinding = false,
    PointingEnabled = true, PointingKeybindEnabled = true, PointingKeybind = 'Y', PointingInCar = false,
}

-- CfxLua: `name` is a compile-time hash, which plain Lua does not parse.
local function dofileCfx(path)
    local file = assert(io.open(path, 'r'))
    local source = file:read('a'):gsub('`[^`]*`', '0')
    file:close()
    assert(load(source, '@' .. path))()
end

dofileCfx('client/Crouch.lua')
dofile('client/Keybinds.lua')

-- Crawl (right Ctrl), then X.
commands['+crawl']()
check('the crawl key lays the player prone', IsProne == true)
commands.emotecancel()
check('X gets the player up from crawling', IsProne == false)
check('X still cancels the emote', cancels == 1)
anims = {}
runThreads()
check('the crawl ends with the getting-up animation', anims[1] == 'get_up@directional@transition@prone_to_knees@crawl')

-- Crouch (left Ctrl), then X.
threads = {}
commands['+crouch']()
check('the crouch key crouches', exports.IsPlayerCrouched() == true)
commands.emotecancel()
check('X stops the crouch', exports.IsPlayerCrouched() == false)
resets = 0
runThreads()
check('X gets the player up from crouching (the walk is reset)', resets == 1)
check('nothing left to stop afterwards', StopCrouchAndProne() == false)

-- Pointing: a key mapping of its own, so a player who kept B for the old `pointing` mapping gets the new default.
dofile('client/Pointing.lua')
check('pointing has its key mapping on +pointing, at the key of the config', mappings['+pointing'] == 'Y')
check('the old pointing mapping is gone', mappings.pointing == nil)
check('/pointing still works from the chat', commands.pointing ~= nil and commands['+pointing'] ~= nil)
local file = assert(io.open('config.lua', 'r'))
check('the config points on Y, not on B (the portable device)', file:read('a'):find("PointingKeybind = 'Y'", 1, true) ~= nil)
file:close()
check('the cancel key is X', mappings.emotecancel == 'X')

os.exit(failures == 0 and 0 or 1)
