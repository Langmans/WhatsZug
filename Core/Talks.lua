local _, ns = ...

-- The conversations: what was said, by whom and when. Those with a character are kept per character of
-- yours, those with a Battle.net friend for all of them.

---@type Addon
local Addon = ns

local MOST_LINES = 200
local DAY = 86400
local FRIEND = "bn:"
-- Lines no further apart than this are one message, in seconds.
local TOGETHER = 0.5

-- What a line is.
---@enum AddonLineKind
Addon.kinds = { received = "in", sent = "out", note = "note" }
-- How long lines are kept, by the setting `keep`, in days.
---@type table<string, number>
Addon.KEEP_DAYS = { week = 7, month = 30, year = 365 }

---A Battle.net friend's conversation, by their BattleTag: the game's number for them changes.
---@param battleTag string
---@return string
function Addon.FriendKey(battleTag)
    return FRIEND .. battleTag
end

---The BattleTag of a conversation with a Battle.net friend; nil for one with a character.
---@param key string
---@return string?
function Addon.FriendTag(key)
    return key:sub(1, #FRIEND) == FRIEND and key:sub(#FRIEND + 1) or nil
end

---@param key string
---@return table<string, AddonTalk>
local function Store(key)
    return Addon.FriendTag(key) and Addon.db.global.friends or Addon.db.char.talks
end

---@param key string
---@return AddonTalk?
function Addon:Talk(key)
    return Store(key)[key]
end

---The conversation, made if there is none yet.
---@param key string
---@return AddonTalk
function Addon:MakeTalk(key)
    local store = Store(key)
    local talk = store[key]
    if not talk then
        local tag = self.FriendTag(key)
        talk = { name = tag and tag:match("^[^#]+") or key, last = 0, unread = 0, lines = {} }
        store[key] = talk
    end
    return talk
end

-- When the last line of a conversation came, as GetTime() has it.
---@type table<string, number>
local came = {}

---Adds a line. One that comes right after another of the same kind is the rest of it, for a long message is
---sent as several; what goes on after an automatic whisper is automatic too.
---@param key string
---@param kind AddonLineKind
---@param text string as it was sent
---@param shown string? as the chat would show it
---@param automatic boolean? an addon made it
---@return AddonTalk
---@return AddonLine
function Addon:AddLine(key, kind, text, shown, automatic)
    local talk = self:MakeTalk(key)
    local lines = talk.lines
    local at, last = time(), lines[#lines]
    local near = last and last.kind == kind and kind ~= Addon.kinds.note and GetTime() - (came[key] or 0) <= TOGETHER
    came[key] = GetTime()
    if near and kind == Addon.kinds.received and last.automatic then automatic = true end
    local line = {
        at = at,
        kind = kind,
        text = text,
        shown = shown ~= text and shown or nil,
        automatic = automatic or nil,
        joined = near and (last.automatic or false) == (automatic or false) or nil,
    }
    lines[#lines + 1] = line
    if #lines > MOST_LINES then table.remove(lines, 1) end
    if not automatic then talk.last = at end
    return talk, line
end

---Whether a line is to be seen: what addons sent only if the player wants it.
---@param line AddonLine
---@return boolean
function Addon:Shows(line)
    return not line.automatic or self.db.profile.showAutomatic == true
end

-- Filled anew by each List.
---@type string[]
local list = {}

---@param key string
---@param other string
---@return boolean
local function Newer(key, other)
    local one, two = Store(key)[key], Store(other)[other]
    if (one.pinned or false) ~= (two.pinned or false) then return one.pinned == true end
    if one.last ~= two.last then return one.last > two.last end
    return key < other
end

---The conversations to show, the pinned first and then the newest: those with something to see, and the open one.
---The table is the same each time.
---@param open string? the open one
---@return string[]
function Addon:List(open)
    wipe(list)
    for _, store in ipairs({ self.db.char.talks, self.db.global.friends }) do
        for key, talk in pairs(store) do
            local any = talk.pinned or talk.last > 0 or self.db.profile.showAutomatic and #talk.lines > 0
            if any or key == open then list[#list + 1] = key end
        end
    end
    table.sort(list, Newer)
    return list
end

---How many whispers wait to be read, without those in muted conversations.
---@return number
function Addon:Unread()
    local count = 0
    for _, key in ipairs(self:List()) do
        local talk = self:Talk(key) --[[@as AddonTalk]]
        if not talk.muted then count = count + talk.unread end
    end
    return count
end

---@param key string
function Addon:Forget(key)
    Store(key)[key] = nil
end

function Addon:ForgetAll()
    wipe(self.db.char.talks)
    wipe(self.db.global.friends)
end

---Throws away the lines that are older than the player wants to keep, and conversations without any left. One
---that is pinned or muted stays so, empty.
---@param oldest number? when the oldest line to keep came, in place of what the player wants
function Addon:Prune(oldest)
    local days = self.KEEP_DAYS[self.db.profile.keep]
    oldest = oldest or days and time() - days * DAY or 0
    for _, store in ipairs({ self.db.char.talks, self.db.global.friends }) do
        for key, talk in pairs(store) do
            while talk.lines[1] and talk.lines[1].at < oldest do
                table.remove(talk.lines, 1)
            end
            if #talk.lines == 0 then
                talk.last, talk.unread = 0, 0
                if not talk.pinned and not talk.muted then store[key] = nil end
            end
        end
    end
end

function Addon:SetupTalks()
    wipe(came)
    self:Prune()
    -- Before AceDB takes the defaults, such as empty tables, out of the saved data.
    self.db.RegisterCallback(self, "OnDatabaseShutdown", function()
        if self.db.profile.keep == "session" then self:Prune(math.huge) end
    end)
end
