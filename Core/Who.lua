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

---@param level number
---@param area string?
---@return string
local function Place(level, area)
    local text = L.LEVEL:format(level)
    return area and area ~= "" and text .. ", " .. area or text
end

---@param tag string
---@return string
local function FriendStatus(tag)
    local friend = Addon.Friend(tag)
    local game = friend and friend.gameAccountInfo
    if not game then return "" end
    if not game.isOnline then return L.OFFLINE end
    if not game.characterName then return game.richPresence or "" end
    return game.characterName .. ", " .. Place(game.characterLevel or 0, game.areaName):gsub("^%u", string.lower)
end

---Level and place of who a conversation is with, or that they are offline; empty when the game does not know.
---@param key string
---@return string
function Addon:Status(key)
    local tag = self.FriendTag(key)
    if tag then return FriendStatus(tag) end
    local friend = C_FriendList.GetFriendInfo(key)
    if friend then return friend.connected and Place(friend.level, friend.area) or L.OFFLINE end
    for index = 1, (GetNumGuildMembers()) do
        local name, _, _, level, _, zone, _, _, online = GetGuildRosterInfo(index)
        if name and Ambiguate(name, "none") == key then return online and Place(level, zone) or L.OFFLINE end
    end
    return UnitExists(key) and Place(UnitLevel(key)) or ""
end
