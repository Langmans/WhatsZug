local _, ns = ...

-- The window: a tab per conversation on the left, the newest on top, the open one on the right with a box to
-- type in.

---@type Addon
local Addon = ns
local L, Skin = Addon.L, Addon.Skin

local PAD, LIST_WIDTH, ROW, BOX = 8, 170, 40, 24
local HEADER = 36
local ICON = 26
-- The marks of a pinned or muted conversation.
local MARK = 11
local MIN_WIDTH, MIN_HEIGHT = 420, 260
-- How far one turn of the wheel goes in a conversation.
local WHEEL = 40
-- The most letters in the box: some eight whispers.
local MOST_LETTERS = 2000

---@type AddonWindow
local window

-- What was typed and not sent yet, by conversation.
---@type table<string, string>
local drafts = {}

---The last line to be seen of a conversation, as the list shows it.
---@param talk AddonTalk
---@return string
local function Preview(talk)
    for index = #talk.lines, 1, -1 do
        local line = talk.lines[index]
        if Addon:Shows(line) then return line.shown or line.text end
    end
    return ""
end

---Scrolls the conversation, no further than it goes.
---@param offset number
local function ScrollTo(offset)
    local most = math.max(0, window.page:GetHeight() - window.scroll:GetHeight())
    window.scroll:SetVerticalScroll(math.max(0, math.min(offset, most)))
    window.atEnd = offset >= most
    local talk = window.key and Addon:Talk(window.key)
    local unread = talk and talk.unread or 0
    window.jump:SetShown(not window.atEnd)
    window.jump.label:SetText(unread > 0 and L.NEW:format(unread) or L.NEWEST)
end

---The open conversation while its end is in view of a player who is there, and something in it is new.
---@return AddonTalk?
local function BeingRead()
    if not window.key or not window.atEnd or not window.frame:IsShown() or Addon.IsAway() then return end
    if window.finding then return end
    local talk = Addon:Talk(window.key)
    return talk and talk.unread > 0 and talk or nil
end

---Counts the open conversation as read once its end was in view for a while; one more whisper, or looking
---away, starts the time over.
local function WaitToRead()
    local talk = BeingRead()
    local count = talk and talk.unread
    if window.reading == talk and window.readingCount == count then return end
    window.reading, window.readingCount = talk, count
    window.turn = window.turn + 1
    if not talk then return end
    local turn = window.turn
    C_Timer.After(Addon.db.profile.readDelay, function()
        if turn ~= window.turn or BeingRead() ~= talk then return end
        talk.unread = 0
        Addon:Refresh()
    end)
end

---The first line of a conversation that is new.
---@param talk AddonTalk
---@return AddonLine?
local function FirstNew(talk)
    local left = talk.unread
    for index = #talk.lines, 1, -1 do
        local line = talk.lines[index]
        if line.kind == Addon.kinds.received and not line.automatic and not line.joined then left = left - 1 end
        if left == 0 then return line end
    end
end

---@param row AddonRow
local function OpenMenu(row)
    local key = row.key
    ---@param _ Frame
    ---@param menu RootMenuDescriptionProxy
    MenuUtil.CreateContextMenu(row.frame, function(_, menu)
        menu:CreateTitle(row.name:GetText() or "")
        if not Addon.FriendTag(key) then
            menu:CreateButton(L.INVITE, function()
                C_PartyInfo.InviteUnit(key)
            end)
        end
        local talk = Addon:Talk(key) --[[@as AddonTalk]]
        menu:CreateButton(talk.pinned and L.UNPIN or L.PIN, function()
            talk.pinned = not talk.pinned or nil
            Addon:Refresh()
        end)
        menu:CreateButton(talk.muted and L.UNMUTE or L.MUTE, function()
            talk.muted = not talk.muted or nil
            Addon:Refresh()
        end)
        menu:CreateButton(L.DELETE, function()
            Addon:Forget(key)
            if window.key == key then Addon:CloseTalk() end
            Addon:Refresh()
        end)
    end)
end

