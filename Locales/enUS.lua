local addonName = ...

-- English, the default: a missing translation falls back to these.
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)

L.GENERAL = "General"
L.HELP_OPTIONS = "opens or closes the options"
L.HELP_TO = "opens a conversation"
L.HELP_NAME = "name"
-- The window.
L.SEARCH = "Whisper to..."
L.FIND = "Search"
L.NOTHING_FOUND = "Nothing found"
L.EMPTY = "Pick a conversation, or type a name on the left."
L.TODAY = "Today"
L.PARTS = "%dx"
L.NEWEST = "Newest"
L.NEW_LINE = "New"
L.YESTERDAY = "Yesterday"
L.SHOW_AUTOMATIC = "Show %d automatic"
L.HIDE_AUTOMATIC = "Hide %d automatic"
L.INVITE = "Invite to group"
L.PIN = "Pin to the top"
L.UNPIN = "Unpin"
L.MUTE = "Mute"
L.UNMUTE = "Unmute"
L.DELETE = "Delete conversation"
L.LEVEL = "Level %d"
L.OFFLINE = "Offline"
-- Remarks in a conversation.
L.AWAY = "Away: %s"
L.BUSY = "Busy: %s"
L.WENT_OFFLINE = "%s is offline."
-- In the chat, for a whisper that could not be sent.
L.LOCKED =
    "The game takes no whispers from addons right now. What you typed is still there; use the chat, or try again after the fight."
L.NO_FRIEND = "%s is not among your Battle.net friends right now."
-- The minimap button and other launchers.
L.NEW = "%d new"
L.BROKER_HINT = "Click: open or close the window. Right-click: options."
-- The settings.
L.HIDE = "Keep whispers out of the chat"
L.HIDE_DESC =
    "They only show in the window. What the game hides from addons, as in boss fights, still goes to the chat."
L.OPEN = "A whisper opens the window"
L.OPEN_ALWAYS = "Always"
L.OPEN_PEACE = "Not in a fight, or while busy (/dnd)"
L.OPEN_NEVER = "Never"
L.TAKEOVER = "Whispering opens the window"
L.TAKEOVER_DESC =
    "Whisper in the menu of a player, and the game's keys to reply and to whisper again. In a fight, and while the game restricts chat, they open the chat as always."
L.KEEP = "Keep conversations"
L.KEEP_DESC =
    "What was said, for each of your characters; with Battle.net friends for all of them. No more than the last 200 whispers each."
L.KEEP_SESSION = "Until you log out or reload"
L.KEEP_WEEK = "A week"
L.KEEP_MONTH = "A month"
L.KEEP_YEAR = "A year"
L.KEEP_ALWAYS = "Always"
L.SOUND = "Sound for a whisper"
L.SOUND_DESC = "While whispers show in the chat, the game makes the sound."
L.MINIMAP = "Minimap button"
L.READ_DELAY = "Read after"
L.READ_DELAY_DESC =
    "How many seconds the end of a conversation is in view before its whispers count as read. An answer counts at once."
L.FONT_SIZE = "Text size"
L.BUBBLES = "Bubbles"
L.BUBBLES_DESC = "Off: plain lines, as in the chat."
L.JOIN = "Join long messages"
L.JOIN_DESC = "Whispers from somebody within half a second of each other show as one."
L.LEVELS = "Level on the class icon"
L.LEVELS_DESC =
    "In a circle, as on your own unit frame, once the game told it: of friends, guildmates, and who is in the group or in sight. Not while both of you are at the highest level."
L.REAL_NAMES = "Real names"
L.REAL_NAMES_DESC =
    "Of friends you share your real name with (Real ID), in place of their BattleTag. Mind it when you stream or share screenshots."
L.ELVUI = "ElvUI's look"
L.ELVUI_DESC = "With ElvUI, after a /reload."
L.BALLOON = "Balloon"
L.BALLOON_DESC =
    "While the window is closed: how many whispers are new. Click it to open the window, drag it to move it. A minimized window always leaves it."
L.BALLOON_NEW = "With new whispers"
L.BALLOON_ALWAYS = "Always"
L.BALLOON_NEVER = "Only when minimized"
L.BALLOON_DIGITS = "Digits in the balloon"
L.BALLOON_DIGITS_DESC = "1 counts to 9+, 2 to 99+, 3 to 999+."
L.BALLOON_BLINK = "Balloon blinks"
L.GLANCE = "Preview beside the balloon"
L.GLANCE_DESC = "How many seconds a new whisper shows there. Click it to answer. 0: never."
L.AUTOMATIC_SHOW = "Show automatic whispers"
L.AUTOMATIC_SHOW_DESC =
    "What an addon sent you, or sent for you. Hidden, they also make no sound and do not open the window."
L.AUTOMATIC = "Automatic is a whisper that reads"
L.AUTOMATIC_DESC =
    "One per line, * stands for anything. For whispers from now on. What you send yourself is never automatic: what you did not type always is."
L.WIPE = "Delete every conversation"
L.WIPE_CONFIRM =
    "Delete every conversation of this character, and those with Battle.net friends? They cannot be brought back."
