# WS1 integration notes for skins and themes

The owner confirmed WS2’s updated login order during implementation. This supersedes the order in the archived WS1 plan.

- Register before login. Core calls each component’s `OnInitialize(db)` once, then `SetScale(db.scale)`, `SetEnabled(db.enabled)`, and `ApplyTheme(theme, classToken, specKey)`. Disabled components still receive themes. During combat login, use `ns:RunOutOfCombat("componentId.operation", fn)` for restricted work.
- Supply `id`, `title`, `defaults` and an array of `options` with `key`, `type`, `label`. Core supplies enabled and scale controls. Select values are ordered records with `value` and `label`. Custom option changes write to the same database table, then reapply the component’s theme.
- See [NeutralTheme.lua](../PythonUI/Core/NeutralTheme.lua) for fields. Colors are primary, secondary, accent and text as normalized RGBA arrays. The ten standard textures are required. WS2’s `endCap` extension is optional. So are `barBack`, `barFront`, `barCaps` and `barSmoke`, the wraparound art of the main bar and the bars stacked on it: it only shows when a theme has all four. `barSmoke` holds two rows of smoke that repeat sideways. `minimapSmoke` is optional and turns around the ring. Custom paths include Interface, AddOns, addon folder and .tga suffix. Full-color art stays untinted. Titles occupy the central 176 units of the 256-unit header for WS3’s emblem.
- [ClassSpecs.lua](../PythonUI/Core/ClassSpecs.lua) defines the keys, including BEASTMASTERY for Hunter. Include a DEFAULT for each class. Effective class and spec stay intact when artwork falls back. Bear and Cat share FERAL.
- The standalone copy omits the other two manifests. Use the QA copy for stub-assisted validation only. Copy sibling folders into a separate test directory for integration.

## Crownforged in 0.6.0

Warrior Arms, Fury and Protection use the existing registration keys and 22 texture paths per theme. The [source conversion](../tools/art/PROVENANCE.md) takes place at build time. The client continues to use the standard skin, controller and animation code. Warrior DEFAULT and Paladin PROTECTION are separate, unchanged registrations.

The offline Crownforged suite loads the real theme manifest with the client fixtures. In WoW Forever, check automatic and manual selection on both slots, combat deferral, the optional portrait dragon, minimap controls, a full stack beside chat and both controller group sizes. Check for texture loading errors and taint with and without other addons.

## Release verification

The Release workflow publishes on a push to main with an unused TOC version. The first Markdown heading on the first line of the notes supplies the title. Check the installation against its release commit with `python3 .github/release/verify.py PythonUI-0.6.0.zip v0.6.0`.

For CurseForge, inspect the Release job summary and `curseforge/v<version>` commit status. A successful response includes the file ID. Check public availability separately. If the job stopped before upload, resolve the cause and verify in the project dashboard that the file is absent, including pending files. Only then dispatch Release on main with the existing version (without v) and the absence confirmation. Recovery verifies the original GitHub asset and requires a recorded skip for its exact digest. If an upload was attempted and its result is unknown, reconcile it with CurseForge before taking further action.
