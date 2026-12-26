--@debug@
local _, ns = ...

-- Tests that run in the game, through WoWUnit (an addon of its own: install it to run them). They
-- check what only the real client can say and the busted specs' test client assumes: that the calls
-- exist and what they return. tests/ingame_spec.lua runs the same tests on the test client.

local Unit = WoWUnit
if not Unit then return end

---@type Addon
local Addon = ns
local AreEqual, Exists = Unit.AreEqual, Unit.Exists
local Tests = Unit(Addon.NAME, "PLAYER_LOGIN")

-- A failed check ends its test, and Exists does not say of what. So names are looked up as a list, and
-- a test compares all that are missing with "" at once.

---Adds the globals the client does not have to the missing ones.
---@param missing string[]
---@param names string[] with dots for what is in a table: C_Timer.After
local function LookUp(missing, names)
    for _, name in ipairs(names) do
        local value = _G --[[@as WoWUnitValue]]
        for key in name:gmatch("[^.]+") do
            value = (type(value) == "table" and value[key] or nil) --[[@as WoWUnitValue]]
        end
        if not value then missing[#missing + 1] = name end
    end
end

---Adds the atlases the client does not have to the missing ones.
---@param missing string[]
---@param atlases string[]
local function LookUpAtlases(missing, atlases)
    for _, atlas in ipairs(atlases) do
        if not C_Texture.GetAtlasInfo(atlas) then missing[#missing + 1] = atlas end
    end
end

function Tests:CallsExist()
    local missing = {}
    LookUp(missing, {
        "C_Timer.After",
        "C_AddOns.GetAddOnMetadata",
        "Settings.RegisterAddOnCategory",
        "Screenshot",
        "ChatFrameUtil.AddMessageEventFilter",
        "ChatFrameUtil.ProcessMessageEventFilters",
        "ChatFrameUtil.SetLastTellTarget",
        "ChatFrameUtil.SetLastToldTarget",
        "ChatFrameUtil.InsertLink",
        "ChatFrameUtil.GetLastTellTarget",
        "GetBindingKey",
        "SetOverrideBindingClick",
        "ClearOverrideBindings",
        "Menu.ModifyMenu",
        "MenuUtil.GetElementText",
        "UnitPopupMenus.PLAYER",
        "UnitPopupSharedUtil.GetFullPlayerName",
        "WHISPER",
        "C_ChatInfo.InChatMessagingLockdown",
        "C_ChatInfo.ReplaceIconAndGroupExpressions",
        "C_ChatInfo.SendChatMessage",
        "C_BattleNet.SendWhisper",
        "C_BattleNet.GetAccountInfoByID",
        "BNet_GetBNetIDAccount",
        "C_FriendList.GetFriendInfo",
        "C_PartyInfo.InviteUnit",
        "UnitTokenFromGUID",
        "GetMaxPlayerLevel",
        "MenuUtil.CreateContextMenu",
        "C_StringUtil.StripHyperlinks",
    })
    LookUpAtlases(missing, { Addon.Skin.CIRCLE, Addon.Skin.FRIEND, Addon.Skin.PIN, "common-search-magnifyingglass" })
    AreEqual("", table.concat(missing, ", "))
end

-- A conversation of its own, drawn and thrown away: how the client measures text and lays out rows.
function Tests:ALongWhisperWraps()
    local key = "Whispertest"
    Addon:AddLine(key, Addon.kinds.received, "hi")
    Addon:AddLine(key, Addon.kinds.sent, ("long words "):rep(20))
    Addon:OpenTalk(key)
    local window = Addon.window
    local short, long = window.bubbles[1].frame, window.bubbles[2].frame
    AreEqual(true, long:GetHeight() > short:GetHeight())
    AreEqual(true, long:GetWidth() > short:GetWidth())
    AreEqual(true, long:GetWidth() < window.scroll:GetWidth())
    AreEqual(40, math.floor(window.rows[1].frame:GetHeight() + 0.5))
    Addon:Forget(key)
    Addon:CloseTalk()
    window.frame:Hide()
    Addon:Refresh()
end

function Tests:SavedDataIsLoaded()
    Exists(Addon.db)
    AreEqual(Addon.db.sv, _G[Addon.Global("DB")])
end
--@end-debug@
