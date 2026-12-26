local _, ns = ...

-- The preview beside the balloon: who whispered and what, for a moment. A click opens the conversation to answer.

---@type Addon
local Addon = ns
local Skin = Addon.Skin

local WIDTH, PAD, GAP = 220, 8, 6
local MOST_LINES = 2

---@type AddonGlance
local glance

---Shows a whisper that just came in, while the balloon is there and the player may be disturbed.
---@param key string
---@param line AddonLine
function Addon:ShowGlance(key, line)
    local seconds = self.db.profile.glance
    local balloon = self.balloon.frame
    if seconds == 0 or not balloon:IsShown() or self.IsBusy() then return end
    glance.key = key
    self.SetName(glance.name, key, self:MakeTalk(key))
    glance.text:SetText(line.shown or line.text)
    glance.frame:SetHeight(PAD + 14 + 3 + glance.text:GetStringHeight() + PAD)
    glance.frame:ClearAllPoints()
    if balloon:GetCenter() > UIParent:GetWidth() / 2 then
        glance.frame:SetPoint("RIGHT", balloon, "LEFT", -GAP, 0)
    else
        glance.frame:SetPoint("LEFT", balloon, "RIGHT", GAP, 0)
    end
    glance.frame:Show()
    glance.turn = glance.turn + 1
    local turn = glance.turn
    C_Timer.After(seconds, function()
        if turn == glance.turn then glance.frame:Hide() end
    end)
end

function Addon:HideGlance()
    glance.frame:Hide()
end

function Addon:SetupGlance()
    local frame = CreateFrame("Button", self.Global("Glance"), UIParent, "BackdropTemplate") --[[@as Button]]
    frame:SetWidth(WIDTH)
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    frame:Hide()
    Skin.Panel(frame)
    frame:SetScript("OnClick", function()
        self:OpenTalk(glance.key, true)
    end)
    local name = Skin.Text(frame, 12)
    name:SetPoint("TOPLEFT", PAD, -PAD)
    name:SetWidth(WIDTH - 2 * PAD)
    local text = Skin.Text(frame, 11)
    text:SetPoint("TOPLEFT", PAD, -PAD - 14 - 3)
    text:SetWidth(WIDTH - 2 * PAD)
    text:SetWordWrap(true)
    text:SetMaxLines(MOST_LINES)
    glance = { frame = frame, name = name, text = text, key = "", turn = 0 }
    self.glance = glance
end
