# DeskCraft (OfficeOS) — an office PC for CC: Tweaked

Author: Darkmoon Hollow Development

A small desktop for in-game office computers: staff logins, desk-to-desk mail, announcements, a calendar, notes, printing, a file browser, a calculator and a clock, with themes and touch-screen monitor support. It runs on basic (greyscale) and advanced (colour) computers.

See [CHANGELOG.md](CHANGELOG.md) for what's new.

## Features

- **Logins**: staff accounts with salted SHA-256 password hashes, admin and staff roles, a lockout after too many wrong passwords, a lock screen, and an automatic lock when the desk sits idle.
- **Mail**: send messages to `user@desk` across a rednet network, with delivery confirmation, a directory of every desk that answers, replies, and a chime on new mail when a speaker is attached.
- **Announcements**: admins send a notice that pops up on every desk on the network (and chimes on a speaker). The latest one also shows on the login screen, and every desk keeps a history.
- **Calendar**: shifts and appointments for the desk, using real dates and times or Minecraft days. The desktop shows today's count and what's next. You can print the schedule.
- **Notes**: personal documents per user, edited with the built-in `edit` program. You can view, print, rename or delete them.
- **Files**: staff browse their own documents folder; admins can browse the whole drive.
- **Printing**: notes, mail and files print across as many pages as they need.
- **Calculator**: supports `math` functions (`sqrt`, `floor`, `pi`…) and keeps the last result in `ans`.
- **Clock**: shows the in-game day and time alongside real UTC time.
- **Themes**: six colour themes (Classic Blue, Darkmoon, Forest, Ember, Ocean, Paper) and five login wallpapers, chosen per desk.
- **Touch screens**: an on-screen keyboard, tappable Yes/No buttons and a `<` back button, so a desk can be used entirely from an advanced monitor.
- **Settings**: change your password, view desk info, and (for admins) change the look, rename the desk, manage staff accounts and install updates.

## Install

### From GitHub (recommended)

1. Push this repo to GitHub (it lives at `Darkmoon-Hollow-Development/deskcraft`).
2. On the in-game computer, run:

   ```
   wget run https://raw.githubusercontent.com/Darkmoon-Hollow-Development/deskcraft/main/install.lua
   ```

   The server needs HTTP enabled in the CC: Tweaked config. Running the installer again reinstalls the latest version and keeps your `office/config.lua`.

### By hand (singleplayer / server files)

Copy `startup.lua` and the `office/` folder into the computer's folder:
`saves/<world>/computercraft/computer/<id>/` (or `world/computercraft/computer/<id>/` on a server).

## First boot

The computer asks for a **desk name** (e.g. `Reception`, `LSPD-Front`) and creates the first **admin** account. Log in and use **Settings → Staff accounts** to add everyone else.

## Hardware

| Peripheral | What it does |
|---|---|
| Wired or wireless modem | Turns on mail between desks. Any side works. |
| Printer | Turns on printing. It needs paper and black dye. |
| Speaker | Chimes for new mail and announcements. |
| Monitor | Shows the desktop on a big screen. Advanced monitors are touch screens: tap to pick. |

### Monitors

Put a monitor (one block or a multi-block wall) next to the computer, or connect it with a wired modem. DeskCraft finds it on boot, and also when it's plugged in later.

Each monitor shows the **full PC screen**: the whole desktop, scaled as big as the monitor allows and centred with a grey frame around it, so it looks like a big computer screen. Attach several monitors and they all show it. Tap an advanced monitor to pick things.

- **Mirror** (default): the computer's own screen shows the desktop too. Good for a front desk where staff use the computer and visitors watch the wall.
- **Monitor only**: the desktop is shown only on the monitor(s).

While a monitor is attached, an **on-screen keyboard** appears along the bottom whenever a text box is waiting, so logins, mail, announcements and calendar entries can all be typed by tapping. Notes open in CraftOS's own editor, which still needs a real keyboard.

For the full view the monitor needs to fit 51×19 characters; a wall of 2×2 blocks or bigger does. Smaller monitors use their whole area at the smallest text size. Change the mode, which monitors are used, or the text size in `office/config.lua` under `display`.

