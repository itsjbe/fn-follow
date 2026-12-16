# FnFollow

A small menu-bar app that decides, per app, whether the top row of your keyboards sends media keys
or F1–F12 (RustRover, GoLand, …), and switches **both the MacBook's keyboard and Logitech
keyboards** the moment the frontmost app changes. It replaces [Fluor](https://github.com/Pyroh/Fluor):
you can quit Fluor, and FnFollow imports its rules once on its first launch.

Fluor only flips macOS's fn mode, which a Logitech keyboard ignores: it decides in its firmware
what the top row sends. FnFollow sets macOS's fn mode (the same way Fluor does) and also sets the
Logitech keyboard's fn lock over HID++ 2.0 (feature `0x40A3`, the same switch as fn+Esc). So every
key, including ones only the keyboard handles (volume up on the MX Keys Mini's Ins key,
Easy-Switch, backlight), behaves as printed in media apps and as plain F-keys in F-key apps.
Nothing is remapped.

## Why not Fluor, or Fluor with Karabiner-Elements?

FnFollow came out of trying both, with an MX Keys Mini on macOS 27.

**Fluor alone does nothing for a Logitech keyboard.** Fluor flips macOS's "Use F1, F2, etc. keys as
standard function keys" setting per app. Apple keyboards follow that setting; a Logitech keyboard
does not, because its firmware decides what the top row sends (its fn lock, toggled with fn+Esc).
Fluor switches, and the keyboard carries on as before.

**Karabiner-Elements as a translator underneath Fluor did not work either.** The idea: put the
keyboard in F-key mode and let Karabiner turn F-keys into media keys in media apps. It failed for
three reasons:

1. **Some keys send nothing in F-key mode.** On the MX Keys Mini, the volume-up key (marked "Ins")
   sends no event at all unless fn is held, so Karabiner never sees it and cannot remap it.
   Logi Options+ cannot fix that either: its custom actions only apply in media mode.
2. **Karabiner and Fluor undo each other.** To pass a real F12 through, Karabiner sends fn+F12, and
   macOS then flips that back to a media key because Fluor has set F-key mode for that app. In an
   IDE, Option+F12 opened Sound settings instead of the terminal.
3. **Karabiner takes exclusive control of the keyboard.** Nothing else can talk to it then,
   including the one thing that does work: setting the keyboard's own fn lock.

**What works is switching the keyboard itself.** Its fn lock can be set from the Mac over
Logitech's HID++ protocol, the same switch as fn+Esc. Then the keyboard sends media keys or F-keys
natively and every key behaves as printed, with nothing to remap. A first version of FnFollow did
only that and followed Fluor's setting; folding Fluor's per-app menu into FnFollow then made it one
app that switches at once, with no waiting on Fluor, and switches the MacBook's keyboard too.

## The menu

The status-bar icon shows the mode in effect now: a sun for media keys, "fn" for F-keys.

- **Default mode**: the mode for apps without a rule (media keys at first).
- **The frontmost app**: its icon and name, with a control to use the default mode, media keys, or
  F-keys for it. A change applies at once; "use default" removes the app's rule.
- **Manage rules…**: a window with every rule, to change its mode or remove it.
- **Running applications…**: a window with the running apps, each with the same control, so a rule
  can be set without switching to the app first. Only running apps are listed.
- **Start FnFollow at login**: on by default after the first launch. It writes a launchd agent,
  `~/Library/LaunchAgents/local.fn-follow.plist`, that restarts the app if it crashes; Quit stays quit.
- **Disabled**: stops per-app switching and puts both keyboards on the default mode.
- **About FnFollow**, **Quit FnFollow**. Quitting puts the keyboards back on the default mode.
- **Allow Input Monitoring…** appears at the top while that permission is missing (see below).

An app's rule is stored under its bundle identifier, or its executable path if it has none (Wine's
`wine64-preloader`). Settings are kept in FnFollow's own preferences (`defaults read local.fn-follow`).
Only one copy runs at a time.

## What it needs

- **macOS 15 or later**, and a Swift 6.2+ toolchain (Xcode or the Command Line Tools) to build it.
- **A Logitech keyboard connected directly over Bluetooth** that has HID++ feature `0x40A3`
  ("Fn inversion"), for the Logitech part. Tested only with an MX Keys Mini on macOS 27; other
  recent Logitech keyboards with an fn+Esc fn lock (MX Keys, MX Keys S, …) probably work.
  Keyboards without the feature are ignored and logged as "no fn lock feature". Keyboards on a
  Unifying or Bolt receiver are **not** supported yet: they need the receiver's device index
  instead of `0xFF`. The MacBook's own keyboard needs nothing.
