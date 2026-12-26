local _, ns = ...

-- Which whispers an addon made. What the player sends says so itself: the chat's edit box, and this addon's
-- window, tell first. What comes in is known by its text, by the patterns in the settings.

---@type Addon
local Addon = ns

-- Where a message begins is enough for most addons: they put their name in brackets.
-- The rest is what addons say on a level or a buff.
Addon.AUTOMATIC =
    "[*]*\n<*>*\ngz\ngratz\ngrats\n*grat* on level *\n*grat* on reaching level *\nthank*for*buff*\nthx*for*buff*"
-- How long after typing a whisper the game may take to say it was sent, in seconds.
local ANSWER = 15

-- The patterns of the setting as Lua's, made anew when it changes.
---@type string[]
local patterns = {}
---@type string?
local made

---Text as it is compared: lower case, without the spaces and marks at its end.
---@param text string
---@return string
local function Plain(text)
    return (strtrim(text):lower():gsub("[%s!%.]+$", ""))
end

---@param setting string a pattern per line, * for anything
local function MakePatterns(setting)
    made = setting
    wipe(patterns)
    for line in setting:gmatch("[^\r\n]+") do
        local plain = Plain(line)
        if plain ~= "" then patterns[#patterns + 1] = "^" .. plain:gsub("%p", "%%%0"):gsub("%%%*", ".*") .. "$" end
    end
end

---Whether a whisper reads as made by an addon.
---@param text string
---@return boolean
function Addon.IsAutomatic(text)
    local setting = Addon.db.profile.automatic --[[@as string]]
    if setting ~= made then MakePatterns(setting) end
    local plain = Plain(text)
    for _, pattern in ipairs(patterns) do
        if plain:find(pattern) then return true end
    end
    return false
end

-- What the player typed and the game has not sent yet: conversation, in lower case, for the chat takes a name
-- as it is typed -> how many, and when the last was.
---@type table<string, { count: number, at: number }>
local typed = {}

---The player typed a whisper.
---@param key string
function Addon.Typed(key)
    key = key:lower()
    local waiting = typed[key]
    if not waiting then
        waiting = { count = 0, at = 0 }
        typed[key] = waiting
    end
    if GetTime() - waiting.at > ANSWER then waiting.count = 0 end
    waiting.count, waiting.at = waiting.count + 1, GetTime()
end

---Whether the player typed the whisper that was just sent, or did not arrive.
---@param key string
---@return boolean
function Addon.WasTyped(key)
    local waiting = typed[key:lower()]
    if not waiting or waiting.count == 0 or GetTime() - waiting.at > ANSWER then return false end
    waiting.count = waiting.count - 1
    return true
end

function Addon:SetupAutomatic()
    wipe(typed)
    -- Called for what is typed in the chat, right before it is sent; an addon that whispers does not.
    ---@param target string
    ---@param kind string
    hooksecurefunc(ChatFrameUtil, "SetLastToldTarget", function(target, kind)
        -- Known again once the game says it was sent, unless it hides that.
        self.lastTold = nil
        local key = self.KeyOf(target, kind == "BN_WHISPER" and BNet_GetBNetIDAccount(target) or nil)
        if key then self.Typed(key) end
    end)
end
