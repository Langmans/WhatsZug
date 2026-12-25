local _, ns = ...

-- Searching the open conversation: a button in the window's top, and a box in place of the name. The page then
-- shows only what has the words in it; a click on a line goes there.

---@type Addon
local Addon = ns
local L, Skin = Addon.L, Addon.Skin

local SIZE, HEIGHT = 14, 18

---Whether a text has the words that are looked for, by what the player reads: not what is inside a link.
---@param text string
---@return boolean
function Addon:IsFound(text)
    local finding = self.window.finding
    return not finding or C_StringUtil.StripHyperlinks(text):lower():find(finding, 1, true) ~= nil
end

---Leaves the search, without drawing the page.
function Addon:StopFinding()
    local window = self.window
    window.finding = nil
    window.find:Hide()
    window.find:SetText("")
end

---Leaves the search for a line that was found.
---@param line AddonLine
function Addon:GoToLine(line)
    self:StopFinding()
    self.window.target = line
    self:Refresh()
end

---@param frame Frame
---@param window AddonWindow
---@param next Region what the button is left of
function Addon:MakeFind(frame, window, next)
    local finder = CreateFrame("Button", nil, frame) --[[@as Button]]
    finder:SetSize(SIZE, SIZE)
    finder:SetPoint("RIGHT", next, "LEFT", -4, 0)
    local glass = finder:CreateTexture(nil, "ARTWORK")
    glass:SetAllPoints()
    glass:SetAtlas("common-search-magnifyingglass")
    window.finder = finder
    local find = Skin.EditBox(frame)
    find:SetPoint("TOPLEFT", window.title)
    find:SetPoint("RIGHT", finder, "LEFT", -6, 0)
    find:SetHeight(HEIGHT)
    find:Hide()
    local hint = Skin.Text(find, 11)
    hint:SetPoint("LEFT", 6, 0)
    hint:SetTextColor(0.5, 0.5, 0.5)
    hint:SetText(L.FIND)
    window.find = find
    local function Stop()
        self:StopFinding()
        self:Refresh()
    end
    finder:SetScript("OnClick", function()
        if find:IsShown() then return Stop() end
        find:Show()
        find:SetFocus()
        self:Refresh()
    end)
    find:SetScript("OnTextChanged", function()
        local text = find:GetText():lower()
        hint:SetShown(text == "")
        local finding = text ~= "" and text or nil
        if finding == window.finding then return end
        window.finding, window.atEnd = finding, true
        self:Refresh()
    end)
    find:SetScript("OnEscapePressed", Stop)
end
