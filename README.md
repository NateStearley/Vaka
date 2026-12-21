# Vaka

A macOS menu bar app that controls when your Mac falls asleep, including with the lid closed.
*Vaka* is Icelandic for being awake, or keeping watch.

The icon is a bindrune: ᚢᛅᚴᛅ, "vaka" in the Viking Age runes, joined into one mark.

## Build

    ./Scripts/build.sh      # makes build/Vaka.app
    swift test              # runs the tests

Move `Vaka.app` to `/Applications` before turning on the lid option or "Open at login",
because macOS remembers where the app was when you allowed it.

Staying awake with the lid closed needs a build signed with an Apple Development or
Developer ID certificate. To give the app to other people, sign it with a Developer ID
certificate and notarize it.

## How it works

| Option | Mechanism |
| --- | --- |
| System sleep, display sleep | Standard macOS power assertions, dropped automatically if the app exits |
| Sleep when the lid is closed | `pmset disablesleep`, set by a small root helper you approve once |

The helper keeps the override only while the app is connected to it. If the app quits or
crashes, the helper turns normal sleep back on, and puts the Mac to sleep if the lid is
already shut. If the helper itself dies, it cleans up the next time it starts, including
after a reboot. It accepts connections only from Vaka signed by the same team.

If the Mac ever refuses to sleep after removing the app: `sudo pmset -a disablesleep 0`

## Layout

- `Sources/VakaCore`: the rules for when to stay awake, and the safe on/off override
- `Sources/Vaka`: the menu bar app
- `Sources/VakaHelper`: the root helper
