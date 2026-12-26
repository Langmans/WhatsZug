---@meta
-- The addon's own types, for the language server only: not in the .toc.

---@class Addon: AceAddon, AceConsole-3.0, AceEvent-3.0
---@field L table<string, string> the texts in the client's language
---@field NAME string the folder's name
---@field SLASH_ALIAS string the slash command's short name
---@field isEra boolean Classic Era rather than WoW: Forever
---@field db AddonDB
---@field AUTOMATIC string the patterns to start with
---@field Skin AddonSkin
---@field window AddonWindow
---@field balloon AddonBalloon
---@field glance AddonGlance
---@field lastTold? string the conversation the player whispered in last
---@field DevOptions? fun(self: Addon): table only in a copy straight from the repository

---A setting's value.
---@alias GameValue string|number|boolean

---@class AddonDB: AceDBObject-3.0
---@field profile AddonProfile
---@field global AddonGlobal
---@field char { talks: table<string, AddonTalk> }

---@class AddonProfile
---@field hide boolean
---@field open "always"|"peace"|"never"
---@field takeover boolean whispering starts in the window
---@field sound boolean
---@field keep "session"|"week"|"month"|"year"|"always"
---@field automatic string
---@field showAutomatic boolean
---@field readDelay number
---@field bubbles boolean
---@field join boolean
---@field fontSize number
---@field levels boolean
---@field realNames boolean of Real ID friends
---@field elvui boolean
---@field minimap LibDBIcon.button.DB
---@field window AddonPlace
---@field balloon "new"|"always"|"never"
---@field balloonDigits number
---@field balloonBlink boolean
---@field glance number seconds, 0 for never
---@field balloonPlace AddonSpot

---@class AddonSpot
---@field point FramePoint
---@field relPoint FramePoint
---@field x number
---@field y number

---@class AddonBalloon
---@field frame Button
---@field count FontString
---@field blink AnimationGroup

---@class AddonGlance the preview beside the balloon
---@field frame Button
---@field name FontString
---@field text FontString
---@field key string whose whisper it shows
---@field turn number which time it is shown

---@class AddonPlace: AddonSpot
---@field width number
---@field height number

---@class AddonLine
---@field at number when, as time() has it
---@field kind AddonLineKind
---@field text string
---@field shown? string as the chat would show it, when that differs
---@field automatic? boolean an addon made it
---@field joined? boolean the rest of the line before it

---@class AddonTalk
---@field name string
---@field class? string WARRIOR
---@field guid? string
---@field level? number the last one known
---@field last number when the last line that is not automatic came; 0 for none
---@field unread number
---@field pinned? boolean on top of the list
---@field muted? boolean no sound, no window, not counted
---@field lines AddonLine[]

---@class AddonColor
---@field r number
---@field g number
---@field b number

---@class AddonBubble
---@field frame BackdropTemplate|Frame
---@field line? AddonLine what it shows, the first of what came together
---@field text FontString
---@field clock FontString

---@class AddonLevel
---@field circle Texture
---@field text FontString

---@class AddonRow
---@field key string
---@field frame Button
---@field back Texture
---@field icon Texture
---@field level AddonLevel on the icon
---@field name FontString
---@field clock FontString
---@field unread FontString
---@field preview FontString
---@field pin Texture
---@field mute Texture

---@class AddonLabelButton: Button
---@field label FontString

---@class AddonWindow
---@field frame Frame
---@field key? string the open conversation
---@field waiting? string the conversation to open after the fight
---@field firstNew? AddonLine what the line "New" is above
---@field newAt? number how far down that line is
---@field toNew? boolean scroll to it, for the conversation was just opened
---@field finder Button opens the search
---@field find EditBox the words to look for
---@field finding? string those words, in small letters
---@field target? AddonLine the line to scroll to
---@field targetAt? number how far down it is
---@field reading? AddonTalk the conversation for which the time until it is read runs
---@field readingCount? number how many were new in it then
---@field turn number which of those times is the last
---@field rule Texture the stroke above "New"
---@field parts FontString how many whispers what is typed takes
---@field jump AddonLabelButton to the end of the conversation
---@field minimized? boolean down to its balloon
---@field close Button
---@field minimize AddonLabelButton
---@field first number how many conversations the list is scrolled past
---@field atEnd boolean the conversation is scrolled to its end
---@field rows AddonRow[]
---@field bubbles AddonBubble[]
---@field marks FontString[] the days and remarks
---@field list Frame
---@field search EditBox
---@field icon Texture
---@field level AddonLevel on the icon
---@field title FontString
---@field status FontString
---@field automatic AddonLabelButton
---@field empty FontString
---@field scroll ScrollFrame
---@field page Frame
---@field entry EditBox
---@field grip Button

---@class AddonGlobal
---@field dev? AddonDevData
---@field friends table<string, AddonTalk>

---@class AddonDevData
---@field on boolean the dev screenshots are switched on
---@field shots table<string, string> when each kind was shot, which finds its screenshot

---@class AddonCommand
---@field args string what it takes, for the list
---@field help string what it does
---@field run fun(rest: string)
