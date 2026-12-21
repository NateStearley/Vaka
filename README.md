# Vaka

A macOS menu bar app that controls when your Mac falls asleep, including with the lid closed.
*Vaka* is Icelandic for being awake, or keeping watch.

The icon is a bindrune: ᚢᛅᚴᛅ, "vaka" in the Viking Age runes, joined into one mark.

## Build

    ./Scripts/build.sh      # makes build/Vaka.app
    swift test              # runs the tests

The build is signed with your Apple Development certificate. Set `SIGN_IDENTITY` to use another.

## How it works

System and display sleep use standard macOS power assertions. Lid sleep uses the kernel's
`kPMSetClamshellSleepState` switch. Neither needs admin rights, and the app runs in the App
Sandbox, as the Mac App Store requires.

Assertions end when the app does. The lid switch does not: Vaka turns it off when it quits,
but a force-quit leaves it on until Vaka is opened again or the Mac restarts.

## Layout

- `AwakePolicy.swift`: the rules for when to stay awake
- `AppModel.swift`: settings, timer and state
- `SleepBlocker.swift`: the only code that changes how the Mac sleeps
- `PowerStatus.swift`: charger and battery
- `PanelView.swift`, `StatusIcon.swift`, `Rune.swift`: what you see
