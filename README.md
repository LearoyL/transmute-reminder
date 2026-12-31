# Transmute Reminder

**Never leave a crafting cooldown sitting unused.** Transmute Reminder is an addon for WoW: Forever that shows the long profession cooldowns of all your characters in one window, and reminds you every day until you use them. It covers transmutes, Mooncloth, the Salt Shaker and more.

![The window and the reminder banner](docs/window.png)

*Previews are drawn from the addon's own layout, outside the game. Character names are made up, and the item icons show as plain colours.*

## What it does

- **All your characters in one window.** Each cooldown has a dial that fills as time passes, with the time left and the day and hour it will be ready.
- **Daily reminder.** A banner and a sound when you log in, once a day until you use the cooldown. It waits until you are out of combat and has a one-hour snooze.
- **Ready alert.** The same banner the moment a cooldown finishes while you are playing.
- **Materials check.** See whether that character has the materials, as last seen in their bags.
- **Minimap button** with the number of cooldowns that are ready.
- **Five themes:** Midnight Gold, Hearth Gold, Felfire, Moonwell and Parchment.
- **Resizable.** Drag the bottom right corner, or shrink the window to a small strip of dials.

![The five themes](docs/themes.png)

## Cooldowns it tracks

| Profession | Cooldown | About how long |
|---|---|---|
| Alchemy | Arcanite Bar, Legionite Bar | 47 hours |
| Alchemy | Elemental transmutes | 23 hours |
| Alchemy | Refined Scale of Onyxia, Elemental Fire, Gold Bar, Truesilver Bar | 2 hours or less |
| Tailoring | Mooncloth | 95 hours |
| Leatherworking | Salt Shaker | 71 hours |
| Engineering | Snowmaster 9000 | 23 hours |
| Blacksmithing | Signet of Expertise | 3 hours |
| Any character | Dedicated Study perk | 23 hours |

- The times are starting values. The addon always follows the time the game reports.
- Most alchemy transmutes share one cooldown, so each character gets one card for them. Gold Bar and Truesilver Bar have their own.
- The Salt Shaker, Snowmaster 9000 and Signet of Expertise appear once a character has the item and the skill to use it.
- Gold Bar, Truesilver Bar and the Signet of Expertise start switched off. You can choose what to track in settings.

## Install

1. Install [Transmute Reminder from CurseForge](https://www.curseforge.com/wow/addons/transmute-reminder). To install by hand instead, copy the files into a folder named `TransmuteReminder` inside the WoW: Forever client's `Interface/AddOns` folder.
2. Start the game and log in to each character once.
3. Open that character's Alchemy or Tailoring window if they have one. After that, every character shows all the timers.

Reminders appear while you are in the game. Addons cannot send alerts to your desktop or phone.

## Commands

- `/transmute` or `/tmr` opens and closes the window.
- `/transmute test` previews the reminder.
- `/transmute debug` prints the cooldowns the game reports. Please include this when you report a problem.

Found a bug or missing a cooldown? [Open an issue](https://github.com/LearoyL/transmute-reminder/issues).

## Development

Target interface: WoW: Forever `16001`. The tests run outside the game with Lua 5.1, from this folder:

```
mkdir -p tests/out
lua5.1 tests/test.lua
lua5.1 tests/reload.lua
lua5.1 tests/tools.lua
```

To publish a new version, add it to `CHANGELOG.md`, change `## Version` in `TransmuteReminder.toc`, and push to `main`. A workflow tags the new version, packages it and uploads it to CurseForge. That needs a `CF_API_KEY` secret in this repository.

## License

MIT, see `LICENSE`. The bundled fonts, Marcellus and Barlow Semi Condensed, use the SIL Open Font License. Their licence files are in `Media/Fonts`.
