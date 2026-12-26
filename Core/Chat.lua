local _, ns = ...

-- Whispers in and out. Each one passes the chat's message filters before the chat frames show it: one of
-- those is ours, which keeps it, and holds it back from the chat frames if the player wants. During boss
-- fights and the like the game hides chat from addons; what is hidden goes to the chat frames as ever.

---@type Addon
local Addon = ns
local L = Addon.L
local kinds = Addon.kinds

local WHISPER, BN_WHISPER = "WHISPER", "BN_WHISPER"
-- What each event brings, and as what /r answers it.
---@type table<string, { kind: AddonLineKind, tell: string }>
local WHISPERS = {
    CHAT_MSG_WHISPER = { kind = kinds.received, tell = WHISPER },
    CHAT_MSG_WHISPER_INFORM = { kind = kinds.sent, tell = WHISPER },
    CHAT_MSG_BN_WHISPER = { kind = kinds.received, tell = BN_WHISPER },
    CHAT_MSG_BN_WHISPER_INFORM = { kind = kinds.sent, tell = BN_WHISPER },
}

-- The last whisper heard, by the chat's line number, and whether it was kept: the filter gets it once per
-- chat frame, and the event brings it too.
---@type number?, boolean
local heard, kept
-- Our own filter lets everything pass while the others' are asked.
local asking = false
-- Who was whispered last from the window: the game's "no such player" names nobody else.
---@type string?
local lastSent

---Whether the game hides a value from addons.
---@param value string|number|boolean|nil
---@return boolean
function Addon.IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end
local IsSecret = Addon.IsSecret

---Whether the player is away (/afk): nothing is read then.
---@return boolean
function Addon.IsAway()
    local away = UnitIsAFK("player")
    return not IsSecret(away) and away
end

---Whether the player wants no disturbance (/dnd).
---@return boolean
function Addon.IsBusy()
    local busy = UnitIsDND("player")
    return not IsSecret(busy) and busy
end

---A character's first and last name, which nobody else in the region has: "Bo Lee". The game may put a realm
---behind it, "Bo Lee-Realm", and takes "Bo-Lee" for the same person.
---@param name string
---@return string
function Addon.CharacterKey(name)
    return name:match("^%S+ [^-]+") or (name:gsub("%-", " ", 1))
end

---The conversation a whisper belongs to; nil for a Battle.net friend the game does not know.
---@param sender string
---@param bnetID number?
---@return string?
function Addon.KeyOf(sender, bnetID)
    if IsSecret(sender) then return end
    if not bnetID or bnetID == 0 then return Addon.CharacterKey(sender) end
    local info = C_BattleNet.GetAccountInfoByID(bnetID)
    if not info then return end
    -- A friend by character: Battle.net brings their whispers too, but they are only known by that name.
    if info.friendLevel == Enum.BattleNetFriendLevel.Title then
        local name = info.gameAccountInfo.characterName
        return name and Addon.CharacterKey(name)
    end
    return info.battleTag and info.battleTag ~= "" and Addon.FriendKey(info.battleTag) or nil
end

---A whisper as the chat would show it, after every other addon's filter: links to click, smileys, raid
---icons. Nil when one of them drops it.
---@param event string
---@param ... string|number|boolean|nil the event's payload
---@return string?
local function AsShown(event, ...)
    asking = true
    ---@type boolean, string
    local dropped, shown = ChatFrameUtil.ProcessMessageEventFilters(DEFAULT_CHAT_FRAME, event, ...)
    asking = false
    if dropped then return end
    return C_ChatInfo.ReplaceIconAndGroupExpressions(shown, false, true)
end

