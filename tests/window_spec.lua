-- The window (UI\Window.lua, UI\Bubbles.lua): the conversations on the left, the open one on the right.

for look, elvui in pairs({ plain = false, ["ElvUI's"] = true }) do
    describe("the window, " .. look .. " look", function()
        local client, Addon, window

        local function rows()
            local out = {}
            for _, row in ipairs(window.rows) do
                if row.frame.shown then out[#out + 1] = row.name.text end
            end
            return out
        end
        ---The open conversation as it is shown.
        local function shown()
            local out = {}
            for _, bubble in ipairs(window.bubbles) do
                if bubble.frame.shown then out[#out + 1] = bubble.text.text end
            end
            return out
        end
        local function marks()
            local out = {}
            for _, mark in ipairs(window.marks) do
                if mark.shown then out[#out + 1] = mark.text end
            end
            return out
        end
        local function row(name)
            for _, candidate in ipairs(window.rows) do
                if candidate.frame.shown and candidate.name.text == name then return candidate end
            end
        end
        local function start(opts)
            opts = opts or {}
            opts.elvui = elvui
            client = NewClient(opts):login()
            Addon, window = client.Addon, client.Addon.window
        end

        before_each(function()
            start()
        end)
        after_each(function()
            assert.are.same({}, client.errors)
        end)

        it("opens and closes by command, and by Escape", function()
            assert.is_false(window.frame.shown)
            client:slash("")
            assert.is_true(window.frame.shown)
            assert.are.equal("Pick a conversation, or type a name on the left.", window.empty.text)
            client:slash("")
            assert.is_false(window.frame.shown)
            assert.are.equal(Addon.Global("Window"), UISpecialFrames[#UISpecialFrames])
        end)

        it("opens by itself for a whisper, without taking the keyboard", function()
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            assert.is_true(window.frame.shown)
            assert.are.equal("Bo", window.key)
            assert.are.same({ "hi" }, shown())
            assert.is_nil(client.focus)
            client:advance(3)
            assert.are.equal(0, Addon:Unread(), "you saw it")
            client:hear("CHAT_MSG_WHISPER", "me too", "Cy")
            assert.are.equal("Bo", window.key, "stays with who you talk to")
            assert.are.same({ "Bo", "Cy" }, rows())
            assert.are.equal("1", row("Cy").unread.text)
            client:run(row("Cy").frame, "OnClick", "LeftButton")
            assert.are.same({ "me too" }, shown())
            client:advance(3)
            assert.are.equal(0, Addon:Unread())
            assert.are.equal(window.entry, client.focus)
        end)

        it("opens at who you whisper in the chat yourself", function()
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            client:hear("CHAT_MSG_WHISPER_INFORM", "psst", "Cy")
            assert.are.equal("Cy", window.key)
            client:hear("CHAT_MSG_WHISPER_INFORM", "Please give Might", "Di", { addon = true })
            assert.are.equal("Cy", window.key)
            assert.are.equal("Bo", rows()[1])
        end)

        it("waits in a fight until it is over, or stays closed if you say so", function()
            client.inCombat = true
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            assert.is_false(window.frame.shown)
            client.inCombat = false
            client:fire("PLAYER_REGEN_ENABLED")
            assert.is_true(window.frame.shown)
            window.frame:Hide()
            client:fire("PLAYER_REGEN_ENABLED")
            assert.is_false(window.frame.shown, "nothing new")
            Addon.db.profile.open = "never"
            client:hear("CHAT_MSG_WHISPER", "hi?", "Bo")
            assert.is_false(window.frame.shown)
            Addon.db.profile.open = "always"
            client.inCombat = true
            client:hear("CHAT_MSG_WHISPER", "hello?", "Bo")
            assert.is_true(window.frame.shown)
        end)

        it("does not open after a fight what you minimized, or saw and closed", function()
            client:slash("")
            client:run(window.minimize, "OnClick")
            client.inCombat = true
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            client.inCombat = false
            client:fire("PLAYER_REGEN_ENABLED")
            assert.is_false(window.frame.shown)
            client:slash("")
            client:slash("")
            client.inCombat = true
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            client:slash("")
            client:slash("")
            client.inCombat = false
            client:fire("PLAYER_REGEN_ENABLED")
            assert.is_false(window.frame.shown)
        end)

        it("shows plain chat lines if you want no bubbles", function()
            client.players["Player-1"] = { class = "MAGE", name = "Bo" }
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo", { guid = "Player-1" })
            Addon.db.profile.bubbles = false
            Addon:ApplySettings()
            client:hear("CHAT_MSG_WHISPER_INFORM", "hello", "Bo")
            assert.are.same({
                "|cff8c8c8c20:15|r |cff3fc6eaBo|r: hi",
                "|cff8c8c8c20:15|r |cff25c160Aldo|r: hello",
            }, shown())
            local line = window.bubbles[2]
            assert.are.equal("TOPLEFT", line.frame.points[1][1])
            assert.is_false(line.clock.shown)
            Addon.db.profile.bubbles = true
            Addon:ApplySettings()
            assert.are.same({ "hi", "hello" }, shown())
            assert.is_true(line.clock.shown)
        end)

        it("has a button to the end while you scrolled up, with how many are new", function()
            for i = 1, 40 do
                client:advance(0.6)
                client:hear("CHAT_MSG_WHISPER", "line " .. i, "Bo")
            end
            client:advance(3)
            assert.is_false(window.jump.shown)
            client:run(window.scroll, "OnMouseWheel", 1)
            assert.is_true(window.jump.shown)
            assert.are.equal("Newest", window.jump.label.text)
            client:hear("CHAT_MSG_WHISPER", "more", "Bo")
            assert.are.equal("1 new", window.jump.label.text)
            client:run(window.jump, "OnClick")
            assert.is_false(window.jump.shown)
            client:advance(3)
            assert.are.equal(0, Addon:Unread())
        end)

        it("shows what came together as one, unless you want it apart", function()
            local long = ("a"):rep(230)
            client:hear("CHAT_MSG_WHISPER", long, "Bo")
            client:hear("CHAT_MSG_WHISPER", "end", "Bo")
            client:hear("CHAT_MSG_WHISPER", "next line", "Bo")
            assert.are.same({ long .. " end\nnext line" }, shown())
            Addon.db.profile.join = false
            Addon:ApplySettings()
            assert.are.same({ long, "end", "next line" }, shown())
        end)

        it("tells how many whispers a long message takes", function()
            Addon:OpenTalk("Bo", true)
            window.entry:SetText("hi")
            client:run(window.entry, "OnTextChanged")
            assert.are.equal("", window.parts.text)
            window.entry:SetText(("word "):rep(110))
            client:run(window.entry, "OnTextChanged")
            assert.are.equal("3x", window.parts.text)
        end)

        it("goes to the end when you send", function()
            for i = 1, 40 do
                client:advance(0.6)
                client:hear("CHAT_MSG_WHISPER_INFORM", "line " .. i, "Bo")
            end
            local bottom = window.scroll.scroll
            client:run(window.scroll, "OnMouseWheel", 1)
            client:advance(0.6)
            client:hear("CHAT_MSG_WHISPER_INFORM", "more", "Bo")
            assert.is_true(window.scroll.scroll > bottom)
        end)

        it("stays closed and silent while you are busy, and opens when you are not", function()
            client.busy = true
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            assert.is_false(window.frame.shown)
            assert.are.same({}, client.sounds)
            client:fire("PLAYER_FLAGS_CHANGED", "party1")
            assert.is_false(window.frame.shown)
            client.busy, client.inCombat = false, true
            client:fire("PLAYER_FLAGS_CHANGED", "player")
            assert.is_false(window.frame.shown, "still fighting")
            client.inCombat = false
            client:fire("PLAYER_REGEN_ENABLED")
            assert.is_true(window.frame.shown)
        end)

        it("keeps what comes in while you are away as new, until you are back", function()
            client.away = true
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            assert.is_true(window.frame.shown)
            assert.are.equal("1", row("Bo").unread.text)
            client.away = SECRET
            client:advance(5)
            assert.are.equal(1, Addon:Unread())
            client:fire("PLAYER_FLAGS_CHANGED", "player")
            client:advance(3)
            assert.are.equal(0, Addon:Unread())
        end)

        describe("draws a line above what is new", function()
            local function hear(from, to)
                for i = from, to do
                    client:advance(0.6)
                    client:hear("CHAT_MSG_WHISPER", "line " .. i, "Bo")
                end
            end
            before_each(function()
                Addon.db.profile.open = "never"
                hear(1, 2)
                client:slash("")
                client:advance(3)
                window.frame:Hide()
            end)

            it("until you leave the conversation", function()
                hear(3, 4)
                client:slash("")
                assert.are.same({ "Today", "New" }, marks())
                client:advance(3)
                assert.are.equal(0, Addon:Unread())
                assert.are.same({ "Today", "New" }, marks())
                window.frame:Hide()
                client:slash("")
                assert.are.same({ "Today" }, marks())
            end)

            it("and opens there; it is read a moment after you scrolled to the end", function()
                hear(3, 40)
                client:slash("")
                client:advance(10)
                assert.are.equal(38, Addon:Unread(), "not scrolled yet")
                for _ = 1, 100 do
                    client:run(window.scroll, "OnMouseWheel", -1)
                end
                client:advance(2)
                assert.are.equal("38", row("Bo").unread.text)
                hear(41, 41)
                client:advance(1)
                assert.are.equal(39, Addon:Unread(), "another one came")
                client:advance(3)
                assert.are.equal(0, Addon:Unread())
                assert.are.equal("", row("Bo").unread.text)
            end)

            it("not when you closed it too soon, but at once when you answer", function()
                hear(3, 3)
                client:slash("")
                client:advance(1)
                window.frame:Hide()
                client:advance(5)
                assert.are.equal(1, Addon:Unread())
                assert.is_true(Addon.balloon.frame.shown)
                client:hear("CHAT_MSG_WHISPER_INFORM", "yes", "Bo")
                assert.are.equal(0, Addon:Unread())
                client:slash("")
                assert.are.same({ "Today" }, marks())
            end)

            it("after as long as you want", function()
                Addon.db.profile.readDelay = 10
                hear(3, 3)
                client:slash("")
                client:advance(9)
                assert.are.equal(1, Addon:Unread())
                client:advance(1)
                assert.are.equal(0, Addon:Unread())
            end)
        end)

        describe("has a balloon", function()
            local function balloon()
                return Addon.balloon
            end
            it("with what is new while the window is closed, that blinks and opens it", function()
                assert.is_false(balloon().frame.shown)
                Addon.db.profile.open = "never"
                client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
                assert.is_true(balloon().frame.shown)
                assert.are.equal("1", balloon().count.text)
                assert.is_true(balloon().blink.playing)
                client:run(balloon().frame, "OnClick")
                assert.is_true(window.frame.shown)
                assert.are.equal("Bo", window.key)
                assert.is_false(balloon().frame.shown)
                assert.is_false(balloon().blink.playing)
            end)

            it("that the window shrinks to, also with nothing new", function()
                client:slash("")
                client:run(window.minimize, "OnClick")
                assert.is_false(window.frame.shown)
                assert.is_true(balloon().frame.shown)
                assert.are.equal("", balloon().count.text)
                assert.is_false(balloon().blink.playing)
                client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
                assert.is_false(window.frame.shown, "you put it away")
                assert.are.equal("1", balloon().count.text)
                client:run(balloon().frame, "OnClick")
                client:advance(3)
                client:run(window.close, "OnClick")
                assert.is_false(balloon().frame.shown, "closed is closed")
                client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
                assert.is_true(window.frame.shown)
            end)

            it("with as many digits as you want", function()
                Addon.db.profile.open = "never"
                for i = 1, 100 do
                    client:advance(0.6)
                    client:hear("CHAT_MSG_WHISPER", "hi " .. i, "Bo")
                    if i == 99 then assert.are.equal("99", balloon().count.text) end
                end
                assert.are.equal("99+", balloon().count.text)
                Addon.db.profile.balloonDigits = 1
                Addon:ApplySettings()
                assert.are.equal("9+", balloon().count.text)
                Addon.db.profile.balloonDigits = 3
                Addon:ApplySettings()
                assert.are.equal("100", balloon().count.text)
            end)

            it("always, never, or without blinking if you say so, and still while you are busy", function()
                Addon.db.profile.balloon = "always"
                Addon:ApplySettings()
                assert.is_true(balloon().frame.shown)
                client.busy = true
                client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
                assert.is_false(balloon().blink.playing)
                client.busy, Addon.db.profile.open = false, "never"
                Addon:ApplySettings()
                assert.is_true(balloon().blink.playing)
                Addon.db.profile.balloonBlink = false
                Addon:ApplySettings()
                assert.is_false(balloon().blink.playing)
                Addon.db.profile.balloon = "never"
                Addon:ApplySettings()
                assert.is_false(balloon().frame.shown)
                client:slash("")
                client:run(window.minimize, "OnClick")
                assert.is_true(balloon().frame.shown, "the way back")
            end)

            it("that stays where you drag it", function()
                client:run(balloon().frame, "OnDragStart")
                balloon().frame.points = { { "LEFT", UIParent, "LEFT", 5, 6 } }
                client:run(balloon().frame, "OnDragStop")
                client:logout()
                start({ saved = Saved() })
                assert.are.same({ "LEFT", UIParent, "LEFT", 5, 6 }, balloon().frame.points[1])
            end)
        end)

        it("sends what you type, and keeps what you did not send yet", function()
            Addon:OpenTalk("Bo", true)
            window.entry:SetText("hi")
            client:run(window.entry, "OnEnterPressed")
            assert.are.same({ { "Bo", "hi" } }, client.sent)
            assert.are.equal("", window.entry.text)
            window.entry:SetText("half a")
            Addon:OpenTalk("Cy")
            assert.are.equal("", window.entry.text)
            Addon:OpenTalk("Bo")
            assert.are.equal("half a", window.entry.text)
            client.lockdown = true
            client:run(window.entry, "OnEnterPressed")
            assert.are.equal("half a", window.entry.text, "not sent, not lost")
            window.entry:SetFocus()
            client:run(window.entry, "OnEscapePressed")
            assert.is_nil(client.focus)
        end)

        describe("with the arrow keys in the box", function()
            local function press(key)
                client:run(window.entry, "OnArrowPressed", key)
                return window.entry.text
            end

            before_each(function()
                Addon:OpenTalk("Bo", true)
                for _, text in ipairs({ "one", "two" }) do
                    client:hear("CHAT_MSG_WHISPER_INFORM", text, "Bo")
                    client:advance(1)
                end
            end)

            it("brings back what you sent, and then what you were typing", function()
                client:hear("CHAT_MSG_WHISPER", "theirs", "Bo")
                client:hear("CHAT_MSG_WHISPER_INFORM", "Please give Might", "Bo", { addon = true })
                window.entry:SetText("half a")
                assert.are.equal("half a", press("DOWN"))
                assert.are.equal("half a", press("LEFT"))
                assert.are.equal("two", press("UP"))
                assert.are.equal("one", press("UP"))
                assert.are.equal("one", press("UP"), "the oldest")
                assert.are.equal("two", press("DOWN"))
                assert.are.equal("half a", press("DOWN"))
            end)

            it("brings back a long message whole", function()
                client:hear("CHAT_MSG_WHISPER_INFORM", "a long", "Bo")
                client:hear("CHAT_MSG_WHISPER_INFORM", "message", "Bo")
                assert.are.equal("a long message", press("UP"))
                assert.are.equal("two", press("UP"))
            end)

            it("starts at the newest again after sending, and in another conversation", function()
                press("UP")
                assert.are.equal("one", press("UP"))
                client:run(window.entry, "OnEnterPressed")
                assert.are.equal("two", press("UP"))
                Addon:OpenTalk("Cy")
                assert.are.equal("", press("UP"))
                Addon:OpenTalk("Bo")
                assert.are.equal("two", press("UP"))
            end)
        end)

        describe("searched", function()
            local function find(text)
                window.find:SetText(text)
                client:run(window.find, "OnTextChanged")
            end

            before_each(function()
                for i = 1, 40 do
                    client:hear("CHAT_MSG_WHISPER", i == 5 and "the |Hitem:1|h[Red Sword]|h" or "line " .. i, "Bo")
                    client:advance(4)
                end
                client:run(window.finder, "OnClick")
            end)

            it("shows only what has the words in it, whatever the capitals", function()
                assert.is_true(window.find.shown)
                assert.are.equal(window.find, client.focus)
                assert.is_false(window.title.shown)
                assert.are.equal(40, #shown())
                find("red sw")
                assert.are.same({ "the |Hitem:1|h[Red Sword]|h" }, shown())
                assert.are.same({ "Today" }, marks())
                find("item:1")
                assert.are.same({}, shown(), "what the chat does not show is not found")
                assert.are.same({ "Nothing found" }, marks())
                find("")
                assert.are.equal(40, #shown())
            end)

            it("goes to a line you click, among what was said around it", function()
                find("line 20")
                client:run(window.bubbles[1].frame, "OnMouseUp")
                assert.is_false(window.find.shown)
                assert.is_true(window.title.shown)
                assert.are.equal(40, #shown())
                assert.are.equal(-window.bubbles[20].frame.points[1][5], window.scroll.scroll)
                local before = window.scroll.scroll
                client:run(window.bubbles[1].frame, "OnMouseUp")
                assert.are.equal(before, window.scroll.scroll, "only while searching")
            end)

            it("counts nothing as read", function()
                find("line")
                client:hear("CHAT_MSG_WHISPER", "line 41", "Bo")
                client:advance(5)
                assert.are.equal(1, Addon:Unread())
                client:run(window.find, "OnEscapePressed")
                assert.is_false(window.find.shown)
                client:advance(5)
                assert.are.equal(0, Addon:Unread())
            end)

            it("stops when you leave, send or press the button again", function()
                local function open()
                    if not window.find.shown then client:run(window.finder, "OnClick") end
                    find("nothing like it")
                end
                for what, stop in pairs({
                    ["another conversation"] = function()
                        Addon:OpenTalk("Cy")
                        Addon:OpenTalk("Bo")
                    end,
                    sent = function()
                        client:hear("CHAT_MSG_WHISPER_INFORM", "hi", "Bo")
                    end,
                    closed = function()
                        client:slash("")
                        client:slash("")
                    end,
                    button = function()
                        client:run(window.finder, "OnClick")
                    end,
                }) do
                    open()
                    stop()
                    assert.is_false(window.find.shown, what)
                    assert.is_true(#shown() >= 40, what)
                end
            end)

            it("has no button without a conversation", function()
                assert.is_true(window.finder.shown)
                Addon:CloseTalk()
                Addon:Refresh()
                assert.is_false(window.finder.shown)
            end)
        end)

        it("starts a conversation with a name you type", function()
            client:slash("")
            window.search:SetText(" bo ")
            client:run(window.search, "OnEnterPressed")
            assert.are.equal("Bo", window.key)
            assert.are.equal("", window.search.text)
            assert.are.same({ "Bo" }, rows())
            client:run(window.search, "OnEnterPressed")
            assert.are.equal("Bo", window.key)
            window.search:SetFocus()
            client:run(window.search, "OnEscapePressed")
            assert.is_nil(client.focus)
            client:slash("to bo smith")
            assert.are.equal("Bo Smith", window.key)
            client:slash("to ED-oak")
            assert.are.equal("Ed Oak", window.key)
            client:slash("to cy")
            assert.are.equal("Cy", window.key)
            client:slash("to")
            assert.are.equal("Cy", window.key)
            assert.are.same({ "Cy" }, rows(), "Bo was never spoken to")
        end)

        it("finds who a first name alone is, if only one can be", function()
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo Lee")
            client.friends["Di Far"] = { connected = true, level = 40 }
            client.guild = {
                { name = "Ed Oak-Doomhowl", level = 22, online = true },
                { name = "Fi Moe", level = 22, online = true },
                { name = "Bo Lee", level = 22, online = true },
            }
            client.friends["Fi Ray"] = { connected = true, level = 40 }
            client.bnet = {
                { bnetAccountID = 7, battleTag = "Cat#1", gameAccountInfo = { characterName = "Hal Oak" } },
                { bnetAccountID = 8, battleTag = "Dog#1" },
                { bnetAccountID = 9, battleTag = "Owl#1" },
                { bnetAccountID = 10, battleTag = "Owl#22" },
            }
            for typed, found in pairs({
                hal = "Hal Oak",
                DOG = "bn:Dog#1",
                ["owl#22"] = "bn:Owl#22",
                owl = "Owl",
                bo = "Bo Lee",
                di = "Di Far",
                ED = "Ed Oak",
                fi = "Fi",
                gus = "Gus",
            }) do
                Addon:StartTalk(typed)
                assert.are.equal(found, window.key)
            end
        end)

        it("shows a Battle.net friend's real name only if you want, and never keeps it", function()
            client.bnet = {
                { bnetAccountID = 7, battleTag = "Cat#1", accountName = "|Kq1|k", friendLevel = 2 },
                { bnetAccountID = 8, battleTag = "Dog#1", accountName = "|Kq2|k", friendLevel = 1 },
            }
            client:hear("CHAT_MSG_BN_WHISPER", "yo", "|Kq2|k", { bnet = 8 })
            client:hear("CHAT_MSG_BN_WHISPER", "yo", "|Kq1|k", { bnet = 7 })
            Addon:OpenTalk("bn:Cat#1")
            assert.are.equal("Cat", window.title.text)
            Addon.db.profile.realNames = true
            Addon:Refresh()
            assert.are.equal("|Kq1|k", window.title.text)
            local names = rows()
            table.sort(names)
            assert.are.same({ "Dog", "|Kq1|k" }, names)
            assert.are.equal("Cat", Addon:Talk("bn:Cat#1").name)
        end)

        it("shows the last name in grey", function()
            client.players["Player-1"] = { class = "MAGE", name = "Bo" }
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo Lee", { guid = "Player-1" })
            assert.are.equal("Bo |cff8c8c8cLee|r", window.title.text)
            assert.are.same({ "Bo |cff8c8c8cLee|r" }, rows())
        end)

        it("shows the level on the class icon, unless both of you are at the top", function()
            client.players["Player-1"] = { class = "MAGE", name = "Bo" }
            client.friends.Bo = { connected = true, level = 40, area = "Westfall" }
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo", { guid = "Player-1" })
            local function levels()
                local list = row("Bo").level
                assert.are.equal(list.circle.shown, window.level.circle.shown)
                assert.are.equal(list.text.text, window.level.text.text)
                return list.circle.shown and list.text.text or nil
            end
            assert.are.equal("40", levels())
            client.friends.Bo.level = 60
            Addon:Refresh()
            assert.is_nil(levels())
            client.level = 59
            Addon:Refresh()
            assert.are.equal("60", levels())
            Addon.db.profile.levels = false
            Addon:Refresh()
            assert.is_nil(levels())
            Addon.db.profile.levels = true
            Addon:Talk("Bo").class = nil
            Addon:Refresh()
            assert.is_nil(levels(), "no icon to put it on")
            Addon:Forget("Bo")
            Addon:CloseTalk()
            Addon:Refresh()
            assert.is_false(window.level.circle.shown)
        end)

        it("shows yours right and theirs left, the time, and a line for each day", function()
            local today = client.clock
            client.clock = today - 3 * 86400
            client:hear("CHAT_MSG_WHISPER", "first", "Bo")
            client.clock = today - 86400
            client:advance(0.6)
            client:hear("CHAT_MSG_WHISPER", "second", "Bo")
            client.clock = today
            client:hear("CHAT_MSG_WHISPER_INFORM", "third", "Bo")
            client:fire("CHAT_MSG_AFK", "eating", "Bo", "", "", "", "", 0, 0, "", 0, 999)
            assert.are.same({ "first", "second", "third" }, shown())
            assert.are.same({ os.date("%d-%m-%Y", today - 3 * 86400), "Yesterday", "Today", "Away: eating" }, marks())
            assert.are.equal("TOPLEFT", window.bubbles[1].frame.points[1][1])
            assert.are.equal("TOPRIGHT", window.bubbles[3].frame.points[1][1])
            assert.are.equal("20:15", window.bubbles[3].clock.text)
            local widest = window.bubbles[3].frame.width
            client:hear("CHAT_MSG_WHISPER", ("long "):rep(60), "Bo")
            assert.is_true(window.bubbles[4].frame.width > widest)
            assert.is_true(window.bubbles[4].frame.width < window.scroll.width)
            assert.is_true(window.bubbles[4].frame.height > window.bubbles[3].frame.height)
        end)

        it("stays at the newest, unless you scrolled up", function()
            for i = 1, 40 do
                client:advance(0.6)
                client:hear("CHAT_MSG_WHISPER", "line " .. i, "Bo")
            end
            local bottom = window.scroll.scroll
            assert.is_true(bottom > 0)
            client:run(window.scroll, "OnMouseWheel", 1)
            local up = window.scroll.scroll
            client:advance(0.6)
            assert.is_true(up < bottom)
            client:hear("CHAT_MSG_WHISPER", "more", "Bo")
            assert.are.equal(up, window.scroll.scroll)
            for _ = 1, 100 do
                client:run(window.scroll, "OnMouseWheel", -1)
            end
            assert.is_true(window.scroll.scroll > bottom)
            for _ = 1, 100 do
                client:run(window.scroll, "OnMouseWheel", 1)
            end
            assert.are.equal(0, window.scroll.scroll)
        end)

        it("leaves out what an addon sent, until you ask", function()
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            assert.is_false(window.automatic.shown)
            client:hear("CHAT_MSG_WHISPER", "[Lightsworn] Please give: Might", "Bo")
            assert.are.same({ "hi" }, shown())
            assert.are.equal("Show 1 automatic", window.automatic.label.text)
            assert.are.equal("hi", row("Bo").preview.text)
            client:run(window.automatic, "OnClick")
            assert.are.same({ "hi", "[Lightsworn] Please give: Might" }, shown())
            assert.are.equal("Hide 1 automatic", window.automatic.label.text)
            assert.are_not.same(window.bubbles[1].text.color, window.bubbles[2].text.color, "looks different")
        end)

        it("opens links, and takes a shift-clicked one in what you type", function()
            client:hear("CHAT_MSG_WHISPER", "|Hitem:6948|h[Hearthstone]|h", "Bo")
            client:run(window.bubbles[1].frame, "OnHyperlinkClick", "item:6948", "[Hearthstone]", "LeftButton")
            assert.are.same({ "item:6948" }, client.links)
            ChatFrameUtil.InsertLink("[Sword]")
            assert.is_nil(window.entry.text ~= "" and window.entry.text or nil)
            window.entry:SetFocus()
            ChatFrameUtil.InsertLink("[Sword]")
            assert.are.equal("[Sword]", window.entry.text)
        end)

        it("shows class, level and place, and who it is with", function()
            client.players["Player-1"] = { class = "MAGE", name = "Bo" }
            client.friends.Bo = { connected = true, level = 40, area = "Westfall" }
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo", { guid = "Player-1" })
            assert.are.equal("Bo", window.title.text)
            assert.are.equal("Level 40, Westfall", window.status.text)
            assert.is_true(window.icon.shown)
            client.bnet = { { bnetAccountID = 7, battleTag = "Cat#1234" } }
            client:hear("CHAT_MSG_BN_WHISPER", "yo", "|Kq1|k", { bnet = 7 })
            client:run(row("Cat").frame, "OnClick", "LeftButton")
            assert.is_true(window.icon.shown)
        end)

        it("shows what a Battle.net friend plays now, in grey while they are offline", function()
            local game = { clientProgram = "WoW", isOnline = true }
            client.bnet = { { bnetAccountID = 7, battleTag = "Cat#1", gameAccountInfo = game } }
            client:hear("CHAT_MSG_BN_WHISPER", "yo", "|Kq1|k", { bnet = 7 })
            local function icon()
                local list = row("Cat").icon
                assert.is_true(list.shown)
                assert.are.equal(list.atlas, window.icon.atlas)
                assert.are.equal(list.desaturated, window.icon.desaturated)
                return list.atlas, list.desaturated
            end
            local function change(program, online)
                game.clientProgram, game.isOnline = program, online
                client:fire("BN_FRIEND_INFO_CHANGED", 1):fire("BN_FRIEND_INFO_CHANGED", 1):advance(1)
            end
            assert.are.same({ "battlenet-clienticon-wow", false }, { icon() })
            change("Fen", true)
            assert.are.same({ "battlenet-clienticon-app", false }, { icon() }, "a game without an icon")
            change("", false)
            assert.are.same({ "battlenet-clienticon-app", true }, { icon() })
            assert.are.equal("Offline", window.status.text)
            client.bnet = {}
            Addon:Refresh()
            assert.are.same({ "battlenet-clienticon-app", true }, { icon() }, "no friend any more")
            client.players["Player-1"] = { class = "MAGE", name = "Bo" }
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo", { guid = "Player-1" })
            Addon:OpenTalk("Bo")
            assert.is_false(window.icon.desaturated, "a class icon has its colours again")
            window.frame:Hide()
            change("WoW", true)
        end)

        it("has a menu on each conversation", function()
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            client:run(row("Bo").frame, "OnClick", "RightButton")
            client.menu["Invite to group"]()
            assert.are.same({ "Bo" }, client.invited)
            client.menu["Delete conversation"]()
            assert.are.same({}, rows())
            assert.is_nil(window.key)
            assert.are.same({}, shown())
            client.bnet = { { bnetAccountID = 7, battleTag = "Cat#1234" } }
            client:hear("CHAT_MSG_BN_WHISPER", "yo", "|Kq1|k", { bnet = 7 })
            client:run(row("Cat").frame, "OnClick", "RightButton")
            assert.is_nil(client.menu["Invite to group"])
        end)

        it("scrolls the conversations when there are more than fit", function()
            for i = 10, 49 do
                client.clock = client.clock + 1
                client:hear("CHAT_MSG_WHISPER", "hi", "Bo" .. i)
            end
            assert.are.equal("Bo49", rows()[1])
            client:run(window.list, "OnMouseWheel", -1)
            assert.are.equal("Bo48", rows()[1])
            client:run(window.list, "OnMouseWheel", 1)
            client:run(window.list, "OnMouseWheel", 1)
            assert.are.equal("Bo49", rows()[1])
        end)

        it("stands where and as large as you left it", function()
            client:slash("")
            client:run(window.frame, "OnDragStart")
            window.frame.points = { { "TOPLEFT", UIParent, "TOPLEFT", 30, -40 } }
            client:run(window.frame, "OnDragStop")
            client:run(window.grip, "OnMouseDown")
            window.frame:SetSize(700, 500)
            client:run(window.grip, "OnMouseUp")
            client:logout()
            start({ saved = Saved() })
            assert.are.same({ "TOPLEFT", UIParent, "TOPLEFT", 30, -40 }, window.frame.points[1])
            assert.are.equal(700, window.frame.width)
        end)

        it("follows the font size, and tells the launchers what is new", function()
            Addon.db.profile.open = "never"
            local broker = LibStub("LibDataBroker-1.1"):GetDataObjectByName(Addon.NAME)
            assert.are.equal(Addon.NAME, broker.text)
            client:hear("CHAT_MSG_WHISPER", "hi", "Bo")
            assert.are.equal("1 new", broker.text)
            local told = {}
            broker.OnTooltipShow({
                AddLine = function(_, text)
                    told[#told + 1] = text
                end,
            })
            assert.are.equal(Addon.NAME, told[1])
            broker.OnClick(nil, "LeftButton")
            assert.is_true(window.frame.shown)
            assert.are.equal("Bo", window.key, "opens at what is new")
            client:advance(3)
            assert.are.equal(Addon.NAME, broker.text)
            broker.OnClick(nil, "RightButton")
            assert.is_table(LibStub("AceConfigDialog-3.0").OpenFrames[Addon.NAME])
            Addon.db.profile.fontSize = 16
            Addon:ApplySettings()
            assert.are.equal(16, window.bubbles[1].text.font[2])
        end)
    end)
end
