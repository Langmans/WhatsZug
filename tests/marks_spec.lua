-- Pinned and muted conversations (Core\Talks.lua, UI\Window.lua).

describe("a conversation", function()
    local client, Addon, window

    local function start(opts)
        client = NewClient(opts):login()
        Addon, window = client.Addon, client.Addon.window
    end
    local function rows()
        local out = {}
        for _, row in ipairs(window.rows) do
            if row.frame.shown then out[#out + 1] = row.name.text end
        end
        return out
    end
    ---Picks an entry of a conversation's menu, as a right-click on it does.
    local function pick(name, entry)
        for _, row in ipairs(window.rows) do
            if row.frame.shown and row.name.text == name then client:run(row.frame, "OnClick", "RightButton") end
        end
        assert(client.menu[entry], "no " .. entry)()
    end
    local function hear(text, sender)
        client.clock = client.clock + 1
        client:advance(0.6)
        client:hear("CHAT_MSG_WHISPER", text, sender)
    end

    before_each(function()
        start()
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    describe("that is pinned", function()
        it("stays on top, with a mark, until it is unpinned", function()
            hear("hi", "Bo")
            hear("hi", "Cy")
            assert.are.same({ "Cy", "Bo" }, rows())
            assert.is_false(window.rows[2].pin.shown)
            pick("Bo", "Pin to the top")
            assert.are.same({ "Bo", "Cy" }, rows())
            assert.is_true(window.rows[1].pin.shown)
            hear("again", "Cy")
            assert.are.same({ "Bo", "Cy" }, rows())
            pick("Bo", "Unpin")
            assert.are.same({ "Cy", "Bo" }, rows())
            assert.is_false(window.rows[2].pin.shown)
        end)

        it("outlives what was said in it", function()
            hear("hi", "Bo")
            hear("hi", "Cy")
            hear("hi", "Di")
            pick("Bo", "Pin to the top")
            pick("Cy", "Mute")
            local saved = Saved()
            client:logout()
            start({ saved = saved })
            client.clock = client.clock + 40 * 86400
            Addon:Prune()
            client:slash("")
            assert.are.same({ "Bo" }, rows(), "Cy has nothing to show")
            assert.are.equal("", window.rows[1].preview.text)
            assert.is_nil(Addon:Talk("Di"))
            assert.are.equal(0, Addon:Talk("Bo").unread)
            assert.is_true(Addon:Talk("Cy").muted)
        end)

        it("stays when conversations are kept until you log out", function()
            hear("hi", "Bo")
            hear("hi", "Cy")
            pick("Bo", "Pin to the top")
            Addon.db.profile.keep = "session"
            client:logout()
            start({ saved = Saved() })
            client:slash("")
            assert.are.same({ "Bo" }, rows())
            assert.are.same({}, Addon:Talk("Bo").lines)
        end)
    end)

    describe("that is muted", function()
        before_each(function()
            hear("hi", "Bo")
            pick("Bo", "Mute")
            client:advance(3)
            window.frame:Hide()
            wipe(client.sounds)
        end)

        it("comes in without a sound, the window or the balloon", function()
            hear("psst", "Bo")
            assert.are.same({}, client.sounds)
            assert.is_false(window.frame.shown)
            assert.is_false(Addon.balloon.frame.shown)
            assert.are.equal(0, Addon:Unread())
            assert.are.equal("Bo", client.told, "/r still answers")
            client.inCombat = true
            hear("psst", "Bo")
            client.inCombat = false
            client:fire("PLAYER_REGEN_ENABLED")
            assert.is_false(window.frame.shown)
        end)

        it("still counts in the list, with a mark, and is not what the window opens at", function()
            hear("psst", "Bo")
            Addon:CloseTalk()
            client:slash("")
            assert.is_nil(window.key)
            assert.are.equal("1", window.rows[1].unread.text)
            assert.is_true(window.rows[1].mute.shown)
        end)

        it("opens when you whisper them yourself, and rings again once unmuted", function()
            client:hear("CHAT_MSG_WHISPER_INFORM", "hello", "Bo")
            assert.is_true(window.frame.shown)
            pick("Bo", "Unmute")
            assert.is_false(window.rows[1].mute.shown)
            window.frame:Hide()
            hear("psst", "Bo")
            assert.are.equal(1, #client.sounds)
            assert.is_true(window.frame.shown)
        end)
    end)
end)
