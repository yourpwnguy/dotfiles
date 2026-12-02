#!/usr/bin/env python3
"""Read-only Dunst history panel for the Waybar notification bell.

Dunst stays the notification daemon. This script never talks to the
notification protocol itself: it asks `dunstctl history` for the list Dunst
already keeps and renders it in a small GTK3 layer-shell window. That keeps
the daemon and the viewer independent, so a bug here cannot stop popups from
working.

Why a full-screen layer surface instead of a small floating window? A
layer-shell client cannot place a normal window under the bar, and a small
surface would have no way to notice a click outside itself. The layer surface
covers the screen but only paints the panel in the top-right corner, so a
click anywhere else can close it, and the bar and windows stay untouched.

Why a Gtk.Application? It gives us single-instance behaviour for free. While
the panel is open, another launch is forwarded to the running process as an
`activate` signal, so the panel can toggle instead of stacking two copies.
When the panel closes it destroys its only window, and the process exits. No
idle daemon is left behind.

The panel shows Dunst's saved history, newest first. It has exactly one
action: the small x on a card removes that entry from the history. There are
no clear-all, DND or settings controls, so the panel cannot change how
notifications are delivered while it is closed.

Notification bodies are rendered as plain text, never as Pango markup,
because the text comes from arbitrary applications.

While the panel is open it polls Hyprland for the pointer position and closes
itself after three seconds with the pointer over neither the panel nor the
bell. The bell counts as focus because that is where hover-open leaves the
pointer; without that exception the panel would vanish while the user is
still on the widget that opened it. scripts/notification-hover.py is the
tiny overlay that turns hovering the bell into a launch of this script.

One limitation worth knowing: Dunst reports a monotonic timestamp, not a wall
clock time, so the panel cannot show "2 minutes ago" reliably. Cards are
ordered newest first instead.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import time
from pathlib import Path

import cairo
import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GLib, Gtk, GtkLayerShell, Pango
from notification_shared import (
    BAR_HEIGHT,
    BELL_WIDTH,
    POWER_MENU_WIDTH,
    cooldown_path,
    panel_lock_path,
)

APP_ID = "io.github.mechabar.NotificationPanel"
NAMESPACE = "waybar-notification-panel"

# The surface is full-screen, but the visible panel is this wide and sits
# below the 29px bar with a small gap. These values line up with the bar's
# own margins; change them together with styles/notification-panel.css if you
# decide to move the panel.
PANEL_WIDTH = 400
PANEL_TOP = 37
PANEL_RIGHT = 10
MAX_PANEL_HEIGHT = 560
REFRESH_MS = 1000
BODY_LINES = 4

# Auto-hide. The interval is deliberately coarser than the threshold so the
# panel closes between three and 3.3 seconds after the pointer leaves. Making
# it much finer would mean spawning hyprctl far more often for no visible
# benefit.
CURSOR_POLL_MS = 300
AUTO_HIDE_SECONDS = 3.0

WAYBAR_DIR = Path(__file__).resolve().parent.parent
PANEL_CSS = WAYBAR_DIR / "styles" / "notification-panel.css"

_css_loaded = False


def _field(entry: dict, name: str) -> object:
    """Pull one field out of dunstctl's D-Bus variant JSON."""
    value = entry.get(name)
    if isinstance(value, dict):
        return value.get("data")
    return value


def _walk_entries(node: object):
    """Yield every notification dict, whatever the variant nesting is.

    dunstctl currently returns `data: [[{...}, {...}]]` even though the D-Bus
    signature says `aa{sv}`. Walking instead of indexing means a dunstctl
    version that nests one level differently still works.
    """
    if isinstance(node, dict):
        yield node
    elif isinstance(node, list):
        for child in node:
            yield from _walk_entries(child)


def dunst_history() -> list[dict[str, object]]:
    """Return Dunst's history, newest first, with unusable entries dropped.

    `dunstctl history` returns the D-Bus `aa{sv}` shape where every field is
    wrapped in {"type": ..., "data": ...}. We flatten it here so the rest of
    the file only deals with plain values. Any failure (Dunst stopped, a
    timeout, a protocol change) becomes an empty list, which the UI shows as
    the empty state instead of crashing the panel.
    """
    try:
        output = subprocess.check_output(["dunstctl", "history"], text=True, timeout=2)
        payload = json.loads(output)
    except (OSError, subprocess.SubprocessError, json.JSONDecodeError):
        return []

    entries: list[dict[str, object]] = []
    for item in _walk_entries(payload.get("data")):
        record = {
            name: _field(item, name)
            for name in ("appname", "summary", "body", "urgency", "id")
        }
        if record["summary"] or record["body"]:
            entries.append(record)
    return entries


