# Lanterna: design

**Goal:** make the window in use stand out, and more so during a focus session in [Mensola](https://mensola.netlify.app).

**Constraints:** macOS 26 or later, Swift only, no permissions, no change to Mensola.

**Approaches considered:** a sheet over everything with a hole for the window (the hole lags behind while a window is dragged), Accessibility events (needs a permission), a sheet right behind the window (chosen).

**Decisions**
- One black sheet per screen, ordered below the front window of the active app. It has to be on screen before macOS accepts that order.
- macOS does not say when a window comes to the front inside an app, so Lanterna looks at the order of windows four times a second, and only while it is on.
- Mensola's focus timer is read from its settings file, never written. If the file changes shape, the focus level simply stays off.
- A focus session can only make it darker, never lighter.
