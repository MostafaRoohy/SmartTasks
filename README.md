# SmartTasks

SmartTasks is a Task Manager widget (plasmoid) for **KDE Plasma 6** that adds
flexible button-width modes on top of the stock Plasma Task Manager. It is a
fork of the Plasma 6.6.7 Task Manager QML and keeps its features — grouping,
pinned launchers, tooltips with window previews, audio indicators, media and
volume controls, drag-and-drop, and so on.

## Features

Configure via right-click on the widget → **Configure Smart Tasks…** →
**Appearance** → **Button width mode**.

| Mode | Behavior |
| --- | --- |
| **Fill** | Stock behavior: tasks share the available space, each up to **Maximum task width**. |
| **Icons** | Square icon-only buttons (`height × height`); titles appear only in tooltips. |
| **Minimum** | Each button is sized to icon + title, so buttons can have different widths. Launchers also show labels. If all titles do not fit, shorter titles keep their natural width while longer titles are capped at a common width and elided with `…` at the end. Titles are single-line. |
| **Adaptive** | Based on the number of open window tasks (pinned launchers excluded): **1–3** → Fill; **4–6** → compact icon + title; **7 or more** → square icons, except the active window keeps its title (elided if needed). |

**Maximum task width** applies to **Fill** and to the 1–3 window tier of
**Adaptive**: **Tiny**, **Narrow**, **Medium** (default), **Wide**.

Button-width modes are meant for horizontal panels.

Mouse-wheel task cycling has its own **Wrap around at the first and last task**
checkbox under **Behavior → Scrolling behavior** (enabled by default). Disable
it to stop at the first/last task instead of wrapping around.

## Requirements

- KDE Plasma 6 (tested with Plasma 6.6.7 on Kubuntu; uses the Task Manager QML
  API shipped by Plasma 6).
- The stock Plasma Task Manager plugin (`org.kde.plasma.taskmanager`) installed
  on the system — it is part of `plasma-workspace` and present by default.