def cursor_position() -> tuple[int, int] | None:
    """Ask Hyprland for the pointer position in screen coordinates.

    The panel is a layer-shell client, and Wayland deliberately gives clients
    no global pointer position. Running under Hyprland, `hyprctl cursorpos`
    is the supported way to get it. A failure returns None; the caller then
    skips that tick instead of treating "I could not ask" as "the pointer
    left", which would close a panel the user may still be reading.
    """
    try:
        output = subprocess.check_output(
            ["hyprctl", "cursorpos", "-j"],
            text=True,
            timeout=1,
        )
        payload = json.loads(output)
    except (OSError, subprocess.SubprocessError, json.JSONDecodeError):
        return None

    x = payload.get("x")
    y = payload.get("y")
    if isinstance(x, int) and isinstance(y, int):
        return x, y
    return None


def load_css() -> None:
    """Load the panel's Tokyo Night stylesheet into GTK.

    This file is deliberately self-contained instead of importing the Waybar
    theme: the notification UI uses the Tokyo Night Dark palette even when the
    bar itself is running a different theme. A missing file is non-fatal, the
    panel still opens with the desktop's default GTK look.
    """
    global _css_loaded
    if _css_loaded:
        return
    try:
        panel = PANEL_CSS.read_text(encoding="utf-8")
    except OSError:
        return

    provider = Gtk.CssProvider()
    try:
        provider.load_from_data(panel.encode("utf-8"))
    except GLib.Error:
        return

    screen = Gdk.Screen.get_default()
    if screen is None:
        return
    Gtk.StyleContext.add_provider_for_screen(
        screen, provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
    )
    _css_loaded = True


