-- Fork checks (PRODUCTION-SERVER#1016): /mood and the expression kept from one session to the next.
-- Run from the resource folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/expressions_spec.lua

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local commands, handlers, kvp, said = {}, {}, {}, nil
local face

PlayerPedId = function() return 1 end
SetFacialIdleAnimOverride = function(_, anim) face = anim end
ClearFacialIdleAnimOverride = function() face = nil end
SetResourceKvp = function(key, value) kvp[key] = value end
GetResourceKvpString = function(key) return kvp[key] end
DeleteResourceKvp = function(key) kvp[key] = nil end
RegisterCommand = function(name, func) commands[name] = func end
TriggerEvent = function() end
AddEventHandler = function(name, func) handlers[name] = func end
RegisterNetEvent = AddEventHandler
CreateExport = function() end
Wait = function() end
CreateThread = function(func) func() end
GetCurrentResourceName = function() return 'rpemotes-reborn' end
EmoteChatMessage = function(message) said = message end
HasEmotePermission = function() return true end
FirstToUpper = function(str) return (str:gsub('^%l', string.upper)) end
EmoteType = { EXPRESSIONS = 'Expressions' }
Config = { ExpressionsEnabled = true, PersistentExpression = true }
ExpressionData = { Angry = { anim = 'mood_angry_1' } }

dofile('client/Expressions.lua')

commands.mood(0, { 'angry' })
check('/mood sets the expression', face == 'mood_angry_1')

face = nil
handlers.playerSpawned()
check('it comes back at spawn', face == 'mood_angry_1')

commands.mood(0, { 'reset' })
check('/mood reset clears it', face == nil and kvp.expression == nil)

check('/mood alone does not break', pcall(commands.mood, 0, {}) and said ~= nil)

os.exit(failures == 0 and 0 or 1)
