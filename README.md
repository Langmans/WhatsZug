# WhatsZug

[![CI](https://github.com/Langmans/WhatsZug/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/WhatsZug/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW Forever](https://img.shields.io/badge/WoW-Forever%20(16001)-c79c6e)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Whispers in a window of their own, a tab per conversation, like a phone's messenger.

> [!NOTE]
> **Inspiration:** WhatsApp. I wanted my whispers like that in the game: a window of their own, a tab per
> conversation, and nothing lost in the chat.

![The window](docs/window.svg)

- **A tab per conversation**, the newest on top, with class icon, the time and how many are new. On the icon, in
  a circle as on your own unit frame, the level, unless you are both at the highest. A Battle.net friend has the
  icon of the game they are in, or of Battle.net itself, in grey while they are offline. Above the
  open one: level and place of friends, guildmates and who is in your group, or the character a Battle.net
  friend is on. A friend you added by character stays one conversation, whether Battle.net or the game brings the whisper. Conversations are kept for a month, or as long as you like.
- **First and last names**, as Forever has them: two people called Bo are two conversations. For somebody the window,
  your friends list or your guild knows, a first name is enough to start one, and for a Battle.net friend the
  BattleTag. Real ID friends go by their BattleTag too, unless you switch on their real names.
- **A line above what is new.** A conversation opens there, and counts as read once its end was in view for three
  seconds, or as long as you set; an answer counts at once.
- **Bubbles or plain lines**, as you like. Scrolled up, a button brings you back to the newest.
- **Long messages** are sent as several whispers, cut at a space and never in a link. What comes in that way, within
  half a second, shows as one.
- **Whispering starts here**: *Whisper* in the menu of a player, and the game's keys to reply (`R`) and to whisper
  again (`Shift-R`) open the conversation, ready to type. In a fight, and while the game restricts chat, they open
  the chat as always.
- **Pin and mute**: right-click a conversation. A pinned one stays on top, and in the list when its messages are
  gone. A muted one makes no sound, does not open the window and is not counted. While whispers also stay in the chat
  frame, the game makes its own sound there, for a muted one too.
- **Out of the chat frame**, if you want. Typing `/r` or `/w` in the chat keeps working, as do a click on a name
  there, *Send Message* in the friends list and the sound; what you send that way shows here too. Messages look as your chat makes them: item links, raid icons, ElvUI's smileys and web links.
- **Search a conversation** with the magnifying glass; click a line that was found to read what was said around it.
- **Arrow up in the box** brings back what you sent before, arrow down what you were typing.
- **Automatic whispers** are left out until you ask for them: *Show 3 automatic*, above the conversation. What
  you did not type yourself is automatic; what comes in is by its text: `[Addon] ...`, a bare *gz*, *thanks for
  the buff*. The list is yours to change.
- **A balloon** stays when you close or minimize the window: how many are new, blinking.
  Beside it a new whisper shows for a few seconds, as long as you set; click it to answer.

  ![A new whisper beside the balloon](docs/preview.svg)
- **Not in the way**: in a fight or while busy (`/dnd`) the window waits, and while you are away (`/afk`) nothing
  counts as read. It never takes the keyboard by itself.

| | |
|---|---|
| `/zug` | opens or closes the window |
| `/zug to <name>` | starts a conversation: `/zug to bo lee`, or `/zug to bo` |
| `/zug options` | the settings |

The minimap button does the same; it is a data broker too, for Titan Panel or ElvUI's datatexts. Right-click a
conversation to invite them, and to pin, mute or delete it. With ElvUI the window wears its look.

During boss fights and the like the game hides chat from addons. Those whispers go to the chat frame as always,
and are not kept.

## Options

![The options of WhatsZug: Keep whispers out of the chat; A whisper opens the window; Whispering opens the window; Keep conversations; Sound for a whisper; Minimap button; Read after; Text size; Bubbles; Join long messages; ElvUI's look; Balloon; Digits in the balloon; and more](docs/options.svg)

## Development

- `node tools/balloon.mjs` draws `Art/Balloon.tga`.
- `.lua\bin\lua.exe tests\check.lua`: StyLua, WoW Lua LS (type coverage must be 100%), then the
  specs with line coverage (must be 100%). `test --filter=x` for a partial run, `format` to
  format, `libs` to fetch `Libs\` from the `.pkgmeta` externals. Without `.lua\` yet, run
  `tests\setup-lua.ps1`.
- Every name the game sees is made from the folder name (`Addon.NAME`, `Addon.Global`);
  `tests/names_spec.lua` loads the addon as "Tester" to prove it.
- In a copy straight from the repository, General → Development switches on screenshots of
  the moments the in-game checks look at (`Core/Dev.lua`).

## License

MIT. The libraries it brings keep [their own](https://github.com/Langmans/WhatsZug/blob/main/Licenses/README.md).
