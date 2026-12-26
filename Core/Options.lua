local addonName, ns = ...

-- The options, in the game's own AddOns settings and in a window of their own (`options` of the
-- slash command): the general page, then Profiles.

---@type Addon
local Addon = ns
local L = Addon.L

-- The entries of AceDBOptions' own Profiles page. AceDBOptions hands every addon the same args
-- table, and other addons write into it, so only these are copied.
local PROFILE_OPTIONS = {
    "desc",
    "descreset",
    "reset",
    "current",
    "choosedesc",
    "new",
    "choose",
    "copydesc",
    "copyfrom",
    "deldesc",
    "delete",
}

-- The options' own window: the size it opens at and the least it can be dragged to. AceGUI's
-- frames are shared between addons, so its own least size comes back when the window closes.
local WINDOW_WIDTH, WINDOW_HEIGHT = 560, 520
local MIN_WIDTH, MIN_HEIGHT = 460, 400
local ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT = 400, 200

-- The AceGUI frames the window has been on, each hooked once.
---@type table<Frame, true>
local hookedFrames = {}

---Gives a frame the window closed on back AceGUI's own least size.
---@param frame Frame
local function ResetBounds(frame)
    frame:SetResizeBounds(ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT)
end

---The Profiles page: AceDBOptions' group with a copy of only its own entries.
---@return table
local function ProfileOptions()
    local shared = LibStub("AceDBOptions-3.0"):GetOptionsTable(Addon.db)
    -- GetOptionsTable always sets args.
    local sharedArgs = shared.args --[[@as table<string, AceConfig.OptionsTable>]]
    ---@type table<string, AceConfig.OptionsTable>
    local args = {}
    for _, key in ipairs(PROFILE_OPTIONS) do
        args[key] = sharedArgs[key]
    end
    return { type = "group", name = shared.name, desc = shared.desc, handler = shared.handler, order = 100, args = args }
end

