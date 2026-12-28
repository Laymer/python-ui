# WS1 integration notes for skins and themes

The owner confirmed WS2’s updated login order during implementation. This supersedes the order in the archived WS1 plan.

- Register before login. Core calls each component’s `OnInitialize(db)` once, then `SetScale(db.scale)`, `SetEnabled(db.enabled)`, and `ApplyTheme(theme, classToken, specKey)`. Disabled components still receive themes. During combat login, use `ns:RunOutOfCombat("componentId.operation", fn)` for restricted work.
- Supply `id`, `title`, `defaults` and an array of `options` with `key`, `type`, `label`. Core supplies enabled and scale controls. Select values are ordered records with `value` and `label`. Custom option changes write to the same database table, then reapply the component’s theme.
- See [NeutralTheme.lua](../PythonUI/Core/NeutralTheme.lua) for fields. Colors are primary, secondary, accent and text as normalized RGBA arrays. The ten standard textures are required. WS2’s `endCap` extension is optional. So are `barBack`, `barFront`, `barCaps` and `barMotion`, the wraparound art of the main bar: it only shows when a theme has all four. `motion` is `"ADD"` (light, the default) or `"BLEND"` (dark smoke). Custom paths include Interface, AddOns, addon folder and .tga suffix. Full-color art stays untinted. Titles occupy the central 176 units of the 256-unit header for WS3’s emblem.
- [ClassSpecs.lua](../PythonUI/Core/ClassSpecs.lua) defines the keys, including BEASTMASTERY for Hunter. Include a DEFAULT for each class. Effective class and spec stay intact when artwork falls back. Bear and Cat share FERAL.
- The standalone copy omits the other two manifests. Use the QA copy for stub-assisted validation only. Copy sibling folders into a separate test directory for integration.