- **Input Monitoring** for FnFollow, to talk to the Logitech keyboard. Until it is granted the
  menu shows "Allow Input Monitoring…", the MacBook's keyboard already works, and FnFollow retries
  every 3 seconds, so the Logitech keyboard starts following as soon as you allow it.
- **Fluor is not needed.** Quit it (and remove it from its login items): two apps flipping the
  same setting would fight.
- **Karabiner-Elements is not needed.** If it is installed, it must not grab the keyboard (see
  below).
- **Logi Options+** can keep running.

## Install

### From a release

1. Download `FnFollow-<version>.dmg` from the
   [latest release](https://github.com/itsjbe/fn-follow/releases/latest), open it, and drag
   **FnFollow** onto **Applications**.
2. Open FnFollow. It is not notarized by Apple, so macOS blocks the first open: go to System
   Settings › Privacy & Security, scroll down, and click **Open Anyway** next to the FnFollow message.
3. Allow **FnFollow** in System Settings › Privacy & Security › Input Monitoring (it asks on first
   launch; the menu shows "Allow Input Monitoring…" until you do). It picks the permission up by itself.
4. If Fluor is installed, quit it and remove it from your login items.

The first launch imports Fluor's rules and turns on "Start FnFollow at login". The app is universal
(Apple silicon and Intel).

### From source

```sh
./install.sh
```

Builds the app (`build-app.sh`), installs it to `~/Applications/FnFollow.app`, and starts it,
replacing a running copy. Then allow it in Input Monitoring as above.

`./make-dmg.sh` builds `dist/FnFollow-<version>.dmg` (version from `Support/Info.plist`).

### Signing, and keeping the permission across rebuilds

macOS ties the Input Monitoring permission to the app's signature. Signed ad hoc (the fallback),
every rebuild counts as a new app, and you must switch FnFollow off and on again in Input
Monitoring after each `./install.sh`. With a fixed signing identity the permission stays.

`build-app.sh` (used by both scripts) signs with `FNFOLLOW_SIGN_IDENTITY` if set, else with a keychain identity named
"FnFollow Local Signing" if there is one, else ad hoc. To create that identity once (a self-signed
code-signing certificate in your login keychain, valid 10 years; it never leaves your Mac):

```sh
d=$(mktemp -d); cd "$d"
printf '[req]\ndistinguished_name=dn\nx509_extensions=ext\nprompt=no\n[dn]\nCN=FnFollow Local Signing\n[ext]\nbasicConstraints=critical,CA:false\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=critical,codeSigning\n' > cert.cnf
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 3650 -config cert.cnf
pass=$(/usr/bin/openssl rand -hex 16)
/usr/bin/openssl pkcs12 -export -inkey key.pem -in cert.pem -out id.p12 -name "FnFollow Local Signing" -passout "pass:$pass"
security import id.p12 -k ~/Library/Keychains/login.keychain-db -P "$pass" -T /usr/bin/codesign
cd /; rm -rf "$d"
```

`security find-identity` lists it as "not trusted"; that is expected and does not stop signing.
Remove it in Keychain Access (login › My Certificates) to undo.

## Karabiner-Elements

Karabiner grabs keyboards exclusively, and then FnFollow cannot open the Logitech keyboard
(`0xe00002c5`, exclusive access, in the log). In Karabiner-Elements › Devices, turn off "Modify
events" for the Logitech keyboard (`"ignore": true` for its device in `karabiner.json`).

## Logs

```sh
/usr/bin/log stream --info --predicate 'subsystem == "local.fn-follow"'
```

(In zsh, plain `log` is a shell builtin; use `/usr/bin/log`.)

## Uninstall

Quit FnFollow from its menu, then:

```sh
rm ~/Library/LaunchAgents/local.fn-follow.plist
rm -r /Applications/FnFollow.app     # from a release
rm -r ~/Applications/FnFollow.app    # from install.sh
defaults delete local.fn-follow
```

Then remove FnFollow from System Settings › Privacy & Security › Input Monitoring.

## License

Copyright (C) 2026 itsjbe

FnFollow is free software under the [GNU General Public License v3.0](LICENSE): you may use,
change and share it; versions you distribute, changed or not, must stay under the GPL with their
source available.