class NotificationPanel(Gtk.Window):
    """One full-screen layer surface with the panel box in the top right."""

    def __init__(self) -> None:
        super().__init__(type=Gtk.WindowType.TOPLEVEL)
        self._signature: tuple[tuple[object, ...], ...] | None = None

        self.set_decorated(False)
        self.set_resizable(False)
        self.set_skip_taskbar_hint(True)
        self.set_skip_pager_hint(True)
        self.set_accept_focus(True)
        self.set_can_focus(True)
        self.set_app_paintable(True)

        screen = self.get_screen()
        visual = screen.get_rgba_visual() if screen is not None else None
        if visual is not None:
            self.set_visual(visual)

        GtkLayerShell.init_for_window(self)
        GtkLayerShell.set_namespace(self, NAMESPACE)
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.OVERLAY)
        # Exclusive keyboard lets Escape work as soon as the panel opens. The
        # full-screen input region already makes the panel modal for pointer
        # clicks, so grabbing the keyboard is consistent with that.
        GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.EXCLUSIVE)
        GtkLayerShell.set_exclusive_zone(self, -1)
        for edge in (
            GtkLayerShell.Edge.TOP,
            GtkLayerShell.Edge.BOTTOM,
            GtkLayerShell.Edge.LEFT,
            GtkLayerShell.Edge.RIGHT,
        ):
            GtkLayerShell.set_anchor(self, edge, True)

        self.list = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        self.list.get_style_context().add_class("notification-list")

        scroller = Gtk.ScrolledWindow()
        scroller.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        # GTK's kinetic scrolling adds the rubber-band overshoot at the top
        # and bottom. It looks sticky and briefly hides the last card, so the
        # panel scrolls directly instead.
        scroller.set_kinetic_scrolling(False)
        # We size the viewport ourselves in _fit_height(). GTK's natural
        # height propagation asks the list for an unconstrained height, which
        # under-counts wrapped labels and clips the last line of the last
        # card. Measuring for the real width fixes that.
        scroller.set_overlay_scrolling(False)
        scroller.get_style_context().add_class("notification-scroll")
        scroller.connect("scroll-event", self._on_scroll)
        scroller.add(self.list)
        self.scroller = scroller

        self.panel = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        self.panel.set_size_request(PANEL_WIDTH, -1)
        self.panel.get_style_context().add_class("notification-panel")
        self.panel.pack_start(scroller, True, True, 0)

        root = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        root.set_halign(Gtk.Align.END)
        root.set_valign(Gtk.Align.START)
        root.set_margin_top(PANEL_TOP)
        root.set_margin_end(PANEL_RIGHT)
        root.add(self.panel)
        self.add(root)

        self.connect("draw", self._draw)
        self.connect("button-press-event", self._on_button)
        self.connect("key-press-event", self._on_key)

    def _draw(self, _widget: Gtk.Widget, cr: cairo.Context) -> bool:
        """Clear the full-screen surface so only the panel box is visible."""
        cr.set_operator(cairo.OPERATOR_SOURCE)
        cr.set_source_rgba(0, 0, 0, 0)
        cr.paint()
        return False

    def _on_scroll(self, _widget: Gtk.Widget, event: Gdk.Event) -> bool:
        """Scroll smooth touchpad events ourselves to keep the pointer normal.

        GtkScrolledWindow's own scroll handler is the thing that switches the
        pointer to the four-way "all-scroll" cursor for touchpad and
        trackpoint devices. Resetting the cursor afterwards still lets it show
        for a frame, so instead we consume smooth-delta events before the
        class handler runs and move the adjustment ourselves. Discrete mouse
        wheel events are left alone: they never change the cursor, and GTK's
        handling of them is better than a reimplementation.

        Returning True stops the signal before the class handler, which means
        GtkScrolledWindow never sees this event at all.
        """
        has_deltas, _delta_x, delta_y = event.get_scroll_deltas()
        if not has_deltas:
            return False

        adjustment = self.scroller.get_vadjustment()
        if adjustment is None:
            return False

        # This is the same scroll unit GTK uses for smooth events: a fraction
        # of the visible height, capped at half a page. A different unit
        # would make the panel scroll faster or slower than GTK widgets.
        page = adjustment.get_page_size()
        unit = min(page ** (2.0 / 3.0), page / 2.0)
        if unit <= 0:
            return False

        lower = adjustment.get_lower()
        upper = max(lower, adjustment.get_upper() - page)
        value = adjustment.get_value() + delta_y * unit
        adjustment.set_value(max(lower, min(value, upper)))
        return True

    def _monitor_geometry(self) -> Gdk.Rectangle | None:
        """Return the monitor this full-screen surface is covering.

        `Gtk.Application` may not have mapped the window yet on the very first
        poll, in which case there is no monitor to ask about. Callers treat
        that as "unknown", never as "the pointer is outside".
        """
        window = self.get_window()
        display = self.get_display()
        if window is None or display is None:
            return None
        monitor = display.get_monitor_at_window(window)
        if monitor is None:
            return None
        return monitor.get_geometry()

    def panel_rect(self) -> tuple[int, int, int, int] | None:
        """The visible panel box in compositor screen coordinates.

        The layer surface is full-screen, so widget coordinates are relative
        to the monitor's origin. Adding that origin converts them to the same
        space `hyprctl cursorpos` reports.
        """
        geometry = self._monitor_geometry()
        if geometry is None:
            return None
        left, top = self.panel.translate_coordinates(self, 0, 0)
        return (
            geometry.x + left,
            geometry.y + top,
            self.panel.get_allocated_width(),
            self.panel.get_allocated_height(),
        )

    def bell_rect(self) -> tuple[int, int, int, int] | None:
        """The bell's rectangle in compositor screen coordinates.

        The bell sits directly left of the fixed-width power button at the
        right edge of the bar. The sizes come from notification_shared.py, so
        the hover helper and this check agree on where the bell is.
        """
        geometry = self._monitor_geometry()
        if geometry is None:
            return None
        return (
            geometry.x + geometry.width - POWER_MENU_WIDTH - BELL_WIDTH,
            geometry.y,
            BELL_WIDTH,
            BAR_HEIGHT,
        )

    def pointer_is_focused(self, x: int, y: int) -> bool:
        """True while (x, y) is over the panel or the bell that opened it."""
        rects = [
            rect for rect in (self.panel_rect(), self.bell_rect()) if rect is not None
        ]
        if not rects:
            # No geometry yet (window not mapped). Do not start the countdown
            # on missing information.
            return True
        for left, top, width, height in rects:
            if left <= x < left + width and top <= y < top + height:
                return True
        return False

    def _on_button(self, _widget: Gtk.Widget, event: Gdk.EventButton) -> bool:
        """Close on a click outside the visible panel."""
        panel_x, panel_y = self.panel.translate_coordinates(self, 0, 0)
        width = self.panel.get_allocated_width()
        height = self.panel.get_allocated_height()
        if (
            panel_x <= event.x < panel_x + width
            and panel_y <= event.y < panel_y + height
        ):
            return False
        self.close_panel()
        return True

    def _on_key(self, _widget: Gtk.Widget, event: Gdk.EventKey) -> bool:
        if event.keyval == Gdk.KEY_Escape:
            self.close_panel()
            return True
        return False

    def close_panel(self) -> None:
        """Destroy the window; Gtk.Application then ends the process."""
        self.destroy()

    def refresh(self) -> None:
        """Rebuild the list only when Dunst's history actually changed."""
        entries = dunst_history()
        signature = tuple(
            (
                entry.get("id"),
                entry.get("appname"),
                entry.get("summary"),
                entry.get("body"),
                entry.get("urgency"),
            )
            for entry in entries
        )
        if signature == self._signature:
            return
        self._signature = signature

        for child in self.list.get_children():
            self.list.remove(child)

        if not entries:
            empty = Gtk.Label(label="No notifications")
            empty.get_style_context().add_class("notification-empty")
            self.list.pack_start(empty, False, False, 0)
        else:
            for entry in entries:
                self.list.pack_start(self._card(entry), False, False, 0)
        self.list.show_all()
        GLib.idle_add(self._fit_height)

    def _fit_height(self) -> bool:
        """Make the viewport tall enough for the cards, up to the cap.

        The list is measured at the panel's content width, which is what the
        labels actually wrap against. The extra 18px covers the panel's 8px
        padding on both sides plus its 1px border.

        This runs from an idle callback, so the window may already have been
        destroyed by the time it fires. A destroyed widget has no realization
        and there is nothing left to measure.
        """
        if not self.list.get_realized():
            return GLib.SOURCE_REMOVE
        width = max(1, PANEL_WIDTH - 18)
        _minimum, natural = self.list.get_preferred_height_for_width(width)
        height = max(1, min(natural, MAX_PANEL_HEIGHT - 18))
        self.scroller.set_size_request(-1, height)
        return GLib.SOURCE_REMOVE

    def _dismiss(self, _button: Gtk.Button, entry: dict[str, object]) -> None:
        """Remove one entry from Dunst's history.

        The panel lists saved history, not currently displayed popups, so
        removing the history entry is the correct action. Calling
        `dunstctl close` here would be wrong: Dunst reuses IDs for
        replacements (the volume script does this), so an old card could
        close a completely different popup.

        The rebuild is deferred because doing it inside the button's own
        click handler would destroy that button while GTK is still
        dispatching the event.
        """
        ident = entry.get("id")
        if not isinstance(ident, int):
            return
        try:
            subprocess.run(
                ["dunstctl", "history-rm", str(ident)],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=1,
                check=False,
            )
        except (OSError, subprocess.SubprocessError):
            pass
        GLib.idle_add(self._refresh_after_dismiss)

    def _refresh_after_dismiss(self) -> bool:
        self._signature = None
        self.refresh()
        return GLib.SOURCE_REMOVE

    def _card(self, entry: dict[str, object]) -> Gtk.Widget:
        """Build one notification card from a flattened history entry."""
        card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
        style = card.get_style_context()
        style.add_class("notification-card")

        urgency = str(entry.get("urgency") or "normal").lower()
        if urgency == "critical":
            style.add_class("notification-critical")
        elif urgency == "low":
            style.add_class("notification-low")

        # The header holds the app name and the dismiss button. If the app
        # did not send a name we still need the header, otherwise the button
        # would have nothing to align against.
        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        appname = str(entry.get("appname") or "").strip()
        if appname:
            label = Gtk.Label(label=appname)
            label.set_xalign(0)
            label.set_ellipsize(Pango.EllipsizeMode.END)
            label.get_style_context().add_class("notification-app")
            header.pack_start(label, True, True, 0)
        else:
            header.pack_start(Gtk.Box(), True, True, 0)

        close = Gtk.Button(label="×")
        close.set_relief(Gtk.ReliefStyle.NONE)
        close.set_focus_on_click(False)
        close.set_tooltip_text("Remove notification")
        close.set_valign(Gtk.Align.START)
        close.get_style_context().add_class("notification-close")
        close.connect("clicked", self._dismiss, entry)
        header.pack_end(close, False, False, 0)
        card.pack_start(header, False, True, 0)

        summary = str(entry.get("summary") or "").strip()
        if summary:
            label = Gtk.Label(label=summary)
            label.set_xalign(0)
            label.set_ellipsize(Pango.EllipsizeMode.END)
            label.get_style_context().add_class("notification-summary")
            card.pack_start(label, False, False, 0)

        body = str(entry.get("body") or "").strip()
        if body:
            label = Gtk.Label(label=body)
            label.set_xalign(0)
            label.set_line_wrap(True)
            label.set_line_wrap_mode(Pango.WrapMode.WORD_CHAR)
            label.set_lines(BODY_LINES)
            label.set_ellipsize(Pango.EllipsizeMode.END)
            label.get_style_context().add_class("notification-body")
            card.pack_start(label, False, False, 0)

        return card


