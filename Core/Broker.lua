local _, ns = ...

-- What LibDataBroker's displays get: the minimap button (LibDBIcon), ElvUI's datatexts, Titan Panel. Its text
-- says how many whispers are new; a click opens the window, a right-click the options.

---@type Addon
local Addon = ns
local L = Addon.L

local ICON = C_AddOns.GetAddOnMetadata(Addon.NAME, "IconTexture") --[[@as string]]

---@type LibDataBroker.DataDisplay|LibDataBroker.QuickLauncher
local broker

function Addon:UpdateBroker()
    local unread = self:Unread()
    broker.text = unread > 0 and L.NEW:format(unread) or self.NAME
end

---Shows or hides the minimap button, as the setting says. LibDBIcon keeps its place in the same table.
function Addon:ApplyMinimapButton()
    LibStub("LibDBIcon-1.0"):Refresh(self.NAME, self.db.profile.minimap)
end

function Addon:SetupBroker()
    broker = LibStub("LibDataBroker-1.1"):NewDataObject(self.NAME, {
        type = "data source",
        label = self.NAME,
        text = self.NAME,
        icon = ICON,
        ---@param _ Frame the display's frame
        ---@param button string
        OnClick = function(_, button)
            if button == "RightButton" then
                self:OpenOptions()
            else
                self:ToggleWindow()
            end
        end,
        ---@param tooltip GameTooltip
        OnTooltipShow = function(tooltip)
            tooltip:AddLine(self.NAME)
            tooltip:AddLine(L.BROKER_HINT, 1, 1, 1)
        end,
    })
    LibStub("LibDBIcon-1.0"):Register(self.NAME, broker, self.db.profile.minimap)
end
