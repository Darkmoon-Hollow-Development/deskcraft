# DeskCraft Changelog

## 1.3.0

### Summary

DeskCraft 1.3.0 adds announcements, a calendar, colour themes with login wallpapers and an on-screen keyboard, so a desk can now be run entirely from a touch monitor. Desks with auto update turned on will install it the next time they start.

View the change log here: [Release](https://relay.darkmoonhollow.xyz/releases?group=deskcraft)

### Added

- **Announcements**
  - Admins can send a notice that pops up on every desk on the network and chimes on an attached speaker. Each desk keeps the latest 30, shows the newest on the login screen, and puts a `[! notice]` badge in the header while you're inside an app.
- **Calendar**
  - Add shifts and appointments with who's involved, then view or print the upcoming schedule. It runs on real dates and times by default, or on Minecraft days with `calendar.clock = "game"`. The desktop shows how many entries are today and what's next.
- **Colour themes**
  - Six themes: Classic Blue, Darkmoon, Forest, Ember, Ocean and Paper (light). Admins choose one per desk under Settings → Look & feel.
- **Login wallpapers**
  - Five login backgrounds: Moon and stars, Dots, Grid, Stripes and Plain, with a preview in Settings.
- **On-screen keyboard**
  - A tap-to-type keyboard appears whenever a text box is waiting and a monitor is attached. It has Shift, Space, Del and Enter keys, and shrinks to fit small monitors.
- **Touch controls**
  - A `<` back button in the top-left corner of every screen, clickable Yes/No buttons, and tap-to-scroll in text viewers.
- **New config options**
  - `theme`, `wallpaper`, `display.keyboard` and `calendar.clock`. Desks that update keep their old `config.lua` and use the defaults for anything missing.

### Changed

- **Login screen**
  - Redesigned as a framed panel over the wallpaper, showing the desk name and the latest announcement. The panel moves up when the on-screen keyboard is showing.
- **Text input**
  - Every text box now uses DeskCraft's own input, which works with a real keyboard, paste and the on-screen keyboard. The calculator keeps its up/down history.
- **Desktop**
  - Adds Calendar and Announcements, remembers which item you were on after closing an app, and shows your next calendar entry under your name.
- **Settings**
  - Adds Look & feel for admins and keeps the same order for everyone else.
- **Speaker**
  - Also chimes when an announcement arrives, not just for new mail.

### Removed

- **None**
  - Nothing was removed in this release.
