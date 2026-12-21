# App Store listing

**Name** (30 max): Vaka: Sleep control

**Subtitle** (30 max): Sleep control for Mac

**Category:** Utilities

**Keywords** (100 max): keep awake,prevent,clamshell,laptop,menu bar,battery,display,insomnia,no sleep,timer

**Promotional text:** Keep your Mac awake from the menu bar, even with the lid closed.

## Description

Vaka keeps your Mac awake when you need it to be, and lets it sleep when you don't.

Keep your AI agents running. Vaka stops your Mac from falling asleep partway through a long task, even with the lid closed, so agents, builds and downloads on your Mac can keep going.

Click the rune in the menu bar and choose what to prevent:

- System sleep
- Display sleep
- Sleep when the lid is closed

Stay awake until you turn it off, or for 30 minutes to 8 hours.

Easy on your battery:

- Stay awake only while plugged in
- Pause automatically when the battery is low, at a level you choose

Vaka collects no data and never connects to the internet.

"Vaka" is Icelandic for being awake. The icon joins the Viking Age runes for the word into one mark.

With the lid closed, a Mac that stays awake can get warm. Don't leave it running in a bag.

## Notes for App Review

Vaka is a menu bar app with no Dock icon or main window. After launch, click the rune in the menu bar to open the panel. No account is needed.

To test: turn on the switch at the top right, check "Sleep when the lid is closed", and close the lid of a MacBook for 30 seconds. The Mac stays awake. The lid option is hidden on Macs without a battery.

System and display sleep use IOPMAssertionCreateWithName. The lid option uses IOPMFindPowerManagement and IOConnectCallScalarMethod with kPMSetClamshellSleepState, all declared in the macOS SDK's public IOKit headers. It needs no admin rights and works inside the App Sandbox. Vaka turns the setting off when it pauses, when its timer ends and when it quits.

"Open at login" is off until the user turns it on.