## Look & feel

Admins can pick a colour theme and login wallpaper for each desk under **Settings → Look & feel**, with a preview of the login screen. That choice wins over `theme` and `wallpaper` in `config.lua`. Basic computers show every theme in greyscale.

## Configuration

Edit `office/config.lua` and restart the computer. Desks that update keep their old `config.lua`; any setting missing from it uses the default below.

| Setting | Default | Meaning |
|---|---|---|
| `company` | `"Darkmoon Office"` | The name on the login screen and desktop. |
| `theme` | `"classic"` | Starting colour theme: `classic`, `darkmoon`, `forest`, `ember`, `ocean`, `paper`. |
| `wallpaper` | `"moon"` | Starting login wallpaper: `moon`, `dots`, `grid`, `stripes`, `plain`. |
| `blockTerminate` | `true` | Blocks Ctrl+T so people can't escape the login. |
| `maxAttempts` / `lockoutSeconds` | `3` / `15` | Wrong-password lockout. |
| `idleLock` | `300` | Locks the screen after this many idle seconds (`0` turns it off). |
| `mailProtocol` | `"officeos_mail"` | The rednet protocol. Desks only talk to desks that use the same value. |
| `display.monitor` | `"auto"` | Which monitors to use: `"auto"` (all), a name like `"top"`, a list of names, or `false`. |
| `display.mode` | `"mirror"` | `"mirror"` (computer + monitors) or `"monitor"` (monitors only). |
| `display.textScale` | `"auto"` | Text size on the monitor, `0.5` to `5`. |
| `display.keyboard` | `"auto"` | On-screen keyboard: `"auto"` (while a monitor is attached), `true` or `false`. |
| `calendar.clock` | `"real"` | `"real"` (server date and time) or `"game"` (Minecraft days). |
| `update.auto` | `true` | Check for and install updates when the desk starts. |
| `update.url` | this repo | Where updates download from. |

## Controls

- Arrow keys, Page Up/Down, or the mouse wheel to move; **Enter**, a click or a tap to open; **Q**, **Backspace** or the **`<`** in the top-left corner to go back.
- When writing mail or an announcement, type it line by line and finish with a line containing only `.`.
- Calendar days: `today` (or blank), `tomorrow`, `+3`, `12/20` or `2026-12-20` (game clock: a day number). Times: `14:30`, `9am`, `2:30pm`, `noon`.
- At the lock screen, leave the password blank to switch user.

## Layout

```
startup.lua            boots DeskCraft
CHANGELOG.md           release notes
install.lua            first-time install from GitHub
office/
  manifest.lua         version number and file list (bump to release)
  os.lua               login, desktop, sessions, background services
  config.lua           your settings
  lib/                 ui, keyboard, auth, sha256, mail, announce, calendar,
                       printer, display, settings, updater, storage
  apps/                mail, notes, calendar, announcements, files, calc,
                       clock, settings
  data/                created at runtime: users, mail, notes, docs,
                       calendar, announcements, desk settings
```

## Updates

Every desk checks GitHub when it starts. If there's a newer version it downloads every file first, swaps them in, and restarts. If any download fails, nothing changes. Users, mail, notes and `office/config.lua` are never touched. Admins can also update from **Settings → Updates**.

**Releasing an update:** push your changes, then raise `version` in `office/manifest.lua` (e.g. `1.1.0` → `1.2.0`). Desks only update when that number goes up. New files must be added to the `files` list there too. GitHub can take a few minutes to serve the new version.

Turn auto update off, or point it at a fork, under `update` in `office/config.lua`.

## Recovery

If you forget every admin password, or a broken edit stops the computer from booting, put a disk drive next to it with a floppy holding a `startup.lua` (disk startup runs first). From there you can edit or delete `/office/data/users.db`. Deleting that file runs first-boot setup again; notes and mail are kept.

## Notes on security

This is in-game security, so it's fine for roleplay but not for anything real. Anyone with server file access, or a disk drive and the knowledge above, can get in.

## License

MIT
