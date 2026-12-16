# FnFollow

Makes a Logitech keyboard follow [Fluor](https://github.com/Pyroh/Fluor): media keys in some apps,
F1–F12 in others (RustRover, GoLand, …).

Fluor switches macOS's own fn mode per app, but a Logitech keyboard ignores that: it decides in its
firmware what the top row sends. FnFollow watches the mode Fluor sets (`HIDFKeyMode` in IOHIDSystem's
`HIDParameters`) and sets the keyboard's fn lock to match over HID++ 2.0 (feature `0x40A3`, the
same switch as fn+Esc). So every key, including ones only the keyboard handles (volume up on the MX
Keys Mini's Ins key, Easy-Switch, backlight), behaves as printed in media apps and as plain F-keys
in F-key apps. Fluor stays the UI; nothing is remapped.

## What it needs

- **macOS 15 or later**, and a Swift 6.2+ toolchain (Xcode or the Command Line Tools) to build it.
- **A Logitech keyboard connected directly over Bluetooth** that has HID++ feature `0x40A3`
  ("Fn inversion"). Tested only with an MX Keys Mini on macOS 27; other recent Logitech keyboards
  with an fn+Esc fn lock (MX Keys, MX Keys S, …) probably work. Keyboards without the feature are
  ignored and logged as "no fn lock feature". Keyboards on a Unifying or Bolt receiver are **not**
  supported yet: they need the receiver's device index instead of `0xFF`.
- **Fluor is optional.** FnFollow follows whatever sets macOS's fn mode. Without Fluor, the keyboard
  just follows the global "Use F1, F2, etc. keys as standard function keys" setting. Fluor is what
  makes it per app.
- **Karabiner-Elements is not needed.** If it is installed, it must not grab the keyboard (see
  below).
- **Logi Options+** can keep running.

## Install

```sh
./install.sh
```

Builds, installs `~/Applications/FnFollow.app`, and runs it as the login agent `local.fn-follow`.
Then allow **FnFollow** in System Settings › Privacy & Security › Input Monitoring. Until it is
allowed the agent exits and launchd retries every ~10 s, so it starts working on its own.

The app is signed ad hoc, so macOS sees each rebuild as a new app: after `./install.sh`, switch
FnFollow off and on again in Input Monitoring.

## Karabiner-Elements

Karabiner grabs keyboards exclusively, and then FnFollow cannot open it (`0xe00002c5`, exclusive
access, in the log). In Karabiner-Elements › Devices, turn off "Modify events" for the Logitech
keyboard (`"ignore": true` for its device in `karabiner.json`).

## Logs

```sh
/usr/bin/log stream --info --predicate 'subsystem == "local.fn-follow"'
```

(In zsh, plain `log` is a shell builtin; use `/usr/bin/log`.)

## Uninstall

```sh
launchctl bootout gui/$(id -u)/local.fn-follow
rm ~/Library/LaunchAgents/local.fn-follow.plist
rm -r ~/Applications/FnFollow.app
```
