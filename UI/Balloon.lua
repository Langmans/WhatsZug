local ADDON_NAME, ns = ...

-- The balloon: what is left of the window while it is closed, with how many whispers are new. It blinks
-- while there are any; a click opens the window.

---@type Addon
local Addon = ns
local Skin = Addon.Skin

local ART = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Art\\Balloon.tga"
local SIZE = 44
-- One blink, there and back, in seconds, and how faint it gets.
local BLINK, FAINT = 1.2, 0.35

---@type AddonBalloon
local balloon

---How many are new, in the digits the player wants: 9+ for one, 99+ for two.
---@param unread number
---@return string
local function Count(unread)
    if unread == 0 then return "" end
    local most = 10 ^ Addon.db.profile.balloonDigits - 1
    return unread > most and most .. "+" or tostring(unread)
end

---Whether it is to be seen: the window that was shrunk always leaves it, or there would be no way back.
---@param unread number
---@return boolean
local function Wanted(unread)
    if Addon.window.frame:IsShown() then return false end
    local when = Addon.db.profile.balloon
    return Addon.window.minimized or when == "always" or when == "new" and unread > 0
end

function Addon:UpdateBalloon()
    local unread = self:Unread()
    local shown = Wanted(unread)
    balloon.count:SetText(Count(unread))
    balloon.frame:SetShown(shown)
    if not shown then self:HideGlance() end
    local blinks = shown and unread > 0 and self.db.profile.balloonBlink and not self.IsBusy()
    -- Playing it again would start the blink over with each whisper.
    if blinks and not balloon.blink:IsPlaying() then
        balloon.blink:Play()
    elseif not blinks then
        balloon.blink:Stop()
    end
end

---Puts the balloon where the player left it.
function Addon:PlaceBalloon()
    local saved = self.db.profile.balloonPlace --[[@as AddonSpot]]
    balloon.frame:ClearAllPoints()
    balloon.frame:SetPoint(saved.point, UIParent, saved.relPoint, saved.x, saved.y)
end

function Addon:SetupBalloon()
    local frame = CreateFrame("Button", self.Global("Balloon"), UIParent) --[[@as Button]]
    frame:SetSize(SIZE, SIZE)
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local saved = self.db.profile.balloonPlace --[[@as AddonSpot]]
        local point, _, relPoint, x, y = frame:GetPoint(1)
        saved.point, saved.relPoint, saved.x, saved.y = point, relPoint, x, y
    end)
    frame:SetScript("OnClick", function()
        self:ToggleWindow()
    end)
    local art = frame:CreateTexture(nil, "ARTWORK")
    art:SetAllPoints()
    art:SetTexture(ART)
    local count = Skin.Text(frame, 14)
    count:SetPoint("CENTER", 0, 1)
    -- Only the balloon fades: the number stays easy to read.
    local blink = art:CreateAnimationGroup()
    blink:SetLooping("BOUNCE")
    local alpha = blink:CreateAnimation("Alpha")
    alpha:SetFromAlpha(1)
    alpha:SetToAlpha(FAINT)
    alpha:SetDuration(BLINK / 2)
    balloon = { frame = frame, count = count, blink = blink }
    self.balloon = balloon
    self:PlaceBalloon()
end
