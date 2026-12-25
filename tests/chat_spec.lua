-- Whispers in and out (Core\Chat.lua) and the conversations they make (Core\Talks.lua).

describe("whispers", function()
    local client, Addon

    local function start(opts)
        client = NewClient(opts):login()
        Addon = client.Addon
    end
    local function lines(key)
        local out = {}
        for i, line in ipairs(Addon:Talk(key).lines) do
            out[i] = line.kind .. " " .. line.text
        end
        return out
    end

    before_each(function()
        start()
        client.players["Player-1"] = { class = "MAGE", name = "Bo" }
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("make a conversation of what comes in and goes out, once each", function()
        client:hear("CHAT_MSG_WHISPER", "hi", "Bo", { guid = "Player-1" })
        client:hear("CHAT_MSG_WHISPER_INFORM", "hello", "Bo", { guid = "Player-1" })
        client:hear("CHAT_MSG_WHISPER", "hey", "Bo Stitch")
        assert.are.same({ "in hi", "out hello" }, lines("Bo"))
        assert.are.same({ "in hey" }, lines("Bo Stitch"))
        assert.are.equal("MAGE", Addon:Talk("Bo").class)
        assert.are.equal(Addon:Talk("Bo"), Saved().char["Aldo - Doomhowl"].talks.Bo)
    end)

    it("go by first and last name, however the game writes them", function()
        client:hear("CHAT_MSG_WHISPER", "one", "Bo Lee")
        client:hear("CHAT_MSG_WHISPER", "two", "Bo Lee-Doomhowl")
        client:hear("CHAT_MSG_WHISPER_INFORM", "three", "Bo-Lee")
        client:hear("CHAT_MSG_WHISPER", "another Bo", "Bo Ray")
        assert.are.same({ "in one", "in two", "out three" }, lines("Bo Lee"))
        assert.are.same({ "in another Bo" }, lines("Bo Ray"))
        assert.is_nil(Addon:Talk("Bo Lee").lines[3].automatic)
        client.guild = { { name = "Ed Oak-Doomhowl", level = 22, zone = "Ironforge", online = true } }
        assert.are.equal("Level 22, Ironforge", (Addon:Status("Ed Oak")))
        Addon:Send("Bo Lee", "hello")
        assert.are.equal("Bo Lee", client.sent[1][1])
    end)

    it("of friends by character, whom Battle.net brings without a BattleTag, are that character's", function()
        local function friend(id, name)
            local game = { isOnline = true, characterName = name, characterLevel = 21, areaName = "Westfall" }
            game.playerGuid = name == "Bo Lee" and "Player-1" or nil
            return { bnetAccountID = id, battleTag = "", friendLevel = 3, gameAccountInfo = game }
        end
        client.bnet = { friend(7, "Bo Lee"), friend(8, "Cy Ray"), { bnetAccountID = 9, battleTag = "" } }
        client:hear("CHAT_MSG_BN_WHISPER", "one", "|Kq1|k", { bnet = 7 })
        client:hear("CHAT_MSG_WHISPER", "two", "Bo Lee", { guid = "Player-1" })
        client:hear("CHAT_MSG_BN_WHISPER_INFORM", "three", "|Kq1|k", { bnet = 7 })
        client:hear("CHAT_MSG_BN_WHISPER", "hi", "|Kq2|k", { bnet = 8 })
        assert.are.same({ "in one", "in two", "out three" }, lines("Bo Lee"))
        assert.is_nil(Addon:Talk("Bo Lee").lines[3].automatic)
        assert.are.same({ "in hi" }, lines("Cy Ray"))
        assert.are.equal("Level 21, Westfall", (Addon:Status("Bo Lee")))
        assert.are.equal("MAGE", Addon:Talk("Bo Lee").class)
        assert.are.equal(21, Addon:Talk("Bo Lee").level)
        Addon:Send("Bo Lee", "hello")
        assert.are.equal("Bo Lee", client.sent[1][1])
        client:hear("CHAT_MSG_BN_WHISPER", "who?", "|Kq3|k", { bnet = 9 })
        client.bnet[1].gameAccountInfo = {}
        client:hear("CHAT_MSG_BN_WHISPER", "where?", "|Kq1|k", { bnet = 7 })
        assert.are.same({ "who?", "where?" }, client.chat, "nobody we can name")
    end)

    it("stay out of the chat frame, with the sound and the answer key kept", function()
        client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
        assert.are.same({}, client.chat)
        assert.are.equal("Bo", client.told)
        assert.are.same({ SOUNDKIT.TELL_MESSAGE }, client.sounds)
        Addon.db.profile.sound = false
        client:hear("CHAT_MSG_WHISPER", "again", "Bo")
        assert.are.equal(1, #client.sounds)
    end)

    it("show in the chat frame too if you want, where the game does the rest", function()
        Addon.db.profile.hide = false
        client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
        assert.are.same({ "hi" }, client.chat)
        assert.is_nil(client.told)
        assert.are.same({}, client.sounds)
        assert.are.same({ "in hi" }, lines("Bo"))
    end)

    it("the game hides from addons go to the chat frame, a game master's too", function()
        client:hear("CHAT_MSG_WHISPER", SECRET, SECRET)
        client:hear("CHAT_MSG_WHISPER", "Greetings", "Gamemaster", { flags = "GM" })
        assert.are.equal(2, #client.chat)
        assert.are.same({}, Addon:List())
    end)

    it("look as other addons' chat filters make them, and are gone if those drop them", function()
        ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_WHISPER", function(_, _, text, ...)
            if text == "buy gold" then return true end
            return false, text:gsub(":%)", "|Tsmile|t"), ...
        end)
        client:hear("CHAT_MSG_WHISPER", "hi :) {star}", "Bo")
        client:hear("CHAT_MSG_WHISPER", "buy gold", "Bo")
        client:hear("CHAT_MSG_WHISPER", "plain", "Bo")
        assert.are.same({ "in hi :) {star}", "in plain" }, lines("Bo"))
        assert.are.equal("hi |Tsmile|t |Tstar|t", Addon:Talk("Bo").lines[1].shown)
        assert.is_nil(Addon:Talk("Bo").lines[2].shown)
        assert.are.same({}, client.chat)
    end)

    it("of a Battle.net friend are one conversation for all your characters, and find them again", function()
        client.bnet = { { bnetAccountID = 7, battleTag = "Cat#1234" } }
        client:hear("CHAT_MSG_BN_WHISPER", "yo", "|Kq1|k", { bnet = 7 })
        client:hear("CHAT_MSG_BN_WHISPER_INFORM", "sup", "|Kq1|k", { bnet = 7 })
        client:hear("CHAT_MSG_BN_WHISPER", "who?", "|Kq2|k", { bnet = 8 })
        assert.are.same({ "in yo", "out sup" }, lines("bn:Cat#1234"))
        assert.are.equal("Cat", Addon:Talk("bn:Cat#1234").name)
        assert.is_table(Saved().global.friends["bn:Cat#1234"])
        assert.are.same({ "who?" }, client.chat, "nobody we can find")
        client.bnet[1].bnetAccountID = 9
        assert.is_true(Addon:Send("bn:Cat#1234", "still there?"))
        assert.are.same({ { 9, "still there?" } }, client.sent)
        client.bnet = {}
        assert.is_false(Addon:Send("bn:Cat#1234", "?"))
        assert.is_true(client:printedContains("Cat"))
        client:hear("CHAT_MSG_BN_WHISPER_PLAYER_OFFLINE", "", "|Kq1|k", { bnet = 7 })
        client.bnet = { { bnetAccountID = 7, battleTag = "Cat#1234" } }
        client:hear("CHAT_MSG_BN_WHISPER_PLAYER_OFFLINE", "", "|Kq1|k", { bnet = 7 })
        assert.are.equal("note Cat is offline.", lines("bn:Cat#1234")[3])
    end)

    it("are sent to who the conversation is with, but not empty or while the game takes none", function()
        assert.is_true(Addon:Send("Bo", "  hi there "))
        assert.are.same({ { "Bo", "hi there" } }, client.sent)
        assert.is_false(Addon:Send("Bo", "  "))
        client.lockdown = true
        assert.is_false(Addon:Send("Bo", "hi"))
        assert.are.equal(1, #client.sent)
        assert.is_true(client:printedContains("right now"))
    end)

    it("that do not arrive say so in the conversation, and so does who is away", function()
        client:fire("CHAT_MSG_SYSTEM", "Something else")
        client:hear("CHAT_MSG_AFK", "eating", "Bo")
        assert.is_nil(Addon:Talk("Bo"), "no conversation by itself")
        client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
        Addon:Send("Bo", "yes?")
        client:fire("CHAT_MSG_SYSTEM", SECRET)
        client:fire("CHAT_MSG_SYSTEM", ERR_CHAT_PLAYER_NOT_FOUND_S:format("Bo"))
        client:hear("CHAT_MSG_AFK", "eating", "Bo")
        client:hear("CHAT_MSG_AFK", "eating", "Bo")
        client:hear("CHAT_MSG_DND", "raid", "Bo")
        client:hear("CHAT_MSG_DND", SECRET, SECRET)
        assert.are.same({
            "in hi",
            "note " .. ERR_CHAT_PLAYER_NOT_FOUND_S:format("Bo"),
            "note Away: eating",
            "note Busy: raid",
        }, lines("Bo"))
    end)

    describe("too long for one", function()
        it("are cut at a space, never in a link or a letter", function()
            assert.are.same({ "short" }, Addon.Split("short", 255))
            assert.are.same({ "one two", "three" }, Addon.Split("one two three", 8))
            assert.are.same({ "one two", "three" }, Addon.Split("one two three", 7))
            assert.are.same({ "abcd", "efgh", "ij" }, Addon.Split("abcdefghij", 4))
            assert.are.same({ "aé", "éb" }, Addon.Split("aééb", 4))
            local link = "|cffffffff|Hitem:6948|h[Hearth stone]|h|r"
            assert.are.same({ "take", link, "now" }, Addon.Split("take " .. link .. " now", #link + 2))
            assert.are.same({ "take", link, "now" }, Addon.Split("take " .. link .. " now", 10), "longer than fits")
            assert.are.same({ "a||", "b" }, Addon.Split("a||b", 3))
        end)

        it("are sent as several, that are one when they come back", function()
            local long = ("word "):rep(80)
            assert.is_true(Addon:Send("Bo", long))
            assert.are.equal(2, #client.sent)
            for _, sent in ipairs(client.sent) do
                assert.is_true(#sent[2] <= 255)
                client:hear("CHAT_MSG_WHISPER_INFORM", sent[2], "Bo", { addon = true })
            end
            local talk = Addon:Talk("Bo")
            assert.is_nil(talk.lines[1].joined)
            assert.is_true(talk.lines[2].joined)
            assert.is_nil(talk.lines[2].automatic)
        end)
    end)

    it("that come within half a second are one, with one sound", function()
        Addon.db.profile.open = "never"
        client:hear("CHAT_MSG_WHISPER", "part one", "Bo")
        client:advance(0.3)
        client:hear("CHAT_MSG_WHISPER", "part two", "Bo")
        client:hear("CHAT_MSG_WHISPER", "somebody else", "Cy")
        assert.are.equal(1, Addon:Talk("Bo").unread)
        assert.are.equal(2, #client.sounds)
        client:advance(1)
        client:hear("CHAT_MSG_WHISPER", "later", "Bo")
        client:hear("CHAT_MSG_WHISPER_INFORM", "mine", "Bo")
        local joined = {}
        for i, line in ipairs(Addon:Talk("Bo").lines) do
            joined[i] = line.joined or false
        end
        assert.are.same({ false, true, false, false }, joined)
    end)

    describe("made by an addon", function()
        it("are known by how they start, and a bare gratz too", function()
            for text, automatic in pairs({
                ["[Lightsworn] Please give: Might"] = true,
                ["<DBM> Ragnaros at 40%"] = true,
                ["Gratz!"] = true,
                ["GZ"] = true,
                ["Gratz on level 20!"] = true,
                ["Congratulations on reaching level 40"] = true,
                ["Thanks for the buff :)"] = true,
                ["thank you for buffing me!"] = true,
                ["thx for the Power Word: Fortitude buff"] = true,
                ["thanks for the group"] = false,
                ["gratz on the horse, you earned it"] = false,
                ["|cffffffff|Hitem:6948|h[Hearthstone]|h|r cheap"] = false,
                ["100% sure (really)"] = false,
            }) do
                assert.are.equal(automatic, Addon.IsAutomatic(text), text)
            end
            Addon.db.profile.automatic = "ding*\n\n  50% off  "
            assert.is_true(Addon.IsAutomatic("Ding! 40"))
            assert.is_true(Addon.IsAutomatic("50% off"))
            assert.is_false(Addon.IsAutomatic("[Lightsworn] hi"))
        end)

        it("are what you sent without typing it, whatever it says", function()
            client:hear("CHAT_MSG_WHISPER_INFORM", "Please give Might", "Bo", { addon = true })
            assert.are.same({}, Addon:List())
            client:hear("CHAT_MSG_WHISPER_INFORM", "[Bo] is a funny name", "Bo")
            client:hear("CHAT_MSG_WHISPER_INFORM", "and more", "Bo", { addon = true })
            Addon:Send("Bo", "gz")
            client:hear("CHAT_MSG_WHISPER_INFORM", "gz", "Bo", { addon = true })
            local automatic = {}
            for i, line in ipairs(Addon:Talk("Bo").lines) do
                automatic[i] = line.automatic or false
            end
            assert.are.same({ true, false, true, false }, automatic)
            ChatFrameUtil.SetLastToldTarget("bo", "WHISPER")
            client:hear("CHAT_MSG_WHISPER_INFORM", "yo", "Bo", { addon = true })
            assert.is_nil(Addon:Talk("Bo").lines[5].automatic, "typed as /w bo")
            Addon:Send("Bo", "lost")
            client.time = client.time + 60
            client:hear("CHAT_MSG_WHISPER_INFORM", "late", "Bo", { addon = true })
            assert.is_true(Addon:Talk("Bo").lines[6].automatic, "that one never arrived")
        end)

        it("go on in what comes right after, but do not take in what you say", function()
            client:hear("CHAT_MSG_WHISPER", "[Lightsworn] Please give:", "Bo")
            client:hear("CHAT_MSG_WHISPER", "Might, and Wisdom", "Bo")
            assert.is_true(Addon:Talk("Bo").lines[2].automatic)
            client:advance(1)
            client:hear("CHAT_MSG_WHISPER", "hello", "Bo")
            client:hear("CHAT_MSG_WHISPER", "gz", "Bo")
            assert.is_nil(Addon:Talk("Bo").lines[3].automatic)
            assert.is_true(Addon:Talk("Bo").lines[4].automatic)
            assert.is_nil(Addon:Talk("Bo").lines[4].joined)
        end)

        it("make no sound, count nowhere and make no conversation to see", function()
            client:hear("CHAT_MSG_WHISPER", "[Lightsworn] Please give: Might", "Bo")
            assert.are.same({}, client.sounds)
            assert.are.same({}, client.chat)
            assert.is_nil(client.told)
            assert.are.equal(0, Addon:Unread())
            assert.are.same({}, Addon:List())
            Addon.db.profile.showAutomatic = true
            assert.are.same({ "Bo" }, Addon:List())
        end)
    end)

    describe("kept", function()
        it("list the newest conversation first", function()
            Addon.db.profile.open = "never"
            client:hear("CHAT_MSG_WHISPER", "1", "Bo")
            client.clock = client.clock + 60
            client:hear("CHAT_MSG_WHISPER", "2", "Cy")
            client:hear("CHAT_MSG_WHISPER", "3", "Al")
            assert.are.same({ "Al", "Cy", "Bo" }, Addon:List())
            assert.are.equal(3, Addon:Unread())
            Addon:Forget("Cy")
            assert.are.same({ "Al", "Bo" }, Addon:List())
        end)

        it("are no more than two hundred a conversation", function()
            for i = 1, 205 do
                client:hear("CHAT_MSG_WHISPER_INFORM", tostring(i), "Bo")
            end
            assert.are.equal(200, #Addon:Talk("Bo").lines)
            assert.are.equal("6", Addon:Talk("Bo").lines[1].text)
        end)

        it("go when they are older than you want, all of them at logout if you keep none", function()
            client:hear("CHAT_MSG_WHISPER", "old", "Bo")
            client:hear("CHAT_MSG_WHISPER", "old", "Cy")
            local later = client.clock + 40 * 86400
            local at = Addon:Talk("Bo").lines[1].at
            client.clock = later
            client:hear("CHAT_MSG_WHISPER", "new", "Bo")
            client:logout()
            local saved = Saved()
            client = NewClient({ saved = saved })
            client.clock = later
            client:login()
            Addon = client.Addon
            assert.are.same({ "in new" }, lines("Bo"))
            assert.is_nil(Addon:Talk("Cy"))
            assert.is_true(at < later)
            Addon.db.profile.keep = "always"
            client.clock = later + 400 * 86400
            Addon:Prune()
            assert.are.same({ "in new" }, lines("Bo"))
            Addon.db.profile.keep = "session"
            client:logout()
            assert.is_nil(Saved().char)
        end)
    end)

    describe("know of the other", function()
        local function says(key)
            return Addon:Status(key)
        end
        it("level and place, of a friend, a guildmate and who is in the group", function()
            client.friends.Bo = { connected = true, level = 40, area = "Westfall" }
            client.friends.Di = { connected = false, level = 0, area = "" }
            client.guild = {
                { name = "Ed", level = 22, zone = "Ironforge", online = true },
                { name = "Fi", level = 23, zone = "Durotar", online = false },
            }
            client.units.Cy = 31
            assert.are.equal("Level 40, Westfall", says("Bo"))
            assert.are.equal("Offline", says("Di"))
            assert.are.equal("Level 22, Ironforge", says("Ed"))
            assert.are.equal("Offline", says("Fi"))
            assert.are.equal("Level 31", says("Cy"))
            client.units.Cy = -1
            assert.are.equal("", says("Cy"), "too high for the game to say")
            assert.are.equal("", says("Nobody"))
        end)

        it("the level of a stranger while they are in sight, and what it was later on", function()
            client.near["Player-1"], client.units.nameplate3 = "nameplate3", 17
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo Lee", { guid = "Player-1" })
            assert.are.equal("Level 17", says("Bo Lee"))
            assert.are.equal(17, Addon:Talk("Bo Lee").level)
            client.near = {}
            client:hear("CHAT_MSG_WHISPER", "bye", "Bo Lee", { guid = "Player-1" })
            assert.are.equal("", says("Bo Lee"))
            assert.are.equal(17, Addon:Talk("Bo Lee").level)
        end)

        it("the character a Battle.net friend is on", function()
            local game = { isOnline = true, characterName = "Meow", characterLevel = 12, areaName = "Teldrassil" }
            client.bnet = { { bnetAccountID = 7, battleTag = "Cat#1234", gameAccountInfo = game } }
            assert.are.equal("Meow, level 12, Teldrassil", says("bn:Cat#1234"))
            game.characterName, game.richPresence = nil, "In Menus"
            assert.are.equal("In Menus", says("bn:Cat#1234"))
            game.richPresence = nil
            assert.are.equal("", says("bn:Cat#1234"))
            game.isOnline = false
            assert.are.equal("Offline", says("bn:Cat#1234"))
            assert.are.equal("", says("bn:Dog#1"))
        end)
    end)
end)
