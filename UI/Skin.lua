local _, ns = ...

-- The look: ElvUI's own when it is loaded and the settings want it, else plain dark panels.

---@type Addon
local Addon = ns

---@class AddonSkin
local Skin = {}
Addon.Skin = Skin

local BACKDROP = { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 }
local GOLD = { 1, 0.82, 0 }

-- ElvUI's engine while its look is used.
---@type ElvUIEngine?
local E

---Settles the look, before the first frame is made. A frame keeps what it was made with.
function Skin.Setup()
    E = nil
    if not ElvUI or not Addon.db.profile.elvui then return end
    E = ElvUI[1] --[[@as ElvUIEngine]]
end

---@param frame Frame
function Skin.Panel(frame)
    if E then
        (frame --[[@as ElvUIFrame]]):SetTemplate("Transparent")
        LibStub("LibElvLook-1.0"):SetShadow(frame)
    else
        Skin.Fill(frame, 0.05, 0.05, 0.05, 0.92)
    end
end

---A flat box in a colour, the same in both looks.
---@param frame Frame
---@param r number
---@param g number
---@param b number
---@param a number
function Skin.Fill(frame, r, g, b, a)
    local box = frame --[[@as BackdropTemplate]]
    box:SetBackdrop(BACKDROP)
    box:SetBackdropColor(r, g, b, a)
    box:SetBackdropBorderColor(0, 0, 0, a)
end

---@param text FontString
---@param size number
function Skin.Font(text, size)
    if E then
        (text --[[@as ElvUIFontString]]):FontTemplate(nil, size)
    else
        text:SetFont(STANDARD_TEXT_FONT, size, "")
    end
end

---@param frame Frame
---@param size number
---@return FontString
function Skin.Text(frame, size)
    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    Skin.Font(text, size)
    text:SetWordWrap(false)
    text:SetJustifyH("LEFT")
    return text
end

---The colour of what stands out.
---@return number r, number g, number b
function Skin.Accent()
    local color = E and E.media.rgbvaluecolor or GOLD
    return color[1], color[2], color[3]
end

---A box to type in.
---@param parent Frame
---@return EditBox
function Skin.EditBox(parent)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate") --[[@as EditBox]]
    box:SetAutoFocus(false)
    box:SetFontObject("ChatFontNormal")
    box:SetTextInsets(6, 6, 0, 0)
    if E then
        E:GetModule("Skins"):HandleEditBox(box)
    else
        Skin.Fill(box, 0.12, 0.12, 0.12, 0.9)
    end
    return box
end

---@param parent Frame
---@return Button
function Skin.CloseButton(parent)
    local button = CreateFrame("Button", nil, parent, "UIPanelCloseButton") --[[@as Button]]
    if E then E:GetModule("Skins"):HandleCloseButton(button) end
    return button
end

---Puts a class's icon on a texture, as the player's ElvUI has them, else the game's.
---@param texture Texture
---@param class string? WARRIOR; without one no icon
function Skin.ClassIcon(texture, class)
    texture:SetShown(class ~= nil)
    texture:SetDesaturated(false)
    if not class or LibStub("LibElvLook-1.0"):SetClassIcon(texture, class) then return end
    texture:SetAtlas("classicon-" .. class:lower())
end

-- The game's icons of what a Battle.net friend plays, each by the client's program; "app" is Battle.net itself.
local GAME_ICON = "battlenet-clienticon-"
Skin.FRIEND = GAME_ICON .. "app"

---Puts the icon of a friend's game on a texture, or Battle.net's own when the client has none for it.
---@param texture Texture
---@param program string as the game names it: WoW, App
---@param online boolean grey when not
function Skin.GameIcon(texture, program, online)
    local atlas = GAME_ICON .. program:lower()
    texture:SetAtlas(C_Texture.GetAtlasInfo(atlas) and atlas or Skin.FRIEND)
    texture:SetDesaturated(not online)
    texture:Show()
end

-- What is on a pinned conversation, and on a muted one.
Skin.PIN = "friendslist-favorite"
Skin.MUTE = "Interface\\Common\\VoiceChat-Muted"

-- The circle the player's own unit frame has the level in, at 39 by 39. The game's files name it with
-- "-c60" behind it; the client only knows it by the name without.
Skin.CIRCLE = "UI-HUD-UnitFrame-SmallCircle"
local CIRCLE_SIZE = 18

---The level over a corner of an icon, in the circle of the player's unit frame.
---@param frame Frame
---@param icon Texture
---@return AddonLevel
function Skin.Level(frame, icon)
    local circle = frame:CreateTexture(nil, "OVERLAY")
    circle:SetAtlas(Skin.CIRCLE)
    circle:SetSize(CIRCLE_SIZE, CIRCLE_SIZE)
    circle:SetPoint("CENTER", icon, "BOTTOMLEFT", 3, 3)
    local text = Skin.Text(frame, 9)
    text:SetPoint("CENTER", circle, "CENTER", 0, 0)
    text:SetJustifyH("CENTER")
    return { circle = circle, text = text }
end

---@param level AddonLevel
---@param value number? without one there is no circle
function Skin.SetLevel(level, value)
    level.circle:SetShown(value ~= nil)
    level.text:SetShown(value ~= nil)
    if value then level.text:SetText(tostring(value)) end
end
