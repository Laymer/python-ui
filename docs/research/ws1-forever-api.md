# Forever client verification

The installed client's `Logs/gx.log:3`, executable version and `WTF/Config.wtf:157` establish build **1.60.1.71619** and interface **16001**.

The planning review matched this against the [Blizzard UI source for build 71619](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns).

| Reported fact | Verdict | Implementation consequence |
|---|---|---|
| Interface number 16001 | **Confirmed** locally | Use `## Interface: 16001`. |
| `_forever_/Interface/AddOns/` installation directory | **Confirmed** locally | Document that exact installation location. |
| TOC suffix requirements | **Partially confirmed** | Use the contracted `PythonUI.toc`. Unsuffixed fallback is documented. Native suffix precedence remains untested locally. |
| Modern Mainline-style API | **Confirmed** | Use modern API namespaces and Camelot-specific behavior. |
| Legacy `GetTalentInfo` and `GetNumTalentTabs` globals | **Confirmed absent in the public runtime dump** | Never depend on either global. The namespaced talent API is a different interface. |
| Project ID changed from 1 to 18 | **Confirmed** | Detect required capabilities instead of gating on project IDs. |
| `GetSpecializationInfo` identifies an individual talent tree | **Wrong for Forever** | Its specialization identity is class-level. Read the trait groups instead. |
| `CamelotCombat` and `GetGroupCurrencyInfo` | **Confirmed in source** | Use these for active-build detection. |
| Secret-value restrictions | **Confirmed in source** | Guard restricted values before comparisons, arithmetic, indexing and persistence. |
| Protected-frame combat restrictions | **Confirmed in source** | Defer restricted work until combat ends. |
| Historical secure-snippet and paging bugs | **Untested** | WS1 will avoid secure snippets and paging modifications entirely. |
| Missing XML behavior in the bare WS1 checkout | **Untested** | Verify separately with the live client. |

Relevant evidence includes the [early beta runtime dump](https://github.com/Ketho/BlizzardInterfaceResources/blob/659e8042049df854c114714f8ecd640823a1cd5c/README.md#L7-L15), [later public runtime dump](https://github.com/Ketho/BlizzardInterfaceResources/blob/bac27281b3eefc8d1cce526c96ad63a2039d41ad/README.md#L7-L17), [current project constants](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_ProjectConstants/Camelot/ProjectConstants.lua), [trait API definitions](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/SharedTraitsDocumentation.lua) and [frame restrictions](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua).

## Settings and combat

Build 71619 exposes [proxy settings and categories](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_Settings_Shared/Blizzard_Settings.lua#L134-L180) and [external update notification](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_Settings_Shared/Blizzard_Settings.lua#L206-L211). [Proxy initialization](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_Settings_Shared/Blizzard_Setting.lua#L327-L353) requires matching default and variable types. The [section header](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_Settings_Shared/Blizzard_SettingControls.lua#L108-L134) supports a dynamic name. The window checks frame visibility and geometry separately, in a protected call outside combat. Neither a restricted value nor a failed geometry read is used for persistence.

The Windows installation findings above were supplied by the approved plan. Implementation checks used published UI sources, Lua 5.1 and mock APIs. Live loading, combat, art and Settings behavior remain open.

[Native texture slicing](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleTextureBaseAPIDocumentation.lua#L622-L645) takes pixel margins and defaults to stretching. The panel scales the destination frame for compact heights. Neutral uses a solid game background with slicing cleared.
