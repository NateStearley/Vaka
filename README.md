# Vaka

A macOS menu bar app that controls when your Mac falls asleep, including with the lid closed.
*Vaka* is Icelandic for being awake, or keeping watch.

The icon is a bindrune: ᚢᛅᚴᛅ, "vaka" in the Viking Age runes, joined into one mark.

## Build

Open `Vaka.xcodeproj` in Xcode and press Run. To publish, choose Product > Archive.

    swift test                          # runs the tests

After changing `Rune.swift`, redraw the icon:

    swiftc Sources/Vaka/Rune.swift Scripts/make-icon/main.swift -o build/make-icon
    build/make-icon build/AppIcon.iconset
    iconutil -c icns build/AppIcon.iconset -o Resources/AppIcon.icns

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
