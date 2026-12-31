# Lumen

**Never lose your cursor again.**

**[Download Lumen on CurseForge](https://www.curseforge.com/wow/addons/lumen-forever)**

Lumen is a World of Warcraft: Forever addon that puts a glowing ring around your mouse cursor and a fading trail behind it, so you can always find it in a crowded fight. It can also show your GCD, casts, swing timer, power and combo points around the cursor, where you're already looking.

![Lumen's settings](media/2-settings.png)

## Features

- **Ring:** thirteen styles, any colour, class colour or rainbow
- **Trail:** eighteen kinds, from soft glows to falling leaves and lightning
- **Timers:** GCD, casts, channels, melee and ranged swings, power and combo points, each with its own switch
- **Extras:** sonar pings, fireworks, and a sword for your cursor's gauntlet
- **Reactions:** grows and changes colour over enemies and friends, shows itself when you hold a key, flares when you shake the mouse
- **Looks:** one for each class, fourteen more, a random one when you press Surprise me, and short codes for sharing yours
- **Live settings:** click any part of the picture to edit it, and see each change as you make it
- **Match my class:** each character wears its own class's look, even on a shared profile
- **Profiles:** share one setup across characters, or keep them separate
- **Languages:** English, German, Spanish and French

![A look for each of the nine classes](media/7-class-looks.png)

![The other fourteen looks, and a random one](media/6-all-looks.png)

## Installing

1. Install [Lumen Forever from CurseForge](https://www.curseforge.com/wow/addons/lumen-forever). The CurseForge app keeps it up to date for you. If you download the zip there instead, copy its `Lumen` folder into `World of Warcraft\_forever_\Interface\AddOns\`.
2. Fully restart the game. `/reload` doesn't pick up new files.
3. Type `/lumen`.

If you've put a backup in `Settings.lua`, copy it somewhere safe before you update, because the new version comes with a blank one. Your normal saved settings aren't affected.

## Commands

| Command | What it does |
| --- | --- |
| `/lumen` | open the settings |
| `/lumen tour` | a short tour of the settings |
| `/lumen toggle` | switch Lumen on or off |
| `/lumen undo` | take back the last look or reset |
| `/lumen surprise` | roll a random look |
| `/lumen share`, `/lumen import` | copy your look as a code, or paste one in |
| `/lumen gcd`, `/lumen swing`, `/lumen power` | go straight to that part |
| `/lumen reactions` | hovering, key pings and shaking |
| `/lumen report` | copy a report for a bug |
| `/lumen help` | list the commands |

## Game versions

Built for and tested on World of Warcraft: Forever. It's also listed for retail 12.1.5, where it should work but hasn't had the same testing. The Classic versions aren't supported: Lumen hasn't been tested on them.

## Reporting a bug

Type `/lumen report`, copy the text into a new issue, and add a line about what went wrong and what you were doing. The report has your Lumen settings, game version, class and addon list, with no character or realm names.

## The code

Lumen is plain Lua with no libraries. The addon is in `Lumen/`:

| File | What's in it |
| --- | --- |
| `Core.lua` | the ring, trail, looks, profiles, undo and commands |
| `Editor.lua` | the settings pages, live picture and tour |
| `Classes.lua` | the class looks and Match my class |
| `Reactions.lua` | hovering and key pings |
| `GCD.lua`, `Cast.lua`, `Swing.lua`, `Power.lua` | the timers |
| `Share.lua` | look codes and Surprise me |
| `Locale_*.lua` | translations, written by `tools/locales/gen_locales.py` |

The tests run the addon's real code against a small stand-in for the game:

```
pip install lupa pillow
python3 test/run.py
```

`tools/textures.py` draws the class looks' textures, and `tools/screenshots.py` draws the pictures on this page.

[Changelog](CHANGELOG.md)
