local _, ns = ...

-- Whispering starts here rather than in the chat: Whisper in a player's menu, and the game's reply keys. Both are
-- caught before the chat's own box opens. That box is never touched: what an addon writes to it stays, and the
-- game then refuses the player's own messages while chat is restricted (boss fights, PvP).

---@type Addon
local Addon = ns
local IsSecret = Addon.IsSecret

-- The game's key bindings, and the conversation each opens. Without one the key stays the game's: it hides the
-- name, or the whisper was left to the chat, as a game master's is.
---@type table<string, fun(): string?>
local COMMANDS = {
    -- Who whispered last.
    REPLY = function()
        ---@type string?, string?
        local name, kind = ChatFrameUtil.GetLastTellTarget()
        if IsSecret(name) or not name then return end
        local key = Addon.KeyOf(name, kind == "BN_WHISPER" and BNet_GetBNetIDAccount(name) or nil)
        return key and Addon:Talk(key) and key or nil
    end,
    -- Whom the player whispered last.
    REPLY2 = function()
        return Addon.lastTold
    end,
}

-- A button for each command, which its keys click.
---@type table<string, Button>
local buttons = {}
-- The keys that are ours now, as one text.
---@type string?
local bound
-- From right before a fight, when key bindings can still change, until after it.
local fighting = false

---Whether a conversation can start here now: the game takes no whispers from addons while chat is restricted.
---@return boolean
local function Free()
    return Addon.db.profile.takeover and not InCombatLockdown() and not C_ChatInfo.InChatMessagingLockdown()
end

---Lets the reply keys click our buttons, or gives them back to the game.
function Addon:ApplyReplyKeys()
    if InCombatLockdown() then return end
    ---@type string[]
    local wanted = {}
    if Free() and not fighting then
        for command, find in pairs(COMMANDS) do
            if find() then
                for _, key in ipairs({ GetBindingKey(command) }) do
                    wanted[#wanted + 1] = command .. " " .. key
                end
            end
        end
    end
    table.sort(wanted)
    local all = table.concat(wanted, "\n")
    -- Changing them calls this again, through UPDATE_BINDINGS.
    if all == bound then return end
    bound = all
    for _, button in pairs(buttons) do
        ClearOverrideBindings(button)
    end
    for _, pair in ipairs(wanted) do
        local command, key = strsplit(" ", pair, 2)
        local button = buttons[command]
        SetOverrideBindingClick(button, false, key, button:GetName() --[[@as string]])
    end
end

---The conversation a player's menu is about; nil when the game hides the name or does not know the friend.
---@param context UnitPopupContextData
---@return string?
local function KeyOfMenu(context)
    local name = context.name
    if IsSecret(name) or not name then return end
    local account = context.bnetIDAccount
    local place = context.playerLocation
    if not account and place and place:IsBattleNetGUID() then
        if not context.accountInfo then return end
        account = context.accountInfo.bnetAccountID
    end
    if account then return Addon.KeyOf(name, account) end
    return Addon.KeyOf(UnitPopupSharedUtil.GetFullPlayerName(context))
end

---Makes Whisper open the conversation, wherever it is in the menu.
---@param description ElementMenuDescriptionProxy|RootMenuDescriptionProxy
---@param key string
local function TakeWhisper(description, key)
    for _, entry in description:EnumerateElementDescriptions() do
        if MenuUtil.GetElementText(entry) == WHISPER then
            entry:SetResponder(function()
                Addon:OpenTalk(key, true)
            end)
        end
        TakeWhisper(entry, key)
    end
end

---@param _ Frame
---@param description RootMenuDescriptionProxy
---@param context UnitPopupContextData?
local function OnMenu(_, description, context)
    local key = context and Free() and KeyOfMenu(context)
    if key then TakeWhisper(description, key) end
end

local function ApplyReplyKeys()
    Addon:ApplyReplyKeys()
end

---Looks at the reply keys again a frame later, when the game is done with what is going on now.
function Addon.ReplyKeysSoon()
    C_Timer.After(0, ApplyReplyKeys)
end

function Addon:SetupTakeover()
    bound, fighting = nil, false
    self.lastTold = nil
    for which in
        pairs(UnitPopupMenus --[[@as table<string, table>]])
    do
        Menu.ModifyMenu("MENU_UNIT_" .. which, OnMenu)
    end
    for command, find in pairs(COMMANDS) do
        -- Clicked as the key comes up, so its letter does not end up in the box.
        local button = CreateFrame("Button", self.Global(command), UIParent) --[[@as Button]]
        button:SetScript("OnClick", function()
            local key = find()
            if key then self:OpenTalk(key, true) end
        end)
        buttons[command] = button
    end
    self:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        fighting = true
        self:ApplyReplyKeys()
    end)
    self:RegisterEvent("PLAYER_ENTERING_WORLD", "ApplyReplyKeys")
    self:RegisterEvent("UPDATE_BINDINGS", "ApplyReplyKeys")
    -- It comes before the restriction itself does.
    self:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", self.ReplyKeysSoon)
end

---After a fight.
function Addon:FreeReplyKeys()
    fighting = false
    self:ApplyReplyKeys()
end