---@param index number
---@return AddonRow
local function Row(index)
    local row = window.rows[index]
    if row then return row end
    local frame = CreateFrame("Button", nil, window.list) --[[@as Button]]
    frame:SetSize(LIST_WIDTH, ROW)
    frame:SetPoint("TOPLEFT", 0, -(index - 1) * ROW)
    frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local back = frame:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ICON, ICON)
    icon:SetPoint("LEFT", 5, 0)
    local level = Skin.Level(frame, icon)
    local clock = Skin.Text(frame, 9)
    clock:SetPoint("TOPRIGHT", -5, -7)
    clock:SetTextColor(0.55, 0.55, 0.55)
    local name = Skin.Text(frame, 12)
    name:SetPoint("TOPLEFT", ICON + 11, -6)
    name:SetWidth(LIST_WIDTH - ICON - 11 - 38)
    local unread = Skin.Text(frame, 11)
    unread:SetPoint("BOTTOMRIGHT", -5, 7)
    unread:SetTextColor(Skin.Accent())
    local preview = Skin.Text(frame, 10)
    preview:SetPoint("BOTTOMLEFT", ICON + 11, 7)
    preview:SetTextColor(0.65, 0.65, 0.65)
    local pin = frame:CreateTexture(nil, "ARTWORK")
    pin:SetSize(MARK, MARK)
    pin:SetAtlas(Skin.PIN)
    local mute = frame:CreateTexture(nil, "ARTWORK")
    mute:SetSize(MARK, MARK)
    mute:SetTexture(Skin.MUTE)
    row = {
        frame = frame,
        back = back,
        icon = icon,
        level = level,
        name = name,
        clock = clock,
        unread = unread,
        preview = preview,
        pin = pin,
        mute = mute,
        key = "",
    }
    ---@param _ Frame
    ---@param button string
    frame:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            OpenMenu(row)
        else
            Addon:OpenTalk(row.key, true)
        end
    end)
    window.rows[index] = row
    return row
end

---Puts the class icon with the level on it, or what a Battle.net friend plays. The level is left out while both are at
---the top: it says nothing then.
---@param icon Texture
---@param level AddonLevel
---@param key string?
---@param talk AddonTalk?
local function SetIcon(icon, level, key, talk)
    local tag = talk and key and Addon.FriendTag(key)
    if tag then
        Skin.GameIcon(icon, Addon.FriendProgram(tag))
    else
        Skin.ClassIcon(icon, talk and talk.class)
    end
    local value = talk and talk.class and Addon.db.profile.levels and talk.level or nil
    local top = GetMaxPlayerLevel()
    if value and value >= top and UnitLevel("player") >= top then value = nil end
    Skin.SetLevel(level, value)
end

---A name in its class's colour, the last name in grey.
---@param text FontString
---@param key string
---@param talk AddonTalk
function Addon.SetName(text, key, talk)
    local color = RAID_CLASS_COLORS[talk.class or ""] --[[@as ColorMixin?]]
    text:SetText((Addon:ShownName(key, talk):gsub(" (.+)", " |cff8c8c8c%1|r")))
    if color then
        text:SetTextColor(color.r, color.g, color.b)
    else
        text:SetTextColor(1, 1, 1)
    end
end

---Puts the marks left of how many are new, and gives what was said last the room that is left.
---@param row AddonRow
---@param talk AddonTalk
local function SetMarks(row, talk)
    row.pin:SetShown(talk.pinned == true)
    row.mute:SetShown(talk.muted == true)
    local right = 26
    for _, mark in ipairs({ row.pin, row.mute }) do
        if mark:IsShown() then
            mark:ClearAllPoints()
            mark:SetPoint("BOTTOMRIGHT", -right, 7)
            right = right + MARK + 1
        end
    end
    row.preview:SetWidth(LIST_WIDTH - ICON - 11 - right)
end

