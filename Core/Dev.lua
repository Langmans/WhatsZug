--@debug@
local _, ns = ...

-- Screenshots for development: the first time each kind of moment from the in-game checks happens,
-- a grey chat line says which, then one screenshot. The whole file is a --@debug@ block, so only a
-- copy straight from the repository has it; off until switched on, English only. A new kind is a
-- hook on one of the addon's own methods (or its messages) that calls Notice, then Flush.

---@type Addon
local Addon = ns

local SHOT_DELAY = 0.3 -- seconds for the game to draw what changed before the screenshot
local SHOT_GAP = 2 -- seconds at least between two screenshots
local WHOLE = 255 -- the longest whisper the game sends
local lastShot = -SHOT_GAP
-- The kinds noticed in the moment being looked at, for one screenshot together.
---@type string[]
local pending = {}

---The saved development data, made on first use.
---@return AddonDevData
local function Dev()
    local global = Addon.db.global
    global.dev = global.dev or { on = false, shots = {} }
    return global.dev
end

---The screenshot itself. C_Timer.After takes only a Lua function, not the client's Screenshot.
local function TakeScreenshot()
    Screenshot()
end

---Notes a kind for this moment's screenshot, when switched on and not shot yet.
---@param kind string
local function Notice(kind)
    local dev = Dev()
    if not dev.on or dev.shots[kind] then return end
    pending[#pending + 1] = kind
end

---One screenshot for the kinds noticed, each said in chat first. Within SHOT_GAP of the last one
---there is none, and the kinds stay unmarked, so they are shot the next time.
local function Flush()
    if #pending == 0 then return end
    if GetTime() - lastShot < SHOT_GAP then
        wipe(pending)
        return
    end
    local shots = Dev().shots
    for _, kind in ipairs(pending) do
        shots[kind] = date("%Y-%m-%d %H:%M:%S")
        print("|cff888888[" .. Addon.NAME .. " dev] " .. kind .. "|r")
        Addon.Log("dev", kind)
    end
    wipe(pending)
    lastShot = GetTime()
    C_Timer.After(SHOT_DELAY, TakeScreenshot)
end

hooksecurefunc(Addon, "OpenOptions", function()
    if not LibStub("AceConfigDialog-3.0").OpenFrames[Addon.NAME] then return end
    Notice("options window")
    Flush()
end)

hooksecurefunc(Addon, "Refresh", function()
    local window = Addon.window
    if window.frame:IsShown() then
        Notice(window.key and "a conversation" or "no conversation open")
        if window.newAt then Notice("the line New") end
        if window.automatic:IsShown() then Notice("whispers by addons") end
        for _, key in ipairs(Addon:List(window.key)) do
            local talk = Addon:Talk(key) --[[@as AddonTalk]]
            if talk.pinned or talk.muted then
                Notice("a pinned or muted conversation")
                break
            end
        end
    elseif Addon:Unread() > 0 then
        Notice(InCombatLockdown() and "a whisper in a fight" or "a whisper, the window shut")
    end
    Flush()
end)

---@param _ Addon
---@param __ string
---@param text string
hooksecurefunc(Addon, "Send", function(_, __, text)
    if #text <= WHOLE then return end
    Notice("a message in parts")
    Flush()
end)

hooksecurefunc(Addon, "ShowGlance", function()
    if not Addon.glance.frame:IsShown() then return end
    Notice("the preview beside the balloon")
    Flush()
end)

hooksecurefunc(Addon, "MinimizeWindow", function()
    Notice("shrunk to the balloon")
    Flush()
end)

---The switch and the forget button, a box on the general options page.
---@return table
function Addon:DevOptions()
    return {
        type = "group",
        inline = true,
        name = "Development",
        order = 100,
        args = {
            on = {
                type = "toggle",
                name = "Dev screenshots",
                desc = "A screenshot the first time each kind of moment from the in-game checks happens. Repository copies only.",
                order = 1,
                get = function()
                    return Dev().on
                end,
                ---@param _ table AceConfig's info
                ---@param value boolean
                set = function(_, value)
                    Dev().on = value
                end,
            },
            forget = {
                type = "execute",
                name = "Forget the screenshots taken",
                order = 2,
                func = function()
                    wipe(Dev().shots)
                end,
            },
        },
    }
end
--@end-debug@