- x86_64 systems can use the bundled prebuilt bridge library. On other
  architectures, rebuild the bridge (see
  [Building the bridge from source](#building-the-bridge-from-source)).

## Installation

### From a git clone (recommended)

```bash
git clone https://github.com/MostafaRoohy/SmartTasks.git
cd SmartTasks
./install.sh
```

`install.sh` installs SmartTasks to
`~/.local/share/plasma/plasmoids/org.kde.plasma.smarttasks/` (using
`kpackagetool6` when available) and restarts `plasmashell`. Pass `--no-restart`
to skip the restart.

Then add the widget:

1. Right-click the panel → **Enter Edit Mode** → **Add Widgets…**
2. Search for **Smart Tasks** and add it to the panel.
3. If you want to replace the stock Task Manager, remove it from the panel once
   SmartTasks is in place. Pinned launchers are configured per widget, so add
   your favorites to SmartTasks afterwards.

### Manual installation

```bash
kpackagetool6 --type Plasma/Applet --install package
systemctl --user restart plasma-plasmashell.service
```

Alternatively, copy the `package/` directory to
`~/.local/share/plasma/plasmoids/org.kde.plasma.smarttasks/` and restart
`plasmashell`.

### Updating

```bash
git pull
./install.sh
```

### Uninstalling

```bash
./uninstall.sh
```

or:

```bash
kpackagetool6 --type Plasma/Applet --remove org.kde.plasma.smarttasks
systemctl --user restart plasma-plasmashell.service
```

Removing the package does not edit your panel configuration; remove the widget
in panel Edit Mode if its placeholder is still shown.

## Configuration keys

Defined in `package/contents/config/main.xml`:

- `widthMode` enum: `Fill` (0, default), `Icons` (1), `Minimum` (2),
  `Adaptive` (3).
- `taskMaxWidth` enum: `Tiny` (0), `Narrow` (1), `Medium` (2, default),
  `Wide` (3).
- `wheelWrapAround` bool: whether mouse-wheel task cycling wraps from the last
  task to the first and vice versa; default `true`.

All other keys are the stock Task Manager settings.

## Project layout

```
package/           Installable Plasma applet package (metadata.json, contents/…)
  contents/ui/bridge/  Bundled libsmarttasksbridge.so and its qmldir
bridge/            Bridge plugin source: smarttasksbridge.cpp, CMakeLists.txt, build.sh
tests/             Headless Qt/QML tests for mouse-wheel task cycling
install.sh         Install/upgrade for the current user
uninstall.sh       Remove for the current user
LICENSE            GPL-2.0
```

## How it works

The QML files in `package/contents/ui/` are based on Plasma 6.6.7's Task Manager
QML and import the stock C++ QML module:

```qml
import plasma.applet.org.kde.plasma.taskmanager as TaskManagerApplet
```

That module (`org.kde.plasma.taskmanager`) is only registered once the stock
Task Manager plugin shared object is loaded, which normally does not happen
when a third-party plasmoid is instantiated. To make the stock C++ types
(`Backend`, `SmartLauncherItem`, `TaskTools`, `LayoutMetrics`) available, the
QML files that need them do `import "bridge"` before the stock import. The
bridge's module registration callback finds and `dlopen()`s the system
`org.kde.plasma.taskmanager.so`, which triggers its normal QML type
registration, and then registers the bridge's own module URI.

The bridge searches for the plugin under the Qt 6 plugin directory
(`QLibraryInfo::PluginsPath`, e.g. `/usr/lib/x86_64-linux-gnu/qt6/plugins` on
Kubuntu), the application's library paths, and common fallback directories.
To point it at a non-standard location, set
`SMARTTASKS_TASKMANAGER_PLUGIN=/full/path/to/org.kde.plasma.taskmanager.so` in
the environment of `plasmashell` (for example with a systemd user drop-in) and
restart `plasmashell`.

## Building the bridge from source

This is only needed if you change `bridge/smarttasksbridge.cpp` or if you are
on a CPU architecture for which no prebuilt bridge is bundled.

```bash
sudo apt install build-essential cmake qt6-base-dev qt6-declarative-dev
./bridge/build.sh
```

`build.sh` configures and builds with CMake and copies the resulting
`libsmarttasksbridge.so` into `package/contents/ui/bridge/`. After rebuilding,
run `./install.sh` again (with `--no-restart` and restart manually if you
prefer).

## Tests

The repository includes headless Qt/QML tests for the mouse-wheel task cycling:

- `tests/tst_tasktools.qml` — exercises `package/contents/ui/code/TaskTools.js`
  (wrap on/off at both ends, default wrap when the argument is omitted, skip
  minimized, launchers, single task, and per-task window cycling).
- `tests/tst_mousehandler_wheel.cpp` — loads the real
  `package/contents/ui/MouseHandler.qml` in `QQuickView` with a stub
  `Plasmoid.configuration` and delivers real Qt wheel events, checking forward
  and backward scrolling, wrap on/off, and toggling the checkbox at runtime.

```bash
sudo apt install build-essential cmake qt6-base-dev qt6-declarative-dev
./tests/run-tests.sh
```

The tests run headless using Qt's `offscreen` platform plugin.

## Troubleshooting

- Follow the logs:
  `journalctl --user -u plasma-plasmashell.service -b | grep -i smarttasks`
- If the widget fails to load with a `SmartTasksBridge: could not find the
  Plasma Task Manager plugin` message, the bridge could not locate the stock
  plugin. Check where it lives:
  `find /usr -name org.kde.plasma.taskmanager.so 2>/dev/null`
  Then rebuild the bridge or set `SMARTTASKS_TASKMANAGER_PLUGIN` as described
  above.
- After editing QML or reinstalling, restart the shell:
  `systemctl --user restart plasma-plasmashell.service` (or log out and back
  in).
- If a Plasma update changes the stock Task Manager QML in a way that breaks
  the widget, check the logs above and compare against the upstream Task Manager
  sources for your Plasma version.

## Credits

- Based on KDE Plasma's Task Manager plasmoid (`org.kde.plasma.taskmanager`),
  © Eike Hein, Nate Graham and KDE contributors.
- SmartTasks modifications and bridge plugin: Smart Tasks contributors.

## License

GPL-2.0-or-later. See [LICENSE](LICENSE). Original KDE files retain their SPDX
headers.