local function DrawList()
    local keys = Addon:List(window.key)
    local fit = math.max(1, math.floor(window.list:GetHeight() / ROW))
    window.first = math.max(0, math.min(window.first, #keys - fit))
    local shown = math.min(fit, #keys)
    for index = 1, shown do
        local row, key = Row(index), keys[window.first + index]
        local talk = Addon:Talk(key) --[[@as AddonTalk]]
        row.key = key
        Addon.SetName(row.name, key, talk)
        SetIcon(row.icon, row.level, key, talk)
        row.preview:SetText(Preview(talk))
        SetMarks(row, talk)
        row.clock:SetText(talk.last > 0 and date("%H:%M", talk.last) --[[@as string]] or "")
        row.unread:SetText(talk.unread > 0 and tostring(talk.unread) or "")
        local r, g, b = Skin.Accent()
        row.back:SetColorTexture(r, g, b, key == window.key and 0.18 or 0)
        row.frame:Show()
    end
    for index = shown + 1, #window.rows do
        window.rows[index].frame:Hide()
    end
end

---The button that shows or hides what addons sent, while there is any.
---@param talk AddonTalk?
local function DrawAutomatic(talk)
    local count = 0
    for _, line in ipairs(talk and talk.lines or {}) do
        if line.automatic and not line.joined then count = count + 1 end
    end
    window.automatic:SetShown(count > 0)
    local text = Addon.db.profile.showAutomatic and L.HIDE_AUTOMATIC or L.SHOW_AUTOMATIC
    window.automatic.label:SetText(text:format(count))
    window.automatic:SetWidth(window.automatic.label:GetUnboundedStringWidth() + 4)
end

---Who the open conversation is with, and how they are now.
---@param talk AddonTalk?
local function DrawWho(talk)
    if talk then
        local key = window.key --[[@as string]]
        Addon.SetName(window.title, key, talk)
        local status, level = Addon:Status(key)
        window.status:SetText(status)
        talk.level = level or talk.level
    end
    SetIcon(window.icon, window.level, window.key, talk)
end

local FRIENDS_WAIT = 0.5 -- seconds, to draw a burst of changes once
local friendsPending = false

---Draws only who everybody is: Battle.net tells of many changes at once, and what was said stays as it is.
local function DrawFriends()
    friendsPending = false
    if not window.frame:IsShown() then return end
    DrawWho(window.key and Addon:Talk(window.key) or nil)
    DrawList()
end

---Draws the window anew, while it is open.
function Addon:Refresh()
    if window.frame:IsShown() then
        local talk = window.key and self:Talk(window.key) or nil
        -- Once read, the line stays until the player leaves.
        if talk and talk.unread > 0 then window.firstNew = FirstNew(talk) end
        DrawWho(talk)
        window.title:SetShown(talk ~= nil and not window.find:IsShown())
        window.status:SetShown(talk ~= nil and not window.find:IsShown())
        window.finder:SetShown(talk ~= nil)
        window.entry:SetShown(talk ~= nil)
        window.empty:SetShown(talk == nil)
        DrawAutomatic(talk)
        DrawList()
        self:DrawTalk(window, talk)
        local goal = window.targetAt or window.toNew and window.newAt
        if goal then
            ScrollTo(goal)
        else
            ScrollTo(window.atEnd and math.huge or window.scroll:GetVerticalScroll())
        end
        window.toNew, window.target = false, nil
        WaitToRead()
    end
    self:UpdateBalloon()
    self:UpdateBroker()
end

---Leaves the open conversation, and keeps what was typed for it.
function Addon:CloseTalk()
    if window.key then drafts[window.key] = window.entry:GetText() end
    window.key, window.firstNew = nil, nil
    window.atEnd = true
    Addon.ForgetRecalled()
    self:StopFinding()
end

---Opens the window at a conversation, made if there is none yet.
---@param key string
---@param focus boolean? the player asked for it: start typing
function Addon:OpenTalk(key, focus)
    if key ~= window.key then
        self:CloseTalk()
        self:MakeTalk(key)
        window.key, window.toNew = key, true
        window.entry:SetText(drafts[key] or "")
    end
    window.minimized = false
    if not window.frame:IsShown() then window.toNew = true end
    window.frame:Show()
    self:Refresh()
    if focus then window.entry:SetFocus() end
end

---The first conversation in the list with something new, that is not muted.
---@return string?
local function FirstUnread()
    for _, key in ipairs(Addon:List()) do
        local talk = Addon:Talk(key) --[[@as AddonTalk]]
        if talk.unread > 0 and not talk.muted then return key end
    end
end

---Opens the window, at what is new if anything is, or closes it.
function Addon:ToggleWindow()
    if window.frame:IsShown() then
        window.frame:Hide()
        return
    end
    window.minimized, window.toNew = false, true
    window.frame:Show()
    local key = FirstUnread()
    if key then
        self:OpenTalk(key)
    else
        self:Refresh()
    end
end

---Closes the window down to its balloon, until the player opens it again.
function Addon:MinimizeWindow()
    window.minimized = true
    window.frame:Hide()
end

---A whisper came in, or the player sent one: opens the window if the settings want that now.
---@param key string
---@param sent boolean
function Addon:Arrived(key, sent)
    local open = self.db.profile.open --[[@as string]]
    local shown = window.frame:IsShown()
    if
        not shown and (open == "never" or window.minimized or open == "peace" and (InCombatLockdown() or self.IsBusy()))
    then
        window.waiting = open == "peace" and not window.minimized and key or nil
        return
    end
    if sent then
        window.firstNew, window.atEnd = nil, true
        self:StopFinding()
    end
    if sent or not shown then self:OpenTalk(key) end
end

---Opens the window at what came in while it had to stay closed, if that is over.
local function CatchUp()
    if InCombatLockdown() or Addon.IsBusy() then return end
    local key = window.waiting
    window.waiting = nil
    if key and not window.frame:IsShown() then Addon:OpenTalk(key) end
end

---Opens a conversation with somebody by name, written as the game does. A first name or BattleTag will do for who is known.
---@param name string
function Addon:StartTalk(name)
    name = strtrim(name)
    if name == "" then return end
    name = self.CharacterKey(name):lower():gsub("^%l", string.upper):gsub(" %l", string.upper)
    if not self:Talk(name) then name = self.FindKey(name) or name end
    self:OpenTalk(name, true)
end

---Sizes the inside after the window.
local function Layout()
    local width, height = window.frame:GetSize()
    window.list:SetSize(LIST_WIDTH, height - 3 * PAD - BOX)
    local page = width - LIST_WIDTH - 3 * PAD
    window.scroll:SetSize(page, height - HEADER - 3 * PAD - BOX)
    window.title:SetWidth(page - ICON - 6 - 74)
    window.status:SetWidth(page - ICON - 6 - 110)
end

---Puts the window where, and as large as, the player left it.
local function Place()
    local saved = Addon.db.profile.window --[[@as AddonPlace]]
    window.frame:SetSize(saved.width, saved.height)
    window.frame:ClearAllPoints()
    window.frame:SetPoint(saved.point, UIParent, saved.relPoint, saved.x, saved.y)
    Layout()
end

local function SavePlace()
    window.frame:StopMovingOrSizing()
    local saved = Addon.db.profile.window --[[@as AddonPlace]]
    local point, _, relPoint, x, y = window.frame:GetPoint(1)
    saved.point, saved.relPoint, saved.x, saved.y = point, relPoint, x, y
    saved.width, saved.height = window.frame:GetSize()
    Layout()
    Addon:Refresh()
end

---@param frame Frame
local function MakeMovable(frame)
    frame:SetMovable(true)
    frame:SetResizable(true)
    frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    frame:SetScript("OnDragStop", SavePlace)
    local grip = CreateFrame("Button", nil, frame) --[[@as Button]]
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", -1, 1)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown", function()
        frame:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnMouseUp", SavePlace)
    window.grip = grip
end

---The left side: a box for a name, and the conversations.
---@param frame Frame
local function MakeList(frame)
    local search = Skin.EditBox(frame)
    search:SetPoint("TOPLEFT", PAD, -PAD)
    search:SetSize(LIST_WIDTH, BOX)
    local hint = Skin.Text(search, 11)
    hint:SetPoint("LEFT", 6, 0)
    hint:SetTextColor(0.5, 0.5, 0.5)
    hint:SetText(L.SEARCH)
    search:SetScript("OnTextChanged", function()
        hint:SetShown(search:GetText() == "")
    end)
    search:SetScript("OnEnterPressed", function()
        local name = search:GetText()
        search:SetText("")
        search:ClearFocus()
        Addon:StartTalk(name)
    end)
    search:SetScript("OnEscapePressed", function()
        search:ClearFocus()
    end)
    window.search = search
    local list = CreateFrame("Frame", nil, frame)
    list:SetPoint("TOPLEFT", PAD, -(PAD + BOX + PAD))
    list:EnableMouseWheel(true)
    ---@param _ Frame
    ---@param delta number
    list:SetScript("OnMouseWheel", function(_, delta)
        window.first = window.first - delta
        DrawList()
    end)
    window.list = list
end

---The top of the right side: who it is with.
---@param frame Frame
---@param left number
local function MakeHeader(frame, left)
    window.icon = frame:CreateTexture(nil, "ARTWORK")
    window.icon:SetSize(ICON, ICON)
    window.icon:SetPoint("TOPLEFT", left, -PAD)
    window.level = Skin.Level(frame, window.icon)
    window.title = Skin.Text(frame, 14)
    window.title:SetPoint("TOPLEFT", left + ICON + 6, -PAD)
    window.status = Skin.Text(frame, 10)
    window.status:SetPoint("TOPLEFT", window.title, "BOTTOMLEFT", 0, -2)
    window.status:SetTextColor(0.65, 0.65, 0.65)
    local close = Skin.CloseButton(frame)
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function()
        frame:Hide()
    end)
    window.close = close
    local minimize = CreateFrame("Button", nil, frame) --[[@as AddonLabelButton]]
    minimize:SetSize(20, 20)
    minimize:SetPoint("RIGHT", close, "LEFT")
    minimize.label = Skin.Text(minimize, 18)
    minimize.label:SetPoint("CENTER")
    minimize.label:SetText("_")
    minimize:SetScript("OnClick", function()
        Addon:MinimizeWindow()
    end)
    window.minimize = minimize
    Addon:MakeFind(frame, window, minimize)
    local automatic = CreateFrame("Button", nil, frame) --[[@as AddonLabelButton]]
    automatic:SetHeight(14)
    automatic:SetPoint("TOPRIGHT", -PAD, -PAD - 18)
    automatic.label = Skin.Text(automatic, 10)
    automatic.label:SetPoint("RIGHT")
    automatic.label:SetTextColor(Skin.Accent())
    automatic:SetScript("OnClick", function()
        local profile = Addon.db.profile --[[@as AddonProfile]]
        profile.showAutomatic = not profile.showAutomatic
        Addon:Refresh()
    end)
    window.automatic = automatic
end

---The rest of the right side: the conversation and the box to type in.
---@param frame Frame
---@param left number
local function MakePage(frame, left)
    local entry = Skin.EditBox(frame)
    entry:SetPoint("BOTTOMLEFT", left, PAD)
    entry:SetPoint("BOTTOMRIGHT", -PAD - 10, PAD)
    entry:SetHeight(BOX)
    entry:SetMaxLetters(MOST_LETTERS)
    entry:SetText("")
    window.parts = Skin.Text(entry, 10)
    window.parts:SetPoint("BOTTOMRIGHT", entry, "TOPRIGHT", 0, 1)
    window.parts:SetTextColor(Skin.Accent())
    window.parts:SetText("")
    entry:SetScript("OnTextChanged", function()
        local count = #Addon.Split(strtrim(entry:GetText()), Addon.MOST_BYTES)
        window.parts:SetText(count > 1 and L.PARTS:format(count) or "")
    end)
    entry:SetScript("OnEnterPressed", function()
        if
            Addon:Send(window.key --[[@as string]], entry:GetText())
        then
            entry:SetText("")
            Addon.ForgetRecalled()
        end
    end)
    ---@param _ EditBox
    ---@param key string
    entry:SetScript("OnArrowPressed", function(_, key)
        Addon:Recall(key)
    end)
    entry:SetScript("OnEscapePressed", function()
        entry:ClearFocus()
    end)
    window.entry = entry
    local scroll = CreateFrame("ScrollFrame", nil, frame) --[[@as ScrollFrame]]
    scroll:SetPoint("TOPLEFT", left, -PAD - HEADER)
    scroll:EnableMouseWheel(true)
    ---@param _ Frame
    ---@param delta number
    scroll:SetScript("OnMouseWheel", function(_, delta)
        ScrollTo(scroll:GetVerticalScroll() - delta * WHEEL)
        WaitToRead()
    end)
    window.scroll = scroll
    window.page = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(window.page)
    local jump = CreateFrame("Button", nil, frame, "BackdropTemplate") --[[@as AddonLabelButton]]
    jump:SetSize(70, 18)
    jump:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", -4, 4)
    -- Above the bubbles.
    jump:SetFrameStrata("DIALOG")
    Skin.Fill(jump, 0.1, 0.1, 0.1, 0.95)
    jump.label = Skin.Text(jump, 10)
    jump.label:SetPoint("CENTER")
    jump.label:SetTextColor(Skin.Accent())
    jump:SetScript("OnClick", function()
        ScrollTo(math.huge)
        WaitToRead()
    end)
    jump:Hide()
    window.jump = jump
    window.rule = window.page:CreateTexture(nil, "ARTWORK")
    window.rule:SetHeight(1)
    window.rule:SetColorTexture(Skin.Accent())
    window.empty = Skin.Text(frame, 12)
    window.empty:SetPoint("CENTER", scroll)
    window.empty:SetText(L.EMPTY)
end

---Puts the settings into effect, after a change or another profile.
function Addon:ApplySettings()
    Place()
    self:ApplyMinimapButton()
    self:PlaceBalloon()
    self:ApplyReplyKeys()
    self:Refresh()
end

function Addon:SetupWindow()
    wipe(drafts)
    local name = self.Global("Window")
    local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:Hide()
    Skin.Panel(frame)
    table.insert(UISpecialFrames, name)
    window = { frame = frame, rows = {}, bubbles = {}, marks = {}, first = 0, turn = 0, atEnd = true } --[[@as AddonWindow]]
    self.window = window
    frame:SetScript("OnShow", function()
        window.waiting = nil
    end)
    -- The balloon takes over, also after Escape.
    frame:SetScript("OnHide", function()
        window.firstNew, window.atEnd = nil, true
        self:StopFinding()
        WaitToRead()
        self:UpdateBalloon()
    end)
    MakeMovable(frame)
    MakeList(frame)
    MakeHeader(frame, PAD + LIST_WIDTH + PAD)
    MakePage(frame, PAD + LIST_WIDTH + PAD)
    Place()
    -- A shift-clicked item goes where the player is typing.
    ---@param link string
    hooksecurefunc(ChatFrameUtil, "InsertLink", function(link)
        if link and window.entry:HasFocus() then window.entry:Insert(link) end
    end)
    self:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        self:FreeReplyKeys()
        CatchUp()
    end)
    ---@param _ string
    ---@param unit string
    self:RegisterEvent("PLAYER_FLAGS_CHANGED", function(_, unit)
        if unit ~= "player" then return end
        CatchUp()
        self:Refresh()
    end)
    self:RegisterEvent("BN_FRIEND_INFO_CHANGED", function()
        if friendsPending or not window.frame:IsShown() then return end
        friendsPending = true
        C_Timer.After(FRIENDS_WAIT, DrawFriends)
    end)
    for _, change in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
        self.db.RegisterCallback(self, change, "ApplySettings")
    end
end
