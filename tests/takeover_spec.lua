-- The player's menu and the reply keys open a conversation here (Core\Takeover.lua).

describe("whispering", function()
    local client, Addon, window

    before_each(function()
        client = NewClient():login()
        Addon, window = client.Addon, client.Addon.window
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    describe("from a player's menu", function()
        it("opens the conversation, ready to type, also from a menu in that menu", function()
            for _, nested in ipairs({ false, true }) do
                window.frame:Hide()
                client:unitMenu("PLAYER", { name = "Bo", surname = "Lee", unit = "target" }, nested)
                client.menu.Whisper()
                assert.is_true(window.frame.shown)
                assert.are.equal("Bo Lee", window.key)
                assert.are.equal(window.entry, client.focus)
            end
            assert.are.same({}, client.chatOpened)
        end)

        it("finds a Battle.net friend, by the number or by what the game looked up", function()
            client.bnet = { { bnetAccountID = 7, battleTag = "Cat#1" } }
            client:unitMenu("BN_FRIEND", { name = "|Kq1|k", bnetIDAccount = 7 })
            client.menu.Whisper()
            assert.are.equal("bn:Cat#1", window.key)
            Addon:CloseTalk()
            client:unitMenu(
                "BN_FRIEND",
                { name = "|Kq1|k", playerLocation = client.bnetLocation, accountInfo = client.bnet[1] }
            )
            client.menu.Whisper()
            assert.are.equal("bn:Cat#1", window.key)
        end)

        it("stays the game's for who we cannot name", function()
            for _, context in ipairs({
                { name = "|Kq1|k", bnetIDAccount = 8 },
                { name = "|Kq1|k", playerLocation = client.bnetLocation },
                { name = SECRET },
                {},
            }) do
                client.chatOpened = {}
                client:unitMenu("PLAYER", context)
                client.menu.Whisper()
                assert.are.equal(1, #client.chatOpened)
            end
            assert.is_false(window.frame.shown)
        end)

        it("stays the game's in a fight, while chat is locked, or if you want", function()
            for _, off in ipairs({
                function(on)
                    client.inCombat = on
                end,
                function(on)
                    client.lockdown = on
                end,
                function(on)
                    Addon.db.profile.takeover = not on
                end,
            }) do
                client.chatOpened = {}
                off(true)
                client:unitMenu("PLAYER", { name = "Bo" })
                client.menu.Whisper()
                assert.are.equal(1, #client.chatOpened)
                off(false)
            end
            assert.is_false(window.frame.shown)
        end)

        it("leaves the other entries alone", function()
            client:unitMenu("PLAYER", { name = "Bo" })
            client.menu.Inspect()
            assert.is_false(window.frame.shown)
        end)
    end)

    describe("with the reply keys", function()
        it("opens who whispered you last, or whom you did", function()
            client:press("R"):press("SHIFT-R")
            assert.are.same({ "R", "SHIFT-R" }, client.pressed, "nobody yet")
            wipe(client.pressed)
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            client:hear("CHAT_MSG_WHISPER_INFORM", "hello", "Cy")
            window.frame:Hide()
            client:press("R")
            assert.is_true(window.frame.shown)
            assert.are.equal("Bo", window.key)
            assert.are.equal(window.entry, client.focus)
            client:press("SHIFT-R")
            assert.are.equal("Cy", window.key)
            client.bnet = { { bnetAccountID = 7, battleTag = "Cat#1" } }
            client.friendID = 7
            client:hear("CHAT_MSG_BN_WHISPER", "yo", "|Kq1|k", { bnet = 7 })
            client:press("R")
            assert.are.equal("bn:Cat#1", window.key)
            assert.are.same({}, client.pressed, "never the game's own")
        end)

        it("are the game's for a whisper that was left to the chat", function()
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            client:hear("CHAT_MSG_WHISPER", "Greetings", "Gamemaster", { flags = "GM" })
            ChatFrameUtil.SetLastTellTarget("Gamemaster", "WHISPER")
            client:press("R")
            client.friendID = 8
            client:hear("CHAT_MSG_BN_WHISPER", "who?", "|Kq2|k", { bnet = 8 })
            ChatFrameUtil.SetLastTellTarget("|Kq2|k", "BN_WHISPER")
            client:press("R")
            assert.are.same({ "R", "R" }, client.pressed)
        end)

        it("are the game's for whom you whispered while it hid that", function()
            client:hear("CHAT_MSG_WHISPER_INFORM", "hello", "Cy")
            ChatFrameUtil.SetLastToldTarget("Bo", "WHISPER")
            client:hear("CHAT_MSG_WHISPER_INFORM", SECRET, SECRET, { addon = true })
            client:press("SHIFT-R")
            assert.are.same({ "SHIFT-R" }, client.pressed)
        end)

        it("counts what you whispered from the window, not what an addon did", function()
            client:hear("CHAT_MSG_WHISPER_INFORM", "hello", "Cy")
            Addon:Send("Bo", "hi")
            client:hear("CHAT_MSG_WHISPER_INFORM", "hi", "Bo", { addon = true })
            client:hear("CHAT_MSG_WHISPER_INFORM", "Please give Might", "Di", { addon = true })
            Addon:CloseTalk()
            client:press("SHIFT-R")
            assert.are.equal("Bo", window.key)
        end)

        it("follows your key bindings", function()
            client.bindings.REPLY = { "T", "NUMPAD1" }
            client:fire("UPDATE_BINDINGS")
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            window.frame:Hide()
            client:press("NUMPAD1")
            assert.is_true(window.frame.shown)
            client:press("R")
            assert.are.same({ "R" }, client.pressed)
            client.bindings = {}
            client:fire("UPDATE_BINDINGS")
            client:press("T")
            assert.are.same({ "R", "T" }, client.pressed)
        end)

        it("are the game's in a fight and while chat is locked, and ours again after", function()
            local function ours()
                wipe(client.pressed)
                client:press("R")
                return #client.pressed == 0
            end
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            assert.is_true(ours())
            client:fire("PLAYER_REGEN_DISABLED")
            client.inCombat = true
            client:fire("UPDATE_BINDINGS")
            assert.is_false(ours())
            client.inCombat = false
            client:fire("PLAYER_REGEN_ENABLED")
            assert.is_true(ours())
            client:fire("ADDON_RESTRICTION_STATE_CHANGED", 3, 1)
            client.lockdown = true
            client:advance(0.1)
            assert.is_false(ours())
            client.lockdown = false
            client:fire("ADDON_RESTRICTION_STATE_CHANGED", 3, 0):advance(0.1)
            assert.is_true(ours())
        end)

        it("are the game's for a name it hides, until the next whisper", function()
            client.told = SECRET
            client:fire("PLAYER_REGEN_ENABLED")
            client:press("R")
            assert.are.same({ "R" }, client.pressed)
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            client:press("R")
            assert.are.same({ "R" }, client.pressed)
            assert.are.equal("Bo", window.key)
        end)

        it("are the game's if you want, at once", function()
            local general = Addon:GetOptionsTable().args.general.args
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            client:press("R")
            assert.are.same({}, client.pressed)
            general.takeover.set({ "takeover" }, false)
            client:press("R")
            assert.are.same({ "R" }, client.pressed)
            client.inCombat = true
            general.takeover.set({ "takeover" }, true)
            client:press("R")
            assert.are.equal(2, #client.pressed, "after the fight")
        end)
    end)
end)