---A setting bound to the profile field of its own key.
---@param option table an AceConfig option without get and set
---@return table
local function Setting(option)
    ---@param info table AceConfig's info; its last entry is the option's key
    ---@return GameValue
    option.get = function(info)
        local profile = Addon.db.profile --[[@as table<string, GameValue>]]
        return profile[info[#info]]
    end
    ---@param info table
    ---@param value GameValue
    option.set = function(info, value)
        local profile = Addon.db.profile --[[@as table<string, GameValue>]]
        profile[info[#info]] = value
        Addon:ApplySettings()
    end
    return option
end

---The settings of the general page.
---@return table<string, table>
local function GeneralOptions()
    return {
        desc = { type = "description", name = C_AddOns.GetAddOnMetadata(Addon.NAME, "Notes"), order = 1 },
        hide = Setting({ type = "toggle", name = L.HIDE, desc = L.HIDE_DESC, order = 2, width = "double" }),
        open = Setting({
            type = "select",
            name = L.OPEN,
            order = 3,
            values = { always = L.OPEN_ALWAYS, peace = L.OPEN_PEACE, never = L.OPEN_NEVER },
            sorting = { "always", "peace", "never" },
        }),
        takeover = Setting({
            type = "toggle",
            name = L.TAKEOVER,
            desc = L.TAKEOVER_DESC,
            order = 3.5,
            width = "double",
        }),
        keep = Setting({
            type = "select",
            name = L.KEEP,
            desc = L.KEEP_DESC,
            order = 4,
            values = {
                session = L.KEEP_SESSION,
                week = L.KEEP_WEEK,
                month = L.KEEP_MONTH,
                year = L.KEEP_YEAR,
                always = L.KEEP_ALWAYS,
            },
            sorting = { "session", "week", "month", "year", "always" },
        }),
        sound = Setting({
            type = "toggle",
            name = L.SOUND,
            desc = L.SOUND_DESC,
            order = 5,
            ---@return boolean
            disabled = function()
                return not Addon.db.profile.hide
            end,
        }),
        minimap = {
            type = "toggle",
            name = L.MINIMAP,
            order = 6,
            ---@return boolean
            get = function()
                return not Addon.db.profile.minimap.hide
            end,
            ---@param _ table AceConfig's info
            ---@param on boolean
            set = function(_, on)
                local profile = Addon.db.profile --[[@as AddonProfile]]
                profile.minimap.hide = not on
                Addon:ApplySettings()
            end,
        },
        readDelay = Setting({
            type = "range",
            name = L.READ_DELAY,
            desc = L.READ_DELAY_DESC,
            order = 6.5,
            min = 0,
            max = 30,
            step = 1,
        }),
        fontSize = Setting({ type = "range", name = L.FONT_SIZE, order = 7, min = 8, max = 20, step = 1 }),
        bubbles = Setting({ type = "toggle", name = L.BUBBLES, desc = L.BUBBLES_DESC, order = 7.5 }),
        join = Setting({ type = "toggle", name = L.JOIN, desc = L.JOIN_DESC, order = 7.6 }),
        levels = Setting({ type = "toggle", name = L.LEVELS, desc = L.LEVELS_DESC, order = 7.7 }),
        realNames = Setting({ type = "toggle", name = L.REAL_NAMES, desc = L.REAL_NAMES_DESC, order = 7.8 }),
        elvui = Setting({ type = "toggle", name = L.ELVUI, desc = L.ELVUI_DESC, order = 8 }),
        balloon = Setting({
            type = "select",
            name = L.BALLOON,
            desc = L.BALLOON_DESC,
            order = 8.1,
            values = { new = L.BALLOON_NEW, always = L.BALLOON_ALWAYS, never = L.BALLOON_NEVER },
            sorting = { "new", "always", "never" },
        }),
        balloonDigits = Setting({
            type = "range",
            name = L.BALLOON_DIGITS,
            desc = L.BALLOON_DIGITS_DESC,
            order = 8.2,
            min = 1,
            max = 3,
            step = 1,
        }),
        balloonBlink = Setting({ type = "toggle", name = L.BALLOON_BLINK, order = 8.3 }),
        glance = Setting({
            type = "range",
            name = L.GLANCE,
            desc = L.GLANCE_DESC,
            order = 8.4,
            min = 0,
            max = 20,
            step = 1,
        }),
        showAutomatic = Setting({
            type = "toggle",
            name = L.AUTOMATIC_SHOW,
            desc = L.AUTOMATIC_SHOW_DESC,
            order = 9,
            width = "double",
        }),
        automatic = Setting({
            type = "input",
            name = L.AUTOMATIC,
            desc = L.AUTOMATIC_DESC,
            order = 10,
            multiline = 6,
            width = "full",
        }),
        wipe = {
            type = "execute",
            name = L.WIPE,
            order = 11,
            confirm = true,
            confirmText = L.WIPE_CONFIRM,
            func = function()
                Addon:ForgetAll()
                Addon:CloseTalk()
                Addon:Refresh()
            end,
        },
        -- Only in a copy straight from the repository (Core\Dev.lua).
        dev = Addon.DevOptions and Addon:DevOptions() or nil,
    }
end

---@return table
function Addon:GetOptionsTable()
    return {
        type = "group",
        name = addonName,
        childGroups = "tab",
        args = {
            general = {
                type = "group",
                name = L.GENERAL,
                order = 1,
                args = GeneralOptions(),
            },
            profiles = ProfileOptions(),
        },
    }
end

function Addon:SetupOptions()
    LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, function()
        return self:GetOptionsTable()
    end)
    local dialog = LibStub("AceConfigDialog-3.0")
    dialog:SetDefaultSize(addonName, WINDOW_WIDTH, WINDOW_HEIGHT)
    dialog:AddToBlizOptions(addonName, addonName, nil, "general")
    -- Every other tab becomes a page under it, in the window's order.
    ---@type table<string, { name: string, order: number }>
    local tabs = self:GetOptionsTable().args
    ---@type string[]
    local keys = {}
    for key in pairs(tabs) do
        if key ~= "general" then keys[#keys + 1] = key end
    end
    ---@param a string
    ---@param b string
    table.sort(keys, function(a, b)
        return tabs[a].order < tabs[b].order
    end)
    for _, key in ipairs(keys) do
        dialog:AddToBlizOptions(addonName, tabs[key].name, addonName, key)
    end
end

---Opens the options in their own window, which can be moved and resized, or closes it when open.
function Addon:OpenOptions()
    local dialog = LibStub("AceConfigDialog-3.0")
    if dialog.OpenFrames[addonName] then
        dialog:Close(addonName)
        return
    end
    dialog:Open(addonName)
    local frame = dialog.OpenFrames[addonName].frame --[[@as Frame]]
    frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
    if not hookedFrames[frame] then
        hookedFrames[frame] = true
        frame:HookScript("OnHide", ResetBounds)
    end
end
