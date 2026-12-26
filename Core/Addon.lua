local addonName, ns = ...

-- The addon object and its saved data. The addon object is the namespace the client hands every
-- file (`Addon`), and other addons reach it through AceAddon. Every name the game and other addons
-- see is made from the folder's name, NAME (README > Renaming).

---@type Addon
local Addon = LibStub("AceAddon-3.0"):NewAddon(ns, addonName, "AceConsole-3.0", "AceEvent-3.0")
Addon.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The folder's name; the slash command is NAME in lower case, plus SLASH_ALIAS.
Addon.NAME = addonName
Addon.SLASH_ALIAS = "zug"

-- Classic Era; else WoW: Forever.
Addon.isEra = WOW_PROJECT_ID == WOW_PROJECT_CLASSIC

---A global name of the addon's own (a frame's, the saved variables'), NAME first.
---@param suffix string
---@return string
function Addon.Global(suffix)
    return addonName .. suffix
end

-- The saved data: the settings per profile; the conversations per character, and in global those with
-- Battle.net friends.
-- readDelay: seconds at the end of a conversation before it counts as read.
-- hide: whispers stay out of the chat frames; open: when a whisper opens the window, "always", "peace" (not in
-- a fight) or "never"; keep: how long, "session", an Addon.KEEP_DAYS key or "always"; automatic: the patterns of
-- what addons send, a line each; takeover: whispering starts in the window; glance: seconds, 0 for never; balloon: when it shows, "new" (whispers), "always" or "never".
---@param automatic string
---@return table
local function Defaults(automatic)
    return {
        profile = {
            hide = true,
            open = "peace",
            takeover = true,
            sound = true,
            keep = "month",
            automatic = automatic,
            showAutomatic = false,
            readDelay = 3,
            bubbles = true,
            join = true,
            fontSize = 12,
            levels = true,
            realNames = false,
            elvui = true,
            minimap = { hide = false },
            balloon = "new",
            balloonDigits = 2,
            balloonBlink = true,
            glance = 6,
            balloonPlace = { point = "RIGHT", relPoint = "RIGHT", x = -60, y = -120 },
            window = { point = "CENTER", relPoint = "CENTER", x = 0, y = 0, width = 560, height = 380 },
        },
        char = { talks = {} },
        global = { friends = {} },
    }
end

function Addon:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New(Addon.Global("DB"), Defaults(self.AUTOMATIC), true) --[[@as AddonDB]]
    self:SetupCommands()
    self:SetupOptions()
end

function Addon:OnEnable()
    self.Skin.Setup()
    self:SetupTalks()
    self:SetupBroker()
    self:SetupWindow()
    self:SetupBalloon()
    self:SetupGlance()
    self:SetupAutomatic()
    self:SetupChat()
    self:SetupTakeover()
    self:Refresh()
end
