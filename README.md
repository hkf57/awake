# Awake

A minimal macOS menu-bar keep-awake utility. It holds IOKit system- and display-sleep assertions during a manual or scheduled session. It has no Dock icon and does not use `sudo` or change `pmset` settings.

## Install / uninstall

```sh
./scripts/install.sh
./scripts/uninstall.sh
```

Install builds a release binary, creates and ad-hoc signs `~/Applications/Awake.app`, installs a LaunchAgent, starts Awake, and links `~/.local/bin/awake` when that directory exists or is on `PATH`. The LaunchAgent restarts crashes but not a clean Quit. Uninstall leaves config and state intact.

## CLI

```sh
awake start   # start an indefinite manual session; an active session is not replaced
awake stop    # end the session; a manually ended schedule waits for its next window
awake status  # read the persisted session state
```

`start` and `stop` require the menu-bar app to be running.

## Config

`~/Library/Application Support/Awake/config.json` is created on first launch and read again on each launch:

```json
{
  "allowDisplaySleep": false,
  "lowBatteryPercent": 10,
  "schedule": {
    "days": [2, 3, 4, 5, 6],
    "enabled": true,
    "start": "07:00",
    "stop": "17:00"
  }
}
```

- `schedule.days` uses `NSCalendar` weekdays: 1 is Sunday, so 2–6 is Monday–Friday.
- The window includes its start minute and excludes its stop minute. Windows may cross midnight; the weekday is the window's starting day.
- `allowDisplaySleep: false` adds a display-sleep assertion to the system-sleep assertion.
- A session ends when battery capacity is at or below `lowBatteryPercent`. This applies on AC power too and does not prompt.

Copied from Amphetamine: Monday–Friday 07:00–17:00 schedule (enabled), display sleep disallowed, and low-battery end at 10% on AC or battery without a prompt. Manual sessions are indefinite. Everything else, including closed-display mode, notifications, statistics, screen-saver controls, and the Amphetamine importer, is intentionally out of scope.
