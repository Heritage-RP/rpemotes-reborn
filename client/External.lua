-- What another resource needs to bring its own emote menu (fork patch, Heritage-RP/PRODUCTION-SERVER#998).
--
-- `setr rpemotes:externalMenu 1`: the menu of this resource is neither built nor opened. Its key and its commands
-- (/emotemenu, /emoteui) stay and fire the local event `rpemotes:client:openExternalMenu` instead, so the players keep
-- the key they chose. 0 by default: the menu of this resource, as upstream.
--
-- `GetEmoteCatalog` and `Execute` are upstream's (commit 556d98f, after 2.0.2), same names and shapes: an update of this fork
-- brings them in client/EmoteMenu.lua and client/Utils.lua, and drops them from this file.

---@return boolean
function UsesExternalMenu()
    return GetConvarInt('rpemotes:externalMenu', 0) == 1
end

local catalogCache = nil

---Every emote (emotes, shared, expressions, walks, emojis) in one list, with the field names of this resource. No
---emoji when `Config.EmojiMenuEnabled` is false (convar `rpemotes:emojis`).
---@return table|nil entries nil until the list is converted
---@return string|nil errorCode 'catalog_not_ready'
CreateExport('GetEmoteCatalog', function()
    if not CONVERTED or not EmojiData then
        return nil, 'catalog_not_ready'
    end

    if catalogCache then return catalogCache end

    local entries = {}
    local function push(name, data, emoteType)
        local entry = { name = name, emoteType = data.emoteType or emoteType }
        for k, v in pairs(data) do
            if type(k) ~= 'number' then entry[k] = v end
        end
        entries[#entries + 1] = entry
    end

    for name, data in pairs(EmoteData) do push(name, data) end
    for name, data in pairs(SharedEmoteData) do push(name, data, EmoteType.SHARED) end
    for name, data in pairs(ExpressionData) do push(name, data, EmoteType.EXPRESSIONS) end
    for name, data in pairs(WalkData) do push(name, data, EmoteType.WALKS) end
    for name, glyph in pairs(Config.EmojiMenuEnabled ~= false and EmojiData or {}) do
        entries[#entries + 1] = { name = name, emoteType = EmoteType.EMOJI, emoji = glyph }
    end

    catalogCache = entries
    return catalogCache
end)

---Plays an emote of any type, with the checks and messages of this resource.
---@param emoteName string
---@param emoteType EmoteType
---@param textureVariation? integer
---@return boolean
CreateExport('Execute', function(emoteName, emoteType, textureVariation)
    if not CONVERTED or type(emoteName) ~= 'string' or type(emoteType) ~= 'string' then
        return false
    end

    RouteEmoteToFunction(emoteName, emoteType, textureVariation)
    return true
end)

---The emote keys of the player, in order: their key's label and the emote they play, if any.
---@return { slot: integer, key: string, emoteName?: string, emoteType?: EmoteType, label?: string }[]
CreateExport('GetEmoteBinds', function()
    local binds = {}
    if not Config.Keybinding then return binds end

    for slot = 1, #Config.KeybindKeys do
        local bind = { slot = slot, key = GetKeyForCommand('emoteSelect' .. slot) }
        local saved = GetResourceKvpString(string.format('%s_bind_%s', Config.keybindKVP, slot))
        local emote = saved and saved ~= '' and json.decode(saved)
        if emote then
            bind.emoteName, bind.emoteType, bind.label = emote.emoteName, emote.emoteType, emote.label
        end
        binds[slot] = bind
    end

    return binds
end)

---Puts an emote on one of the emote keys of the player, or frees the key (no emote name).
---@param slot integer
---@param emoteName? string
---@param emoteType? EmoteType
---@param label? string
---@return boolean
CreateExport('SetEmoteBind', function(slot, emoteName, emoteType, label)
    if not Config.Keybinding or not Config.KeybindKeys[slot] then return false end

    if emoteName then
        EmoteBindStart({ slot, emoteName, label or emoteName, emoteType })
    else
        DeleteEmoteBind({ slot })
    end

    return true
end)
