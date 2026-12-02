# Awake

A minimal macOS menu-bar keep-awake utility. It holds IOKit system- and display-sleep assertions during a manual or scheduled session and can optionally keep a MacBook awake with its lid closed. It has no Dock icon.

## Install / uninstall

```sh
./scripts/install.sh
./scripts/uninstall.sh
```

Install builds a release binary, creates and ad-hoc signs `~/Applications/Awake.app`, installs a LaunchAgent, starts Awake, and links `~/.local/bin/awake` when that directory exists or is on `PATH`. The LaunchAgent restarts crashes but not a clean Quit. Uninstall leaves config and state intact.

Lid-closed mode requires a one-time privileged setup:

```sh
sudo ~/src/awake/scripts/install-privileged.sh
```

This installs `/etc/sudoers.d/awake-pmset`, allowing the invoking user to run only `pmset -a disablesleep 0` and `pmset -a disablesleep 1` without a password. Without this setup, sessions still run normally but lid-closed mode reports `needs setup`. Remove the rule with `sudo ~/src/awake/scripts/install-privileged.sh --uninstall`.

## CLI

```sh
awake start   # start an indefinite manual session; an active session is not replaced
awake stop    # end the session; a manually ended schedule waits for its next window
awake status  # read the persisted session state and lid-closed mode
```

`start` and `stop` require the menu-bar app to be running.

## Config

`~/Library/Application Support/Awake/config.json` is created on first launch and read again on each launch:

```json
{
  "allowDisplaySleep": false,
  "keepAwakeWithLidClosed": false,
  "lowBatteryPercent": 10,
  "schedule": {
    "days": [2, 3, 4, 5, 6],
    "enabled": true,
    "keepAwakeWithLidClosed": true,
    "start": "07:00",
    "stop": "17:00"
  }
}
```

- `schedule.days` uses `NSCalendar` weekdays: 1 is Sunday, so 2–6 is Monday–Friday.
- The window includes its start minute and excludes its stop minute. Windows may cross midnight; the weekday is the window's starting day.
- `allowDisplaySleep: false` adds a display-sleep assertion to the system-sleep assertion.
- Top-level `keepAwakeWithLidClosed` controls manual sessions; `schedule.keepAwakeWithLidClosed` controls scheduled sessions. Missing keys default to `false` and `true` respectively and are written on the next config save.
- A session ends when battery capacity is at or below `lowBatteryPercent`. This applies on AC power too and does not prompt.

## Lid-closed mode

macOS idle-sleep assertions do not prevent lid-close sleep. When a session needs closed-display mode, Awake writes `~/Library/Application Support/Awake/lid-closed.marker` before running `sudo -n /usr/bin/pmset -a disablesleep 1`. It removes the marker if that command fails. At session end, reconciliation, Quit, or SIGTERM/SIGINT, Awake runs `disablesleep 0` and then removes the marker.

The marker is the ownership safety rule: Awake disables sleep only when its marker exists. If `SleepDisabled` is already `1` without the marker, another app owns that setting and Awake leaves it alone. A stale marker after a crash is cleaned up on the next launch when no session needs lid-closed mode.

**Risks:** while active, the Mac stays fully awake with the lid closed, including on battery; in a bag this can cause heat and battery drain. The 10% battery rule still ends the session and restores sleep. Apple-menu Sleep is also blocked while `disablesleep` is active.

Copied from Amphetamine: Monday–Friday 07:00–17:00 schedule (enabled), display sleep disallowed, scheduled closed-display mode enabled, manual closed-display mode disabled, and low-battery end at 10% on AC or battery without a prompt. Manual sessions are indefinite. Notifications, statistics, screen-saver controls, and the Amphetamine importer are intentionally out of scope.
