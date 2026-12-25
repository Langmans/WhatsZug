local _, ns = ...

-- What the game knows of who a conversation is with: a friend, a guildmate, somebody in the group.

---@type Addon
local Addon = ns
local L = Addon.L

---A Battle.net friend as the game has them now.
---@param tag string BattleTag
---@return BNetAccountInfo?
function Addon.Friend(tag)
    for index = 1, (BNGetNumFriends()) do
        local info = C_BattleNet.GetFriendAccountInfo(index)
        if info and info.battleTag == tag then return info end
    end
end

---The game a Battle.net friend plays this character in.
---@param key string
---@return BNetGameAccountInfo?
local function GameOf(key)
    for index = 1, (BNGetNumFriends()) do
        local info = C_BattleNet.GetFriendAccountInfo(index)
        local game = info and info.gameAccountInfo
        if game and game.characterName and Addon.CharacterKey(game.characterName) == key then return game end
    end
end

---@param level number
---@param area string?
---@return string
local function Place(level, area)
    local text = L.LEVEL:format(level)
    return area and area ~= "" and text .. ", " .. area or text
end

---@param tag string
---@return string
---@return number? level
local function FriendStatus(tag)
    local friend = Addon.Friend(tag)
    local game = friend and friend.gameAccountInfo
    if not game then return "" end
    if not game.isOnline then return L.OFFLINE end
    if not game.characterName then return game.richPresence or "" end
    local place = Place(game.characterLevel or 0, game.areaName):gsub("^%u", string.lower)
    return game.characterName .. ", " .. place, game.characterLevel
end

---The unit a character is now, while they are in the group or in sight.
---@param key string
---@return string?
local function UnitOf(key)
    local talk = Addon:Talk(key)
    return talk and talk.guid and UnitTokenFromGUID(talk.guid) or UnitExists(key) and key or nil
end

---Level and place of who a conversation is with, or that they are offline; empty when the game does not know.
---@param key string
---@return string
---@return number? level
function Addon:Status(key)
    local tag = self.FriendTag(key)
    if tag then return FriendStatus(tag) end
    local game = GameOf(key)
    if game then return Place(game.characterLevel or 0, game.areaName), game.characterLevel end
    local friend = C_FriendList.GetFriendInfo(key)
    if friend then
        if friend.connected then return Place(friend.level, friend.area), friend.level end
        return L.OFFLINE
    end
    for index = 1, (GetNumGuildMembers()) do
        local name, _, _, level, _, zone, _, _, online = GetGuildRosterInfo(index)
        if name and self.CharacterKey(name) == key then return online and Place(level, zone) or L.OFFLINE, level end
    end
    local unit = UnitOf(key)
    local level = unit and UnitLevel(unit)
    -- Below nothing: too high above the player for the game to say.
    if not level or self.IsSecret(level) or level <= 0 then return "" end
    return Place(level), level
end

---Everybody whose name the game or the window knows: who was spoken to, friends and guildmates.
---@param visit fun(name: string)
local function EachKnown(visit)
    for name in pairs(Addon.db.char.talks) do
        visit(name)
    end
    for index = 1, (BNGetNumFriends()) do
        local info = C_BattleNet.GetFriendAccountInfo(index)
        local game = info and info.gameAccountInfo
        if game and game.characterName then visit(game.characterName) end
    end
    for index = 1, (C_FriendList.GetNumFriends()) do
        local friend = C_FriendList.GetFriendInfoByIndex(index)
        if friend and friend.name then visit(friend.name) end
    end
    for index = 1, (GetNumGuildMembers()) do
        local name = GetGuildRosterInfo(index)
        if name then visit(name) end
    end
end

---The one known character with this first name; nil when there is none, or more than one.
---@param first string
---@return string?
function Addon.WholeName(first)
    local start = first:lower() .. " "
    ---@type string?
    local found
    local several = false
    EachKnown(function(name)
        name = Addon.CharacterKey(name)
        if name:sub(1, #start):lower() ~= start or name == found then return end
        several = found ~= nil or several
        found = name
    end)
    return not several and found or nil
end