---Keeps a whisper.
---@param event string
---@param ... string|number|boolean|nil the event's payload
---@return boolean kept
local function Keep(event, ...)
    if select(6, ...) == "GM" then return false end
    local text = (...) --[[@as string]]
    local sender = select(2, ...) --[[@as string]]
    local guid = select(12, ...) --[[@as string?]]
    local bnetID = select(13, ...) --[[@as number?]]
    local key = Addon.KeyOf(sender, bnetID)
    local shown = key and AsShown(event, ...)
    if not key or not shown then return false end
    local whisper = WHISPERS[event]
    local sent = whisper.kind == kinds.sent
    local automatic
    if sent then
        automatic = not Addon.WasTyped(key)
    else
        automatic = Addon.IsAutomatic(text)
    end
    local talk, line = Addon:AddLine(key, whisper.kind, text, shown, automatic)
    if not guid or guid == "" then
        -- Battle.net's whispers come without one.
        local friend = bnetID and C_BattleNet.GetAccountInfoByID(bnetID)
        guid = friend and friend.gameAccountInfo and friend.gameAccountInfo.playerGuid
    end
    if guid and guid ~= "" then
        local _, class = GetPlayerInfoByGUID(guid)
        talk.class, talk.guid = class or talk.class, guid
    end
    talk.level = select(2, Addon:Status(key)) or talk.level
    if not line.automatic then
        local profile = Addon.db.profile
        if sent then
            -- Who answers has read it.
            talk.unread = 0
            Addon.lastTold = key
        else
            if not line.joined then talk.unread = talk.unread + 1 end
            if profile.hide then
                -- What the chat frame would have done.
                ChatFrameUtil.SetLastTellTarget(sender, whisper.tell)
                local rings = profile.sound and not line.joined and not talk.muted
                if rings and not Addon.IsBusy() then PlaySound(SOUNDKIT.TELL_MESSAGE) end
            end
        end
        if sent or not talk.muted then Addon:Arrived(key, sent) end
    end
    Addon:Refresh()
    if not (sent or line.automatic or line.joined or talk.muted) then Addon:ShowGlance(key, line) end
    return true
end

---Keeps a whisper the first time it comes by.
---@param event string
---@param ... string|number|boolean|nil the event's payload
---@return boolean kept
local function Hear(event, ...)
    if IsSecret((...)) or IsSecret((select(2, ...))) then return false end
    local line = select(11, ...) --[[@as number]]
    if line ~= heard then
        heard, kept = line, false
        kept = Keep(event, ...)
    end
    return kept == true
end

---@param _ Frame the chat frame
---@param event string
---@param ... string|number|boolean|nil the event's payload
---@return boolean drop
local function Filter(_, event, ...)
    if asking then return false end
    return Hear(event, ...) and Addon.db.profile.hide
end

---Adds a remark to a conversation, if there is one. The game says that somebody is away after each whisper
---to them; once in a row is enough.
---@param key string?
---@param text string
local function Note(key, text)
    local talk = key and Addon:Talk(key)
    if not key or not talk then return end
    for index = #talk.lines, 1, -1 do
        local line = talk.lines[index]
        if line.kind == kinds.note and line.text == text then return end
        if line.kind ~= kinds.sent then break end
    end
    Addon:AddLine(key, kinds.note, text)
    Addon:Refresh()
end

---Whispers what was typed in the window. What cannot be sent now is told in the chat.
---@param key string
---@param text string
---@return boolean sent
function Addon:Send(key, text)
    text = strtrim(text)
    if text == "" then return false end
    if C_ChatInfo.InChatMessagingLockdown() then
        self:Print(L.LOCKED)
        return false
    end
    local tag = self.FriendTag(key)
    local friend = tag and self.Friend(tag)
    if tag and not friend then
        self:Print(L.NO_FRIEND:format(self:MakeTalk(key).name))
        return false
    end
    if not tag then lastSent = key end
    for _, part in ipairs(self.Split(text, self.MOST_BYTES)) do
        self.Typed(key)
        if friend then
            C_BattleNet.SendWhisper(friend.bnetAccountID, part)
        else
            C_ChatInfo.SendChatMessage(part, WHISPER, nil, key)
        end
    end
    return true
end

function Addon:SetupChat()
    heard = nil
    for event in pairs(WHISPERS) do
        ChatFrameUtil.AddMessageEventFilter(event, Filter)
        ---@param ... string|number|boolean|nil the event and its payload
        self:RegisterEvent(event, function(...)
            Hear(...)
            self.ReplyKeysSoon()
        end)
    end
    for event, text in pairs({ CHAT_MSG_AFK = L.AWAY, CHAT_MSG_DND = L.BUSY }) do
        ---@param _ string
        ---@param message string
        ---@param sender string
        self:RegisterEvent(event, function(_, message, sender)
            if not IsSecret(message) then Note(self.KeyOf(sender), text:format(message)) end
        end)
    end
    ---@param _ string
    ---@param ... string|number|nil
    self:RegisterEvent("CHAT_MSG_BN_WHISPER_PLAYER_OFFLINE", function(_, ...)
        local key = self.KeyOf(select(2, ...) --[[@as string]], select(13, ...) --[[@as number]])
        if key then Note(key, L.WENT_OFFLINE:format(self:MakeTalk(key).name)) end
    end)
    ---@param _ string
    ---@param message string
    self:RegisterEvent("CHAT_MSG_SYSTEM", function(_, message)
        if not lastSent or IsSecret(message) then return end
        if message == ERR_CHAT_PLAYER_NOT_FOUND_S:format(lastSent) then
            self.WasTyped(lastSent)
            Note(lastSent, message)
        end
    end)
end
