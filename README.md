# Transmute Reminder

Transmute Reminder is an addon for WoW: Forever. It shows transmute, Mooncloth, Salt Shaker and other profession cooldowns across your characters in one window, and reminds you each day until you have made the craft.

![The window and the reminder banner](docs/window.png)

*Previews are drawn from the addon's own layout, outside the game. Character names are made up, and the item icons show as plain colours.*

## What it does

- **One window for all your characters.** Each craft has a dial that fills as the cooldown runs, with the time left and the day and hour it will be ready.
- **Daily reminder.** A banner and a sound when you log in, once a day until you make the craft. It waits until you are out of combat and has a one-hour snooze.
- **Ready alert.** The same banner the moment a cooldown finishes while you are playing.
- **Materials check.** Each card shows whether that character has the materials, as last seen in their bags.
- **Minimap button** with the number of crafts that are ready.
- **Five themes:** Midnight Gold, Hearth Gold, Felfire, Moonwell and Parchment.
- **Resize** by dragging the bottom right corner, or shrink the window to a small strip of dials.

Addons only run while you are in the game, so reminders appear in game and not on your desktop or phone.

![The five themes](docs/themes.png)

## Crafts it tracks

- **Alchemy:** Arcanite Bar, Legionite Bar, the elemental transmutes, Refined Scale of Onyxia and Elemental Fire. These share one cooldown, so each character gets one card for them. Gold Bar and Truesilver Bar have their own.
- **Tailoring:** Mooncloth.
- **Leatherworking:** Salt Shaker.
- **Engineering:** Snowmaster 9000.
- **Blacksmithing:** Signet of Expertise.
- **Any character:** the Dedicated Study perk.

Tools such as the Salt Shaker appear once a character owns one and has the skill to use it.

Short cooldowns, such as Gold Bar and the Signet of Expertise, start switched off. You can turn them on in settings.

## Install

Copy the files into a folder named `TransmuteReminder` inside the WoW: Forever client's `Interface/AddOns` folder, then start the game.

Log in to each character once and open its Alchemy or Tailoring window. After that, every character shows all the timers.

## Commands

- `/transmute` or `/tmr` opens and closes the window.
- `/transmute test` previews the reminder.
- `/transmute debug` prints the cooldowns the game reports, for bug reports.

## Development

Target interface: WoW: Forever `16001`. The tests run outside the game with Lua 5.1, from this folder:

```
mkdir -p tests/out
lua5.1 tests/test.lua
lua5.1 tests/reload.lua
lua5.1 tests/tools.lua
```

To publish a new version, change `## Version` in `TransmuteReminder.toc`, add it to `CHANGELOG.md`, and push a tag such as `v0.3.3`. The release workflow packages it and uploads it to CurseForge. That needs a `CF_API_KEY` secret in this repository.

## License

MIT, see `LICENSE`. The bundled fonts, Marcellus and Barlow Semi Condensed, use the SIL Open Font License. Their licence files are in `Media/Fonts`.
