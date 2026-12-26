-- The preview beside the balloon (UI\Glance.lua).

for look, elvui in pairs({ plain = false, ["ElvUI's"] = true }) do
    describe("the preview beside the balloon, " .. look .. " look", function()
        local client, Addon, glance

        local function hear(text, sender)
            client:advance(0.6)
            client:hear("CHAT_MSG_WHISPER", text, sender)
        end

        before_each(function()
            client = NewClient({ elvui = elvui }):login()
            Addon, glance = client.Addon, client.Addon.glance
            Addon.db.profile.open = "never"
        end)
        after_each(function()
            assert.are.same({}, client.errors)
        end)

        it("says who and what for a while", function()
            assert.is_false(glance.frame.shown)
            hear("hi there", "Bo Lee")
            assert.is_true(glance.frame.shown)
            assert.are.equal("Bo |cff8c8c8cLee|r", glance.name.text)
            assert.are.equal("hi there", glance.text.text)
            client:advance(4)
            hear("me too", "Cy")
            assert.are.equal("me too", glance.text.text)
            client:advance(4)
            assert.is_true(glance.frame.shown, "counts from the last one")
            client:advance(3)
            assert.is_false(glance.frame.shown)
        end)

        it("opens that conversation to answer when clicked", function()
            hear("hi", "Bo")
            hear("hi", "Cy")
            client:run(glance.frame, "OnClick")
            assert.are.equal("Cy", Addon.window.key)
            assert.are.equal(Addon.window.entry, client.focus)
            assert.is_false(glance.frame.shown)
        end)

        it("is gone with the balloon, and does not come back with it", function()
            hear("hi", "Bo")
            client:slash("")
            assert.is_false(glance.frame.shown)
            client:slash("")
            assert.is_true(Addon.balloon.frame.shown)
            assert.is_false(glance.frame.shown)
        end)

        it("does not show while the window or no balloon is there, or nobody may disturb you", function()
            Addon.db.profile.balloon = "never"
            hear("hi", "Bo")
            assert.is_false(glance.frame.shown)
            Addon.db.profile.balloon = "new"
            client.busy = true
            hear("hi", "Bo")
            assert.is_false(glance.frame.shown)
            client.busy = false
            Addon:Talk("Bo").muted = true
            hear("hi", "Cy")
            client:advance(6)
            hear("hi", "Bo")
            assert.is_false(glance.frame.shown, "muted")
            hear("[Lightsworn] Please give: Might", "Cy")
            assert.is_false(glance.frame.shown, "automatic")
            client:hear("CHAT_MSG_WHISPER_INFORM", "hello", "Di")
            assert.is_false(glance.frame.shown, "your own")
            Addon.db.profile.glance = 0
            hear("hi", "Di")
            assert.is_false(glance.frame.shown, "switched off")
            Addon.db.profile.glance = 6
            client:slash("")
            hear("hi", "Di")
            assert.is_false(glance.frame.shown, "the window is open")
        end)

        it("keeps the start of a long message", function()
            hear("one", "Bo")
            client:hear("CHAT_MSG_WHISPER", "two", "Bo")
            assert.are.equal("one", glance.text.text)
        end)

        it("stands on the side of the balloon with the most room", function()
            Addon.balloon.frame.center = { 1800, 500 }
            hear("hi", "Bo")
            assert.are.equal("RIGHT", glance.frame.points[1][1])
            Addon.balloon.frame.center = { 100, 500 }
            hear("hi", "Bo")
            assert.are.equal("LEFT", glance.frame.points[1][1])
            assert.are.equal(1, #glance.frame.points)
        end)
    end)
end
