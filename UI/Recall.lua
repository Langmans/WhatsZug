local _, ns = ...

-- The arrow keys in the box: up for what you sent before in this conversation, down back to what you were typing.

---@type Addon
local Addon = ns

local STEPS = { UP = -1, DOWN = 1 }

-- The line the box shows again, and what was typed before it.
---@type AddonLine?
local recalled
local typed = ""

---Whether a line starts something the player typed.
---@param line AddonLine
---@return boolean
local function IsOwn(line)
    return line.kind == Addon.kinds.sent and not line.automatic and not line.joined
end

---A message as it was typed: its whispers were cut at a space.
---@param lines AddonLine[]
---@param index number
---@return string
local function Whole(lines, index)
    local text = lines[index].text
    while lines[index + 1] and lines[index + 1].joined do
        index = index + 1
        text = text .. " " .. lines[index].text
    end
    return text
end

---The next press starts at the newest again.
function Addon.ForgetRecalled()
    recalled = nil
end

---@param key string as the game names it: UP, DOWN, LEFT, RIGHT
function Addon:Recall(key)
    local step = STEPS[key]
    if not step or not recalled and step > 0 then return end
    local entry, talk = self.window.entry, self:Talk(self.window.key --[[@as string]])
    local lines = talk and talk.lines or {}
    -- A full conversation loses its oldest lines, so the place is looked up each time.
    local index = #lines + 1
    for at, line in ipairs(lines) do
        if line == recalled then index = at end
    end
    repeat
        index = index + step
    until not lines[index] or IsOwn(lines[index])
    if not lines[index] and step < 0 then return end
    if not recalled then typed = entry:GetText() end
    recalled = lines[index]
    local text = recalled and Whole(lines, index) or typed
    entry:SetText(text)
    entry:SetCursorPosition(#text)
end
