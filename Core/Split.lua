local _, ns = ...

-- A message that is too long for one whisper is sent as several.

---@type Addon
local Addon = ns

-- The most bytes the game takes in a whisper.
Addon.MOST_BYTES = 255

---What cannot be cut at a place in the text: a link, an escaped bar, a letter of any length.
---@param text string
---@param at number
---@return string
local function Atom(text, at)
    return text:match("^|c.-|r", at)
        or text:match("^|H.-|h.-|h", at)
        or text:match("^||", at)
        or text:match("^[%z\1-\127\194-\244][\128-\191]*", at)
        or text:sub(at, at)
end

---Cuts a text into parts, at a space where there is one. A link that is longer than a part stays whole.
---@param text string
---@param most number bytes a part
---@return string[]
function Addon.Split(text, most)
    if #text <= most then return { text } end
    ---@type string[]
    local parts = {}
    local from, at = 1, 1
    ---@type number?
    local space
    ---@param till number
    local function Add(till)
        local part = strtrim(text:sub(from, till))
        if part ~= "" then parts[#parts + 1] = part end
    end
    while at <= #text do
        local atom = Atom(text, at)
        while at > from and at + #atom - from > most do
            -- A space that does not fit any more is a fine place itself.
            local cut = atom ~= " " and space or at
            Add(cut - 1)
            from = cut < at and cut + 1 or at
            space = nil
        end
        if atom == " " then space = at end
        at = at + #atom
    end
    Add(#text)
    return parts
end
