-- OfficeOS settings. Edit these, then reboot the computer.
-- Author: Darkmoon Hollow Development
return {
  -- Company / office name shown on the login screen.
  company = "Darkmoon Office",

  -- Block Ctrl+T so people can't break out of the login screen.
  -- Admins can still choose "Exit to shell" from the desktop.
  blockTerminate = true,

  -- Wrong passwords allowed before a short lockout, and its length in seconds.
  maxAttempts = 3,
  lockoutSeconds = 15,

  -- Lock the screen after this many seconds without input (0 = never).
  -- Anything unsaved in an open editor is lost when it locks.
  idleLock = 300,

  -- rednet protocol used for desk-to-desk mail. Every office PC that should
  -- talk to each other must use the same value.
  mailProtocol = "officeos_mail",

  -- Monitor support.
  display = {
    -- "auto" uses the first monitor it finds, or name one, e.g. "top" or
    -- "monitor_0". Set to false to never use a monitor.
    monitor = "auto",

    -- "mirror":  the same desktop on the computer and the monitor.
    -- "monitor": the desktop on the monitor only (type on the computer,
    --            tap or click on the monitor).
    mode = "mirror",

    -- "auto" picks the biggest text that fits, or set a number 0.5 - 5.
    textScale = "auto",
  },

  -- Updates from GitHub.
  update = {
    -- Check for a new version every time the desk starts, and install it.
    -- Admins can also update from Settings -> Updates.
    auto = true,

    -- Where to download from. Point this at a fork to use your own version.
    url = "https://raw.githubusercontent.com/Darkmoon-Hollow-Development/deskcraft/main/",
  },
}
