# Installed Glade UI

The approved planning review inspected the installed reference at:

`C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\GladeUI`

Only one installed addon folder declares GladeUI in its TOC. The optional GladeStudio companion is absent. Some Studio-related Lua files remain in the installed directory but are excluded from the active TOC.

| Property | Finding |
|---|---|
| TOC title | GladeUI |
| TOC version | 0.3.0 |
| README version | 0.3.0-rc.1 |
| Author | Imatree1992 |
| Origin | [CurseForge project 1884548](https://www.curseforge.com/wow/addons/gladeui/files/all) |
| Licence | All Rights Reserved |
| Reference | Installed copy, read-only |

An important distinction emerged from the source. This installed release already contains specialization-specific artwork. Its automatic mode still selects the class, and changing the selected theme requires a UI reload.

These findings come from the approved plan. The Windows installation was unavailable during implementation.

| Area | Installed source evidence | Python UI decision |
|---|---|---|
| Architecture | `ClassTheme.lua:3–16` queues initializers until saved variables load. | Keep delayed initialization and introduce a formal component lifecycle. |
| Load order | `GladeUI.toc:10–25` loads theme definitions, editor, individual interface modules and settings in sequence. | Use the agreed four XML manifests with explicit dependencies. |
| Detection | `ClassTheme.lua:19,79–82` resolves automatic artwork using `UnitClass`. | Detect committed talent-tree investment for every class. |
| Theme identity | `ClassTheme.lua:20–66` defines individual themes and layouts using a flat key collection. | Use nested class/spec registries to eliminate ambiguous names such as Holy and Protection. |
| Theme changes | `ClassTheme.lua:63–65,138–149` caches paths and invokes `ReloadUI()`. | Update registered components dynamically without reloading. |
| Settings | `Settings.lua:40–70,98–144,174–184` combines individual handlers, global accessors and a custom panel. | Generate native Settings controls from component metadata. |
| Persistence | `DecorationEditor.lua:55–85` maintains character-specific offsets and account backups. | Use a single versioned database with independent character and dual-spec records. |
| Events | `Settings.lua:356–369`, `ActionBar.lua:1674–1705` defer and consolidate refreshes. | Retain event-driven refreshes with centralized coalescing. |
| Performance | `GladeUI.lua:438–474`, `CastBar.lua:138–154,245–249` use recurring timers and update hooks for particular features. | Avoid permanent polling for specialization, settings and window layout. |
| Compatibility | `UnitFrames.lua:95–141` overlays the native player frame. `HealerPreset.lua:37–65` accesses Edit Mode layouts. | Leave Blizzard frames and saved Edit Mode layouts untouched. |
| Combat safety | `ActionBar.lua:1664–1679` skips locked refreshes and handles layout failures. | Preserve the latest requested changes through a keyed combat queue. |

All implementation and artwork must be original. No GladeUI source, assets or saved configurations will enter the repository.
