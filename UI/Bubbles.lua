local _, ns = ...

-- The open conversation, drawn as a phone does: yours on the right, theirs on the left, a line for each day.
-- Bubbles and lines are made once and used again.

---@type Addon
local Addon = ns
local L, Skin = Addon.L, Addon.Skin
local kinds = Addon.kinds

local PAD, GAP = 6, 4
local CLOCK_SIZE = 9
-- How much of the width a bubble may take.
local WIDEST = 0.75
local DAY = 86400
-- From this length a whisper was likely cut because it was full, in bytes.
local FULL = 200

---@type table<string, number[]>
local COLORS = { [kinds.sent] = { 0.02, 0.33, 0.27 }, [kinds.received] = { 0.17, 0.18, 0.2 } }
local TEXT, DULL = { 1, 1, 1 }, { 0.55, 0.55, 0.55 }
-- Without bubbles: the colour of the player's own name, and time, colour, name and text in a line.
---@type AddonColor, AddonColor
local OWN, WHITE = { r = 0.146, g = 0.757, b = 0.377 }, { r = 1, g = 1, b = 1 }
local PLAIN = "|cff8c8c8c%s|r |cff%02x%02x%02x%s|r: %s"

---@param window AddonWindow
---@param index number
---@return AddonBubble
local function Bubble(window, index)
    local bubble = window.bubbles[index]
    if bubble then return bubble end
    local frame = CreateFrame("Frame", nil, window.page, "BackdropTemplate")
    frame:SetHyperlinksEnabled(true)
    ---@param _ Frame
    ---@param link string
    ---@param text string
    ---@param button string
    frame:SetScript("OnHyperlinkClick", function(_, link, text, button)
        SetItemRef(link, text, button, DEFAULT_CHAT_FRAME)
    end)
    local text = Skin.Text(frame, Addon.db.profile.fontSize)
    text:SetWordWrap(true)
    frame:SetScript("OnMouseUp", function()
        local line = window.bubbles[index].line
        if window.finding and line then Addon:GoToLine(line) end
    end)
    local clock = Skin.Text(frame, CLOCK_SIZE)
    clock:SetTextColor(DULL[1], DULL[2], DULL[3])
    clock:SetPoint("BOTTOMRIGHT", -PAD, GAP)
    bubble = { frame = frame, text = text, clock = clock }
    window.bubbles[index] = bubble
    return bubble
end

---@param at number
---@return string
local function DayName(at)
    local now = time()
    local day = date("%d-%m-%Y", at) --[[@as string]]
    if day == date("%d-%m-%Y", now) then return L.TODAY end
    if day == date("%d-%m-%Y", now - DAY) then return L.YESTERDAY end
    return day
end

