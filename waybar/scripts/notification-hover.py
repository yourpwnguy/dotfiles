#!/usr/bin/env python3
"""Transparent hover target that opens the notification panel.

The notification bell is a Waybar module, and Waybar does not tell other
processes where its modules sit on screen. The simplest reliable way to
notice that the pointer is over the bell is to put a small surface on top of
it and listen for GTK's enter event. That is what this process is: a 28x29
transparent layer surface anchored to the top-right corner, one fixed-width
power button in from the edge, so it covers the bell and nothing else.
Geometry lives in notification_shared.py so the panel's own "is the pointer
still on the bell?" check uses exactly the same numbers.

Why not poll `hyprctl cursorpos` here? A polling loop would spawn a process
several times a second forever, even when nobody is near the bell. An enter
event costs nothing until the pointer actually arrives.

The surface paints nothing, but it still takes pointer input, so clicks are
handled here too: a left click behaves like a click on the bell and opens the
panel. Once the panel is open it covers the whole screen, which means this
surface receives no more enter events until the panel closes.

A short cooldown after the panel closes (see notification_shared.py) prevents
this helper from immediately reopening a panel the user just dismissed.

Autostart: `exec-once = ~/.config/waybar/scripts/notification-hover.py` in
~/.config/hypr/hyprland.conf.
"""

from __future__ import annotations

import subprocess
import sys
import time
from pathlib import Path

import cairo
import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GLib, Gtk, GtkLayerShell
from notification_shared import (
    BAR_HEIGHT,
    BELL_WIDTH,
    POWER_MENU_WIDTH,
    panel_running,
    recently_closed,
)

NAMESPACE = "waybar-notification-hover"
HOVER_DELAY_MS = 160
LAUNCH_THROTTLE_SECONDS = 1.0
PANEL_SCRIPT = Path(__file__).resolve().parent / "notification-panel.py"


class HoverTarget(Gtk.Window):
    """An invisible window that exists only to report pointer crossing."""

    def __init__(self) -> None:
        super().__init__(type=Gtk.WindowType.TOPLEVEL)
        self._hover_id: int | None = None
        self._last_launch = 0.0

        self.set_decorated(False)
        self.set_resizable(False)
        self.set_skip_taskbar_hint(True)
        self.set_skip_pager_hint(True)
        self.set_accept_focus(False)
        self.set_can_focus(False)
        self.set_app_paintable(True)

        screen = self.get_screen()
        visual = screen.get_rgba_visual() if screen is not None else None
        if visual is not None:
            self.set_visual(visual)

        self.add_events(
            Gdk.EventMask.ENTER_NOTIFY_MASK
            | Gdk.EventMask.LEAVE_NOTIFY_MASK
            | Gdk.EventMask.BUTTON_PRESS_MASK
        )

        GtkLayerShell.init_for_window(self)
        GtkLayerShell.set_namespace(self, NAMESPACE)
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.OVERLAY)
        # No keyboard grab. The helper is only interested in the pointer and
        # must never steal focus from the focused application.
        GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.NONE)
        GtkLayerShell.set_exclusive_zone(self, -1)
        GtkLayerShell.set_anchor(self, GtkLayerShell.Edge.TOP, True)
        GtkLayerShell.set_anchor(self, GtkLayerShell.Edge.RIGHT, True)
        GtkLayerShell.set_margin(self, GtkLayerShell.Edge.TOP, 0)
        GtkLayerShell.set_margin(self, GtkLayerShell.Edge.RIGHT, POWER_MENU_WIDTH)
        self.set_size_request(BELL_WIDTH, BAR_HEIGHT)

        self.connect("draw", self._draw)
        self.connect("enter-notify-event", self._on_enter)
        self.connect("leave-notify-event", self._on_leave)
        self.connect("button-press-event", self._on_click)

    def _draw(self, _widget: Gtk.Widget, cr: cairo.Context) -> bool:
        """Paint nothing; the surface exists only for its input area."""
        cr.set_operator(cairo.OPERATOR_SOURCE)
        cr.set_source_rgba(0, 0, 0, 0)
        cr.paint()
        return False

    def _on_enter(self, _widget: Gtk.Widget, event: Gdk.EventCrossing) -> bool:
        # INFERIOR crossings are synthesised when the window hierarchy
        # changes, not when the pointer really moved. Ignoring them avoids
        # launching the panel while the user is doing something else nearby.
        if event.detail == Gdk.NotifyType.INFERIOR:
            return False
        self._cancel_hover()
        self._hover_id = GLib.timeout_add(HOVER_DELAY_MS, self._open_panel)
        return False

    def _on_leave(self, _widget: Gtk.Widget, event: Gdk.EventCrossing) -> bool:
        if event.detail == Gdk.NotifyType.INFERIOR:
            return False
        # The pointer left before the delay elapsed, so this was a pass-over
        # rather than a deliberate hover.
        self._cancel_hover()
        return False

    def _on_click(self, _widget: Gtk.Widget, event: Gdk.EventButton) -> bool:
        if event.button != 1:
            return False
        # The click was meant for the bell, but this surface is above it, so
        # open the panel directly. An explicit click ignores the close
        # cooldown: the user clearly wants the panel back.
        self._cancel_hover()
        self._launch(respect_cooldown=False)
        return True

    def _cancel_hover(self) -> None:
        if self._hover_id is not None:
            GLib.source_remove(self._hover_id)
            self._hover_id = None

    def _open_panel(self) -> bool:
        self._hover_id = None
        self._launch(respect_cooldown=True)
        return GLib.SOURCE_REMOVE

    def _launch(self, *, respect_cooldown: bool) -> None:
        """Start the panel unless one is already open or just closed."""
        now = time.monotonic()
        if now - self._last_launch < LAUNCH_THROTTLE_SECONDS:
            return
        if panel_running():
            return
        if respect_cooldown and recently_closed():
            return

        self._last_launch = now
        try:
            subprocess.Popen(
                [sys.executable, str(PANEL_SCRIPT)],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                start_new_session=True,
            )
        except OSError:
            # If the panel cannot be started there is nothing useful to show
            # here; the bar and the daemon keep working.
            pass


def main() -> int:
    window = HoverTarget()
    window.connect("destroy", Gtk.main_quit)
    window.show_all()
    Gtk.main()
    return 0


if __name__ == "__main__":
    sys.exit(main())
