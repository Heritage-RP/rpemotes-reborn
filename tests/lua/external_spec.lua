-- Fork checks (PRODUCTION-SERVER#998): what another resource's emote menu uses, client/External.lua.
-- Run from the resource folder:
--   docker run --rm -v "$PWD":/w -w /w nickblah/lua:5.4 lua tests/lua/external_spec.lua

local failures = 0
local function check(name, cond)
    if cond then io.write('ok   ', name, '\n') else failures = failures + 1; io.write('FAIL ', name, '\n') end
end

local exported, convars, calls = {}, {}, {}
local saved = { rpemotes_bind_2 = 'dance' }

CreateExport = function(name, func) exported[name] = func end
GetConvarInt = function(name, default) return convars[name] or default end
GetResourceKvpString = function(key) return saved[key] end
GetKeyForCommand = function(command) return 'KEY_' .. command end
RouteEmoteToFunction = function(...) calls[#calls + 1] = { 'route', ... } end
EmoteBindStart = function(args) calls[#calls + 1] = { 'bind', table.unpack(args) } end
DeleteEmoteBind = function(args) calls[#calls + 1] = { 'unbind', table.unpack(args) } end
json = { decode = function(name) return { emoteName = name, emoteType = 'Dances', label = 'Dance' } end }
Config = { Keybinding = true, KeybindKeys = { 'A', 'B' }, keybindKVP = 'rpemotes' }
EmoteType = { SHARED = 'Shared', EXPRESSIONS = 'Expressions', WALKS = 'Walks', EMOJI = 'Emojis' }

dofile('client/External.lua')

check('the menu of this resource by default', not UsesExternalMenu())
convars['rpemotes:externalMenu'] = 1
check('another menu with the convar', UsesExternalMenu())

do
    local entries, code = exported.GetEmoteCatalog()
    check('no catalogue before the list is converted', entries == nil and code == 'catalog_not_ready')
    check('nothing is played either', exported.Execute('sit', 'Emotes') == false and #calls == 0)
end

CONVERTED = true
EmoteData = { sit = { 'dict', 'anim', 'Sit', dict = 'dict', anim = 'anim', label = 'Sit', emoteType = 'Emotes' } }
SharedEmoteData = { hug = { label = 'Hug' } }
ExpressionData = { Happy = { anim = 'mood', label = 'Happy' } }
WalkData = { Drunk = { anim = 'move', label = 'Drunk' } }
EmojiData = { smile = ':)' }

do
    local byName = {}
    local entries = exported.GetEmoteCatalog()
    for _, entry in ipairs(entries) do byName[entry.name] = entry end
    check('every kind is listed', #entries == 5)
    check('named fields only', byName.sit.label == 'Sit' and byName.sit[1] == nil and byName.sit.emoteType == 'Emotes')
    check('a type for each', byName.hug.emoteType == 'Shared' and byName.Happy.emoteType == 'Expressions'
        and byName.Drunk.emoteType == 'Walks' and byName.smile.emoteType == 'Emojis')
    check('the list is built once', exported.GetEmoteCatalog() == entries)
end

check('an emote goes through the router', exported.Execute('sit', 'Emotes', 2) and calls[1][2] == 'sit' and calls[1][4] == 2)
check('names only', exported.Execute(nil, 'Emotes') == false and exported.Execute('sit') == false)

do
    local binds = exported.GetEmoteBinds()
    check('every key, with its emote', #binds == 2 and binds[1].emoteName == nil and binds[2].emoteName == 'dance'
        and binds[2].key == 'KEY_emoteSelect2')
    check('an emote on a key', exported.SetEmoteBind(1, 'sit', 'Emotes', 'Sit')
        and calls[2][1] == 'bind' and calls[2][2] == 1 and calls[2][3] == 'sit' and calls[2][5] == 'Emotes')
    check('a key freed', exported.SetEmoteBind(1) and calls[3][1] == 'unbind')
    check('no key out of the list', exported.SetEmoteBind(3, 'sit', 'Emotes') == false and #calls == 3)
end

-- emojis turned off by the convar (PRODUCTION-SERVER#1028)
do
    Config.EmojiMenuEnabled = false
    dofile('client/External.lua')
    local entries, emojis = exported.GetEmoteCatalog(), 0
    for _, entry in ipairs(entries) do
        if entry.emoteType == 'Emojis' then emojis = emojis + 1 end
    end
    check('no emoji in the catalogue when they are off', #entries == 4 and emojis == 0)
    Config.EmojiMenuEnabled = nil

    local file = assert(io.open('config.lua', 'r'))
    check('the convar turns them off', file:read('a'):find("EmojiMenuEnabled = GetConvarInt('rpemotes:emojis', 1) == 1", 1, true) ~= nil)
    file:close()
    file = assert(io.open('server/emojis.lua', 'r'))
    check('the server shows none either', file:read('a'):find('if not Config.EmojiMenuEnabled then return end', 1, true) ~= nil)
    file:close()
end

-- the two places of client/EmoteMenu.lua, and the file in the manifest
do
    local file = assert(io.open('client/EmoteMenu.lua', 'r'))
    local source = file:read('a')
    file:close()
    local _, uses = source:gsub('UsesExternalMenu%(%)', '')
    check('the menu is neither built nor opened', uses == 2
        and source:find("TriggerEvent('rpemotes:client:openExternalMenu')", 1, true) ~= nil)
    file = assert(io.open('fxmanifest.lua', 'r'))
    check('the manifest loads the file', file:read('a'):find("'client/External.lua'", 1, true) ~= nil)
    file:close()
end

if failures > 0 then os.exit(1) end