---What a bubble says: a line, with the lines that came together with it. One that filled a whole whisper was
---cut in the middle, and goes on where it stopped.
---@param lines AddonLine[]
---@param index number
---@return string text
---@return number last the last of those lines
local function Joined(lines, index)
    local text = lines[index].shown or lines[index].text
    while Addon.db.profile.join and lines[index + 1] and lines[index + 1].joined do
        local line = lines[index + 1]
        text = text .. (#lines[index].text >= FULL and " " or "\n") .. (line.shown or line.text)
        index = index + 1
    end
    return text, index
end

---Draws a line as the chat does, without a bubble: the time, who said it, and what.
---@param window AddonWindow
---@param bubble AddonBubble
---@param line AddonLine
---@param words string
---@param talk AddonTalk
---@return number height
local function DrawPlain(window, bubble, line, words, talk)
    local frame, text = bubble.frame, bubble.text
    local own = line.kind == kinds.sent
    local name = own and UnitName("player") or talk.name
    local color = own and OWN or RAID_CLASS_COLORS[talk.class or ""] or WHITE --[[@as AddonColor]]
    local clock = date("%H:%M", line.at) --[[@as string]]
    text:SetFormattedText(PLAIN, clock, color.r * 255, color.g * 255, color.b * 255, name, words)
    text:SetPoint("TOPLEFT")
    text:SetWidth(window.page:GetWidth())
    local height = math.ceil(text:GetStringHeight())
    frame:SetSize(window.page:GetWidth(), height)
    Skin.Fill(frame, 0, 0, 0, 0)
    return height
end

---Draws a line in its bubble.
---@param window AddonWindow
---@param bubble AddonBubble
---@param line AddonLine
---@param words string
---@return number height
local function DrawBubble(window, bubble, line, words)
    local frame, text, clock = bubble.frame, bubble.text, bubble.clock
    text:SetText(words)
    text:SetPoint("TOPLEFT", PAD, -PAD)
    clock:SetText(date("%H:%M", line.at) --[[@as string]])
    local widest = math.floor(window.page:GetWidth() * WIDEST)
    local width = math.min(math.ceil(text:GetUnboundedStringWidth()) + 1, widest)
    text:SetWidth(width)
    local height = math.ceil(text:GetStringHeight()) + CLOCK_SIZE + 2 * PAD + 2
    frame:SetSize(math.max(width, math.ceil(clock:GetUnboundedStringWidth())) + 2 * PAD, height)
    local color = COLORS[line.kind]
    Skin.Fill(frame, color[1], color[2], color[3], line.automatic and 0.35 or 0.95)
    return height
end

---Draws a line at a height.
---@param window AddonWindow
---@param index number
---@param line AddonLine
---@param words string
---@param talk AddonTalk
---@param y number
---@return number height
local function Draw(window, index, line, words, talk, y)
    local bubble, bubbles = Bubble(window, index), Addon.db.profile.bubbles
    local frame, text = bubble.frame, bubble.text
    bubble.line = line
    -- Only while searching: else the window could not be dragged by it.
    frame:EnableMouse(window.finding ~= nil)
    Skin.Font(text, Addon.db.profile.fontSize)
    -- What an addon sent is duller.
    local letters = line.automatic and DULL or TEXT
    text:SetTextColor(letters[1], letters[2], letters[3])
    bubble.clock:SetShown(bubbles)
    local height
    if bubbles then
        height = DrawBubble(window, bubble, line, words)
    else
        height = DrawPlain(window, bubble, line, words, talk)
    end
    local side = bubbles and line.kind == kinds.sent and "RIGHT" or "LEFT"
    frame:ClearAllPoints()
    frame:SetPoint("TOP" .. side, window.page, "TOP" .. side, 0, -y)
    frame:Show()
    return height
end

---Draws a line of text across: a day, or a remark.
---@param window AddonWindow
---@param index number
---@param words string
---@param y number
---@param accent boolean? in the colour of what stands out
---@return number height
local function Mark(window, index, words, y, accent)
    local mark = window.marks[index]
    if not mark then
        mark = Skin.Text(window.page, CLOCK_SIZE + 1)
        mark:SetWordWrap(true)
        mark:SetJustifyH("CENTER")
        window.marks[index] = mark
    end
    if accent then
        mark:SetTextColor(Skin.Accent())
    else
        mark:SetTextColor(DULL[1], DULL[2], DULL[3])
    end
    mark:SetText(words)
    mark:SetWidth(window.page:GetWidth())
    mark:ClearAllPoints()
    mark:SetPoint("TOP", window.page, "TOP", 0, -y)
    mark:Show()
    return math.ceil(mark:GetStringHeight())
end

---Shows the stroke across the page at the line "New", or hides it.
---@param window AddonWindow
---@param y number?
local function Rule(window, y)
    window.newAt = y
    window.rule:SetShown(y ~= nil)
    if y then window.rule:SetPoint("TOPLEFT", window.page, "TOPLEFT", 0, -y) end
    window.rule:SetWidth(window.page:GetWidth())
end

---Draws the open conversation, or an empty page without one.
---@param window AddonWindow
---@param talk AddonTalk?
function Addon:DrawTalk(window, talk)
    local y, bubbles, marks = GAP, 0, 0
    ---@type string?
    local day
    ---@type number?
    local newAt
    window.targetAt = nil
    window.page:SetWidth(window.scroll:GetWidth())
    local index, count = 1, talk and #talk.lines or 0
    while talk and index <= count do
        local line = talk.lines[index]
        local words, last = Joined(talk.lines, index)
        index = last + 1
        if self:Shows(line) and self:IsFound(words) then
            local name = DayName(line.at)
            if name ~= day then
                day, marks = name, marks + 1
                y = y + Mark(window, marks, name, y) + GAP
            end
            if line == window.firstNew then
                marks, newAt = marks + 1, y
                y = y + Mark(window, marks, L.NEW_LINE, y + 2, true) + GAP + 2
            end
            if line == window.target then window.targetAt = y end
            if line.kind == kinds.note then
                marks = marks + 1
                y = y + Mark(window, marks, line.text, y) + GAP
            else
                bubbles = bubbles + 1
                y = y + Draw(window, bubbles, line, words, talk, y) + GAP
            end
        end
    end
    if window.finding and marks == 0 then
        marks = 1
        y = y + Mark(window, marks, L.NOTHING_FOUND, y) + GAP
    end
    for spare = bubbles + 1, #window.bubbles do
        window.bubbles[spare].frame:Hide()
    end
    for spare = marks + 1, #window.marks do
        window.marks[spare]:Hide()
    end
    window.page:SetHeight(y)
    Rule(window, newAt)
end
