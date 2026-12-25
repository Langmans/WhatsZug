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

function Tests:CallsExist()
    Exists(C_Timer.After)
    Exists(C_AddOns.GetAddOnMetadata)
    Exists(Settings.RegisterAddOnCategory)
    Exists(Screenshot)
    Exists(ChatFrameUtil.AddMessageEventFilter)
    Exists(ChatFrameUtil.ProcessMessageEventFilters)
    Exists(ChatFrameUtil.SetLastTellTarget)
    Exists(ChatFrameUtil.SetLastToldTarget)
    Exists(ChatFrameUtil.InsertLink)
    Exists(C_ChatInfo.InChatMessagingLockdown)
    Exists(C_ChatInfo.ReplaceIconAndGroupExpressions)
    Exists(C_ChatInfo.SendChatMessage)
    Exists(C_BattleNet.SendWhisper)
    Exists(C_BattleNet.GetAccountInfoByID)
    Exists(BNet_GetBNetIDAccount)
    Exists(C_FriendList.GetFriendInfo)
    Exists(C_PartyInfo.InviteUnit)
    Exists(UnitTokenFromGUID)
    Exists(GetMaxPlayerLevel)
    Exists(C_Texture.GetAtlasInfo(Addon.Skin.CIRCLE))
    Exists(C_Texture.GetAtlasInfo(Addon.Skin.FRIEND))
    Exists(MenuUtil.CreateContextMenu)
    Exists(C_StringUtil.StripHyperlinks)
    Exists(C_Texture.GetAtlasInfo("common-search-magnifyingglass"))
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