class PanelApplication(Gtk.Application):
    """Own the single panel instance and toggle it on repeated launches."""

    def __init__(self) -> None:
        super().__init__(application_id=APP_ID)
        self.window: NotificationPanel | None = None
        self.refresh_id: int | None = None
        self.poll_id: int | None = None
        self.outside_since: float | None = None
        self.connect("activate", self._activate)

    def _activate(self, *_args: object) -> None:
        if self.window is not None:
            self.window.close_panel()
            return

        load_css()
        self.window = NotificationPanel()
        self.window.connect("destroy", self._on_destroy)
        self.add_window(self.window)

        # The hover helper reads this to avoid launching a second panel that
        # would arrive as another `activate` and toggle this one closed.
        try:
            panel_lock_path().write_text(str(os.getpid()), encoding="utf-8")
        except OSError:
            pass

        self.window.refresh()
        self.window.show_all()
        self.window.present()

        if self.refresh_id is None:
            self.refresh_id = GLib.timeout_add(REFRESH_MS, self._refresh)
        self.outside_since = None
        if self.poll_id is None:
            self.poll_id = GLib.timeout_add(CURSOR_POLL_MS, self._poll_cursor)

    def _refresh(self) -> bool:
        if self.window is None:
            self.refresh_id = None
            return GLib.SOURCE_REMOVE
        self.window.refresh()
        return GLib.SOURCE_CONTINUE

    def _poll_cursor(self) -> bool:
        """Close the panel once the pointer has been away for long enough.

        The bell counts as focus as well as the panel itself. Hover-open
        leaves the pointer on the bell, so without that exception the panel
        would close three seconds later while the pointer never left the
        widget, which feels broken.
        """
        if self.window is None:
            self.poll_id = None
            return GLib.SOURCE_REMOVE

        position = cursor_position()
        if position is None:
            # A transient hyprctl failure is not evidence that the pointer
            # left. Skip this tick and keep the current countdown state.
            return GLib.SOURCE_CONTINUE

        if self.window.pointer_is_focused(*position):
            self.outside_since = None
            return GLib.SOURCE_CONTINUE

        now = time.monotonic()
        if self.outside_since is None:
            self.outside_since = now
            return GLib.SOURCE_CONTINUE
        if now - self.outside_since < AUTO_HIDE_SECONDS:
            return GLib.SOURCE_CONTINUE

        # Destroying the window runs _on_destroy(), which removes this
        # source. Clearing the id first keeps it from being removed twice.
        self.poll_id = None
        self.window.close_panel()
        return GLib.SOURCE_REMOVE

    def _on_destroy(self, _window: Gtk.Widget) -> None:
        if self.refresh_id is not None:
            GLib.source_remove(self.refresh_id)
            self.refresh_id = None
        if self.poll_id is not None:
            GLib.source_remove(self.poll_id)
            self.poll_id = None
        self.outside_since = None

        try:
            panel_lock_path().unlink()
        except OSError:
            pass
        # Tell the hover helper not to reopen the panel from the enter event
        # that arrives when this surface disappears from under the pointer.
        try:
            cooldown_path().touch()
        except OSError:
            pass

        self.window = None


def main() -> int:
    # A tiny debugging hook, handy when Dunst changes its JSON shape. This
    # stays out of the UI path so the panel itself has no extra features.
    if "--dump" in sys.argv:
        for entry in dunst_history():
            print(
                f"{entry.get('urgency', 'NORMAL')!s:>8}  "
                f"{entry.get('appname', '')}: {entry.get('summary', '')}"
            )
        return 0

    app = PanelApplication()
    return app.run(sys.argv)


if __name__ == "__main__":
    sys.exit(main())
