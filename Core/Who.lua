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

---What a Battle.net friend is on now.
---@param tag string BattleTag
---@return string program WoW, App; empty when the game does not know
---@return boolean online
function Addon.FriendProgram(tag)
    local friend = Addon.Friend(tag)
    local game = friend and friend.gameAccountInfo
    if not game then return "", false end
    return game.clientProgram or "", game.isOnline == true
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

---The name of who a conversation is with, for the window. The real name of a Battle.net friend is the game's to show:
---what it gives is a mark that only its texts turn into the name, and no more than for this session.
---@param key string
---@param talk AddonTalk
---@return string
function Addon:ShownName(key, talk)
    local tag = self.db.profile.realNames and self.FriendTag(key)
    local friend = tag and self.Friend(tag)
    local isReal = friend and friend.friendLevel == Enum.BattleNetFriendLevel.RealID
    return friend and isReal and friend.accountName or talk.name
end

---Everybody the game or the window knows: who was spoken to, friends and guildmates.
---@param visit fun(name: string, key: string?) the key when that is not the character's
local function EachKnown(visit)
    for name in pairs(Addon.db.char.talks) do
        visit(name)
    end
    for index = 1, (BNGetNumFriends()) do
        local info = C_BattleNet.GetFriendAccountInfo(index)
        local game = info and info.gameAccountInfo
        if game and game.characterName then visit(game.characterName) end
        local tag = info and info.battleTag
        if tag and tag ~= "" then visit(tag, Addon.FriendKey(tag)) end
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

---The conversation of the one known character with this first name, or Battle.net friend with this BattleTag, with
---or without its number; nil when there is none, or more than one.
---@param typed string
---@return string?
function Addon.FindKey(typed)
    typed = typed:lower()
    ---@type string?
    local found
    local several = false
    EachKnown(function(name, key)
        key = key or Addon.CharacterKey(name)
        name = name:lower()
        local fits = name == typed or name:match("^[^ #-]+") == typed
        if not fits or key == found then return end
        several = found ~= nil or several
        found = key
    end)
    return not several and found or nil
end
