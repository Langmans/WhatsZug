-- The options (Core\Options.lua) and the slash command (Core\Commands.lua).

---The options table as AceConfig gets it.
---@return table
local function options()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1")
end

describe("the options", function()
    for name, era in pairs(CLIENTS) do
        it("are pages in the game's settings, the addon's then Profiles: " .. name, function()
            local client = NewClient({ era = era }):login()
            assert.are.same({ TOC_NAME, "Profiles" }, client.pageNames)
            assert.are.same({}, client.errors)
            assert.are.equal(era, client.Addon.isEra)
        end)
    end

    it("give every other tab a page of its own, in the window's order", function()
        local client = NewClient()
        local get = client.Addon.GetOptionsTable
        client.Addon.GetOptionsTable = function(self)
            local options = get(self)
            options.args.extra = { type = "group", name = "Extra", order = 50, args = {} }
            return options
        end
        client:login()
        assert.are.same({ TOC_NAME, "Extra", "Profiles" }, client.pageNames)
    end)

    it("open in a window of their own that can be resized, and close again", function()
        local client = NewClient():login()
        local dialog = LibStub("AceConfigDialog-3.0")
        client:slash("options")
        local frame = dialog.OpenFrames[TOC_NAME].frame
        assert.are.same({ 460, 400 }, frame.resizeBounds)
        client:slash("options")
        assert.is_nil(dialog.OpenFrames[TOC_NAME])
        -- AceGUI's frames are shared: the next addon gets AceGUI's own least size back.
        assert.are.same({ 400, 200 }, frame.resizeBounds)
        client:slash("options")
        client:slash("options")
        assert.are.equal(1, #frame.hooks.OnHide)
    end)

    it("copy only AceDBOptions' own entries to the Profiles page", function()
        NewClient():login()
        local profiles = options().args.profiles
        assert.is_table(profiles.args.reset)
        assert.is_table(profiles.args.choose)
        LibStub("AceDBOptions-3.0"):GetOptionsTable(LibStub("AceAddon-3.0"):GetAddon(TOC_NAME).db).args.other = {}
        assert.is_nil(options().args.profiles.args.other)
    end)

    it("have no development box in a release", function()
        NewClient():login()
        assert.is_nil(options().args.general.args.dev)
    end)
end)

describe("the slash command", function()
    it("lists its commands for a word it does not know", function()
        local client = NewClient():login()
        client:slash("what")
        assert.is_true(client:printedContains("/" .. client.Addon.SLASH_ALIAS .. " options"))
    end)

    it("opens the options by their other name too", function()
        local client = NewClient():login()
        client:slash("config")
        assert.is_table(LibStub("AceConfigDialog-3.0").OpenFrames[TOC_NAME])
    end)
end)

describe("the settings", function()
    local client, args

    before_each(function()
        client = NewClient():login()
        args = options().args.general.args
    end)

    it("are read and written, and take effect at once", function()
        for key, value in pairs({ hide = false, sound = false, showAutomatic = true, fontSize = 14, open = "never" }) do
            assert.are_not.equal(value, args[key].get({ key }))
            args[key].set({ key }, value)
            assert.are.equal(value, client.Addon.db.profile[key])
            assert.are.equal(value, args[key].get({ key }))
        end
        assert.are.same({}, client.errors)
    end)

    it("hide the minimap button", function()
        assert.is_true(args.minimap.get())
        args.minimap.set({}, false)
        assert.is_true(client.Addon.db.profile.minimap.hide)
    end)

    it("say that sounds are the game's while whispers show in the chat", function()
        assert.is_false(args.sound.disabled())
        args.hide.set({ "hide" }, false)
        assert.is_true(args.sound.disabled())
    end)

    it("throw every conversation away, after asking", function()
        client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
        assert.is_string(args.wipe.confirmText)
        args.wipe.func()
        assert.are.same({}, client.Addon:List())
        assert.is_nil(client.Addon.window.key)
    end)
end)
