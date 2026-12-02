"""Facts shared by the notification panel and its hover helper.

Waybar has no API that reports where one of its modules ended up on screen, so
the hover helper and the panel's pointer check both rely on the same measured
layout instead. The right end of the bar looks like this:

    ... battery | bell (28px) | power menu (45px) | screen edge

The values below were measured on a 1920x1080 display with the bar's natural
29px height. If you add, remove, or resize a module after the bell, or change
the bar height, re-measure and update these values. The matching
`min-width`/`padding` rules for the bell and the power button live in
styles/extras.css; keeping both sides in sync is what makes the hover target
land exactly on the bell.

This module also owns the two tiny runtime files that let the processes
coordinate without a daemon:

* `panel.pid` exists while the panel is open. The hover helper checks it so it
  never launches a second panel that would toggle the first one closed.
* `closed-at` is touched whenever the panel closes. The hover helper checks
  its mtime so a panel dismissed while the pointer sits on the bell does not
  immediately pop back open.

Both live under $XDG_RUNTIME_DIR (falling back to the temp directory), which
is a private per-user location and gets cleaned up on logout.
"""

from __future__ import annotations

import os
import tempfile
import time
from pathlib import Path

# Measured from the live bar. Keep in sync with styles/extras.css.
BELL_WIDTH = 28
BAR_HEIGHT = 29
POWER_MENU_WIDTH = 45

# How long the hover helper stays quiet after the panel closes. This is long
# enough to swallow the enter event the helper receives when the panel surface
# disappears from under the pointer, and short enough that a deliberate second
# hover still works.
CLOSE_COOLDOWN_SECONDS = 0.7

_DIRECTORY_NAME = "waybar-notification"


def _runtime_dir() -> Path:
    """Return the private directory used for the coordination files."""
    base = os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()
    directory = Path(base) / _DIRECTORY_NAME
    try:
        directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    except OSError:
        # If we cannot create it, the callers treat the files as missing.
        # That only costs us the duplicate-launch and cooldown guards.
        pass
    return directory


def panel_lock_path() -> Path:
    """Path of the file that records the open panel's process ID."""
    return _runtime_dir() / "panel.pid"


def cooldown_path() -> Path:
    """Path of the file whose mtime is the last time the panel closed."""
    return _runtime_dir() / "closed-at"


def panel_running() -> bool:
    """True when the PID in the lock file still belongs to a live process."""
    try:
        pid = int(panel_lock_path().read_text(encoding="utf-8").strip())
    except (OSError, ValueError):
        return False
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        # The process exists but belongs to another user. Treat it as alive
        # so we do not stack a second panel on top of it.
        return True
    return True


def recently_closed() -> bool:
    """True while a just-dismissed panel should stay dismissed."""
    try:
        closed_at = cooldown_path().stat().st_mtime
    except OSError:
        return False
    return (time.time() - closed_at) < CLOSE_COOLDOWN_SECONDS
