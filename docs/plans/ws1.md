# Python UI — Workstream 1: Core, Specialization Detection and Spec Window

## 1. Objective and scope

Deliver the foundation of Python UI for World of Warcraft Forever, supporting all **27 specializations across nine classes**, automatic theme switching, persistent settings, a themed modular specialization window and researched stat priorities.

| Item | Decision |
|---|---|
| Repository | [Laymer/python-ui](https://github.com/Laymer/python-ui) |
| Branch | `ws1-core` |
| Working directory | `/home/laymer/Devel/repos/python-ui-ws1` |
| Starting commit | `baf68b2` |
| Target client | WoW Forever 1.60.1.71619 |
| TOC interface | `16001` |
| Saved variables | `PythonUIDB` |
| Language | English, with centralized translatable strings |
| Delivery | One regular pull request into `main`, without merging |

The existing WS1 worktree is clean. No addon code, research documents or repository changes have been written during planning.

The shared contract remains unchanged. WS1 will operate independently of WS2 and WS3 using the built-in neutral theme and isolated, uncommitted testing fixtures.

## 2. Research findings

### 2.1 Installed Glade UI

I located and inspected the installed reference at:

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

The full analysis will be saved in `docs/research/ws1-glade-ui.md`.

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

### 2.2 Forever client verification

The installed client's `Logs/gx.log:3`, executable version and `WTF/Config.wtf:157` establish build **1.60.1.71619** and interface **16001**.

I matched this against the [Blizzard UI source for build 71619](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns).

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

### 2.3 Verified specialization group IDs

All 27 group IDs have been identified for the installed build using the [TraitNodeGroupDisplayInfo](https://wago.tools/db2/TraitNodeGroupDisplayInfo/csv?build=1.60.1.71619) and [SkillLine](https://wago.tools/db2/SkillLine/csv?build=1.60.1.71619) game tables.

| Class | Tree ID | Specialization 1 | Specialization 2 | Specialization 3 |
|---|---:|---|---|---|
| Warrior | 1117 | Arms `11650` | Fury `11657` | Protection `11670` |
| Paladin | 1100 | Holy `11486` | Protection `11541` | Retribution `11559` |
| Hunter | 1091 | Beast Mastery `11372` | Marksmanship `11371` | Survival `11370` |
| Rogue | 1111 | Assassination `11580` | Combat `11573` | Subtlety `11572` |
| Priest | 1114 | Discipline `11608` | Holy `11615` | Shadow `11622` |
| Shaman | 1082 | Elemental `11326` | Enhancement `11363` | Restoration `11362` |
| Mage | 1112 | Arcane `11582` | Fire `11594` | Frost `11601` |
| Warlock | 1116 | Affliction `11629` | Demonology `11636` | Destruction `11637` |
| Druid | 1089 | Balance `11328` | Feral `11347` | Restoration `11340` |

The [Camelot talent frame](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.lua#L82-L121) demonstrates how to obtain group information and associate currency results by group ID. Its [tree headers](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.lua#L331-L344) read the first currency's spent value.

The IDs are verified against build data. Live detection on actual characters remains an acceptance test.

## 3. Shared decisions for WS2 and WS3

**These are the confirmed conventions to pass to the other agents.** They clarify the existing contract without changing its signatures.

| Topic | Agreed behavior |
|---|---|
| Automatic selection | Unique highest positive investment wins. Ties and zero points select `DEFAULT`. |
| Manual override | Auto, class DEFAULT, or one of the character's three specs. Controls artwork and stat priorities together. |
| Persistence | Component settings and layout per character. Manual override and stat variants per dual-spec slot. |
| Missing artwork | `GetActive()` and `ApplyTheme()` retain the effective class/spec keys while supplying fallback artwork. |
| Colors | Positional RGBA arrays containing four normalized numbers. |
| Custom textures | Full addon-relative game paths including `.tga`. |
| Neutral theme | Reserved name `Neutral`. All visuals use stock game assets. WS2 adapts their fitting to stock texture geometry. |
| Component database | Flat component settings with `enabled` and `scale` reserved. |
| Select choices | Ordered records with named `value` and `label` fields. |
| Custom option updates | Persist the option and reapply that component's theme. |
| Initialization | Initialize all components once, set scale, apply theme, then set enabled state. |
| Disabled components | Receive theme updates and cache them without showing artwork. |
| Combat changes | Persist requested settings immediately and apply the latest combined state after combat. |
| Combat login | Run the normal callbacks with combat-safe setup only. Defer restricted effects through the shared queue. |
| Scale | 75%–150% in 5% increments. Default 100% unless declared otherwise. |
| Language | English first. |
| Window | 256 UI units wide with a 256×32 header. |
| Header artwork | Keep the central 80% readable for a centered specialization name. No baked-in lettering. |

WS2 must namespace its deferred-work keys to avoid collisions between components. WS3 should provide the nine class defaults alongside the specialization artwork as agreed.

## 4. File structure

```text
python-ui-ws1/
├── PythonUI/
│   ├── PythonUI.toc
│   ├── Core/
│   │   ├── Core.xml
│   │   ├── Bootstrap.lua
│   │   ├── Locale.lua
│   │   ├── Database.lua
│   │   ├── CombatQueue.lua
│   │   ├── ClassSpecs.lua
│   │   ├── SpecDetector.lua
│   │   ├── NeutralTheme.lua
│   │   ├── Themes.lua
│   │   ├── Components.lua
│   │   ├── Settings.lua
│   │   ├── Commands.lua
│   │   └── Events.lua
│   └── Modules/
│       ├── Modules.xml
│       ├── SpecWindow.lua
│       ├── StatPriority.lua
│       └── Data/
│           ├── Warrior.lua
│           ├── Paladin.lua
│           ├── Hunter.lua
│           ├── Rogue.lua
│           ├── Priest.lua
│           ├── Shaman.lua
│           ├── Mage.lua
│           ├── Warlock.lua
│           └── Druid.lua
├── docs/
│   ├── plans/
│   │   └── ws1.md
│   └── research/
│       ├── ws1-glade-ui.md
│       ├── ws1-forever-api.md
│       ├── ws1-specializations.md
│       └── ws1-stat-priorities.md
├── .github/
│   ├── workflows/
│   │   └── ws1-tests.yml
│   └── ws1/
│       ├── fixtures/
│       ├── tests/
│       ├── run.lua
│       └── validate.py
└── README.md
```

The TOC will contain the required manifests in exactly this order:

1. `Core/Core.xml`
2. `Themes/Themes.xml`
3. `Skins/Skins.xml`
4. `Modules/Modules.xml`

No WS2 or WS3 paths will be committed by WS1. Temporary fixtures will exist exclusively in isolated testing copies outside the repository checkout.

## 5. Core implementation

### 5.1 Bootstrap and lifecycle

Use the private addon namespace supplied by WoW through `local _, ns = ...`.

The core will own three lifecycle stages.

| Stage | Responsibility |
|---|---|
| File loading | Declare interfaces, create registries, accept registrations and subscribe to lifecycle events. |
| `ADDON_LOADED` | Filter for PythonUI, validate the database and perform versioned migrations. |
| `PLAYER_LOGIN` | Resolve character and slot, initialize components, determine the active theme, apply settings and register native controls. |

The lifecycle will be idempotent. Repeated world-entry events must never recreate components or repeat `OnInitialize`.

A failure in one component will produce a diagnostic identifying that component while permitting the others to initialize and receive subsequent updates.

### 5.2 Database

Use one account-level saved variable, `PythonUIDB`, with schema version 1.

```text
PythonUIDB
├── schemaVersion
└── characters
    └── character GUID
        ├── components
        │   ├── specWindow
        │   │   ├── enabled
        │   │   ├── scale
        │   │   ├── locked
        │   │   └── position
        │   └── other registered component IDs
        └── slots
            ├── 1
            │   ├── override
            │   └── variants by specialization
            └── 2
                ├── override
                └── variants by specialization
```

Implementation requirements:

- Initialize clean installations with defaults.
- Maintain ordered, repeatable schema migrations.
- Deep-copy component defaults to prevent shared mutable settings.
- Repair invalid known fields while preserving unrelated settings.
- Preserve explicit `false` values.
- Retain saved settings for components absent during standalone testing.
- Never overwrite a database from a newer, unsupported schema. Use temporary defaults and report the incompatibility.
- Never write settings under an unknown character identity or unreadable slot.
- Store normalized UI coordinates for manual window positioning.

### 5.3 Specialization detector

The detector will be independent of visible talent UI frames and localized specialization names.

**Resolution sequence**

1. Read the player's uppercase class token.
2. Resolve the active dual-spec slot with `C_SpecializationInfo.GetActiveSpecGroup()`.
3. Check for a valid manual override belonging to that class and slot.
4. Obtain the active talent configuration through `C_ClassTalents.GetActiveConfigID()`.
5. Use `C_SpecializationInfo.GetCombatConfigIDForSpecGroup()` as the slot-specific fallback.
6. Read `C_Traits.GetConfigInfo()` and validate its configuration type and expected class tree.
7. Obtain display groups through `C_Traits.GetGroupDisplayInfoByTreeID()`.
8. Match the three verified group IDs and corresponding skill-line IDs.
9. Read `C_Traits.GetGroupCurrencyInfo()` and associate results by `traitNodeGroupID`.
10. Determine the unique highest committed investment.
11. Publish the effective identity when it changes.

Prefer `CamelotCombat`. Accept a combat configuration only when its class tree and group identities also match the verified map.

The detector will feature-check required APIs and preserve a safe neutral/default experience when unavailable.

#### Resolution rules

| Situation | Result |
|---|---|
| `0 / 0 / 0` | `DEFAULT` |
| `1 / 0 / 0` | First specialization |
| `20 / 15 / 16` | First specialization |
| `20 / 20 / 11` | `DEFAULT` |
| `17 / 17 / 17` | `DEFAULT` |
| Present display group with omitted zero-spend currency row | Treat as zero |
| Missing or unexpected display groups | Unavailable detection with diagnostics |
| Uncommitted talent preview | Keep the last committed result for the same slot and configuration |
| Respec confirmed | Recalculate immediately after the committed update |
| Dual-spec switch | Resolve the newly active slot, override and configuration |
| Invalid manual selection | Return to Auto |
| Manual DEFAULT | Use the class default and unavailable stat state |
| Feral form change | Retain `DRUID / FERAL` |
| Temporary configuration mismatch | Retry without applying stale slot results |

During loading or configuration transitions, coalesce events onto the next frame and use bounded retries at approximately 0.1, 0.5 and 1.5 seconds. Later relevant events can trigger a fresh attempt. No permanent polling.

Do not require `IsConfigPopulated()` to succeed for intentionally empty builds.

#### Event coverage

Register supported events from the current client, including:

- `PLAYER_LOGIN`
- `PLAYER_ENTERING_WORLD`
- `PLAYER_LEVEL_UP`
- `PLAYER_TALENT_UPDATE`
- `ACTIVE_TALENT_GROUP_CHANGED`
- `ACTIVE_COMBAT_CONFIG_CHANGED`
- `ACTIVE_PLAYER_SPECIALIZATION_CHANGED`
- `TRAIT_CONFIG_CREATED`
- `TRAIT_CONFIG_UPDATED`
- `TRAIT_CONFIG_LIST_UPDATED`
- `TALENTS_INVOLUNTARILY_RESET`
- `PLAYER_REGEN_DISABLED`
- `PLAYER_REGEN_ENABLED`

Always re-read the player's actual active configuration after event bursts. Ignore inspected players and inactive talent-tab previews.

### 5.4 Theme engine

Implement the exact contracted interface.

| Function | Responsibility |
|---|---|
| `ns.Themes:Register(classToken, specKey, theme)` | Validate and register one theme under its class and spec. |
| `ns.Themes:Get(classToken, specKey)` | Resolve exact theme, class default, then built-in neutral. |
| `ns.Themes:GetActive()` | Return the active theme and effective class/spec keys. |

Validate theme names, required colors, normalized channels and all ten texture fields. Reject malformed or duplicate registrations with an actionable diagnostic while retaining the existing valid registration.

Determine changes using the effective class/spec identity and resolved theme object. This ensures switching between two specializations using the same neutral artwork still refreshes every component.

Do not mutate registered themes or require `/reload`.

#### Neutral theme

Provide all ten texture fields using game-shipped assets. Candidate assets verified in Blizzard source include:

- `Interface\Buttons\UI-Quickslot2`
- `Interface\Buttons\UI-Quickslot-Depress`
- `Interface\Buttons\ButtonHilight-Square`
- `Interface\Buttons\UI-Slot-Background`
- `Interface\Common\RingBorder`
- `Interface\DialogFrame\UI-DialogBox-Background-Dark`
- `Interface\Tooltips\UI-Tooltip-Background`

Use a dark charcoal surface, muted steel borders, restrained gold accents and high-contrast text.

The neutral minimap must retain a transparent center. WS2 will fit the stock ring and ornament independently of the custom artwork dimensions. Visual validation is required in-game.

### 5.5 Component registry

Implement `ns.Components:Register(component)` with stable registration order and unique component IDs.

Each registered component receives its own persistent settings table. The core retains the component reference and performs the agreed lifecycle:

1. `OnInitialize(self, db)` once.
2. `SetScale(self, scale)`.
3. `ApplyTheme(self, theme, classToken, specKey)`.
4. `SetEnabled(self, enabled)`.

Subsequent theme switches invoke `ApplyTheme` for every component, including disabled components. Custom option changes reapply only the affected component.

Components must avoid creating duplicate frames, hooks or textures during repeated theme applications.

### 5.6 Combat queue

Implement `ns:RunOutOfCombat(key, fn)`.

- Execute immediately outside combat.
- During combat, retain one pending callback per key.
- Replace an earlier callback when the same key is reused.
- Remove obsolete pending work when a newer call executes immediately.
- Recheck combat restrictions before each callback.
- Isolate callback failures.
- Preserve outstanding work if combat restarts during processing.

Use a consolidated core refresh for pending theme, scale and enabled-state changes. Resolve the latest requested state before draining dependent component work.

During combat login or `/reload`, the ordinary callbacks will initialize combat-safe state and defer any restricted visual operations.

The native settings page will indicate that changes are pending until combat ends.

## 6. Settings and commands

Use Blizzard's [native Settings framework](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_Settings_Shared/Blizzard_Settings.lua#L134-L178), with typed proxy settings and generated controls.

### Settings layout

```text
Settings → AddOns → Python UI

General
  Automatic specialization / manual override
  Detected specialization
  Current theme and fallback status
  Pending combat changes

Spec Window
  Enable
  Scale
  Lock position
  Reset position

Action Bars                         [when registered]
  Enable
  Scale
  Component-defined options

Minimap                             [when registered]
  Enable
  Scale
  Component-defined options
```

Support the three contracted option types.

| Type | Behavior |
|---|---|
| `toggle` | Boolean checkbox |
| `slider` | Numeric control respecting minimum, maximum and step |
| `select` | Ordered dropdown with named value and label records |

Validate option defaults and saved values against their declared types. Keep disabled components configurable. Refresh slot-specific controls even when changing slots produces the same visual identity.

### Commands

| Command | Behavior |
|---|---|
| `/pythonui` | Open the native Python UI settings category |
| `/pythonui status` | Report build, class, slot, active configuration, readable group totals, automatic result, override, active theme, fallback status and pending work |

Diagnostics must omit inaccessible secret values.

## 7. Spec window

### 7.1 Component definition

| Property | Definition |
|---|---|
| ID | `specWindow` |
| Title | Spec Window |
| Enabled | `true` |
| Scale | `1.0` |
| Locked | `true` |
| Position | Automatic upper-left |
| Width | 256 UI units |
| Header | 256×32 UI units |
| Body | Adaptive nine-slice panel |
| Initial module | `statPriority` |
| Options | Lock position, plus a native reset-position action |

`OnInitialize` creates the independent root frame, persistent texture regions, header, module host and controls.

`ApplyTheme` updates existing textures and text colors, applies the theme to each module and refreshes the effective specialization.

`SetEnabled` controls the window's visibility without discarding module state.

`SetScale` adjusts the entire window and recomputes its safe position.

### 7.2 Visual design

Illustrative layout:

```text
╭──────────────────────────────╮
│           COMBAT             │  Themed header
├──────────────────────────────┤
│ STAT PRIORITY                │
│ Level 60 · Swords / Maces  ▾ │
│                              │
│  1   Highest priority        │
│  2   Second priority         │
│  3   Third priority          │
│                              │
│  View all                 ▾  │
╰──────────────────────────────╯
```

The example is structural and contains no invented stat recommendations.

- Render `windowPanel` using nine slices with the agreed 48-pixel source margins.
- Scale destination corners proportionally for compact panel heights.
- Render `windowHeader` at its original 8:1 aspect ratio.
- Center the specialization name within the safe region.
- Display manual selection and preview indicators in the body.
- Show a compact summary of the first three ranked groups.
- Expand in place to reveal remaining priorities, conditions and attribution.
- Use scrolling when the expanded content exceeds the available screen space.
- Retain explicit ties, soft caps and repeated post-cap priorities.

### 7.3 Position and Blizzard frame compatibility

The default position will begin 16 UI units from the upper-left edges of `UIParent`.

Blizzard's [Classic player-frame preset](https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_EditMode/Mainline/EditModePresetLayouts.lua#L1048-L1061) occupies that area.

Automatic placement will therefore:

1. Attempt the upper-left position.
2. Check visible player and pet frame bounds when readable.
3. Move the Python UI window below the occupied bounds with a small gap.
4. Check visible party and compact raid-frame bounds.
5. Shift right of the occupied group area if necessary and space permits.
6. Clamp the window to the screen.

Reevaluate after world entry, Edit Mode changes, display or UI-scale changes, group changes and player pet changes. Defer protected or unsafe geometry reads until suitable.

The window will remain independently anchored to `UIParent`. It will never move, reparent, hide or modify Blizzard's player frame or saved layouts.

Saved manual positions take priority over automatic collision avoidance. Unlocking permits header dragging outside combat. Reset restores automatic placement.

### 7.4 Module container

Expose the WS1-owned extension point `ns.SpecWindow:RegisterModule(module)`.

| Member | Responsibility |
|---|---|
| `id` | Stable, unique module identifier |
| `title` | Human-readable module title |
| `Create(self, parent)` | Construct module content once |
| `Refresh(self, classToken, specKey)` | Refresh content for the selected specialization |
| `ApplyTheme(self, theme)` | Update existing visual elements |

Register modules in deterministic order. Create a separate content container for each. Hide module navigation while only one module exists and expose a selector automatically when additional modules register.

The stat-priority module will be the sole production module in this delivery.

## 8. Stat-priority module and research

### 8.1 Source policy

Use only explicit, dated World of Warcraft Forever rankings. Preserve the author's documented conditions.

The research hierarchy is:

1. Patch-labeled, dated Forever expert guides containing explicit rankings.
2. Dated Forever guides with separately documented patch applicability.
3. Explicit published Forever simulation rankings with identifiable build and assumptions.
4. `Not available` when the required evidence is absent.

Never derive rankings from unordered stat descriptions, raw mixed-unit simulation weights, older expansion data or another specialization.

Each supported entry will contain:

| Field | Content |
|---|---|
| `variant` | Human-readable role, level or build |
| `minLevel`, `maxLevel` | Applicable level range |
| `stats` | Ordered priority groups, retaining ties and conditions |
| `source` | Direct source URL |
| `date` | Source publication, update or verification date |
| `gameVersion` | Supported Forever patch or documented build |
| `condition` | Applicable talent, role or equipment assumption when needed |

The research notes will distinguish source-stated versions from separately established patch applicability. The locally installed build will never be misrepresented as a guide's publication build.

### 8.2 Preliminary coverage

Research has identified candidate sources for all 27 endgame specializations. Final inclusion requires entry-by-entry review.

| Class | Endgame research | Leveling research |
|---|---|---|
| Warrior | Arms, Fury, Protection | All three, including contextual leveling guidance |
| Paladin | Holy, Protection, Retribution | All three, with role and talent conditions |
| Hunter | All three, including conditional and simulation rankings | All three, including Careful Aim variants |
| Rogue | All three, including Combat weapon variants | All three |
| Priest | Discipline, Holy, Shadow | All three |
| Shaman | Elemental, Enhancement, Restoration | Elemental and Enhancement candidates |
| Mage | Arcane, Fire, Frost | Frost AoE candidate |
| Warlock | Affliction, Demonology, Destruction | All three |
| Druid | Balance, Feral Cat, Feral Bear, Restoration | Feral candidate |

**Current leveling coverage is 22 candidate specializations out of 27.** Balance and Restoration Druid, Arcane and Fire Mage, and Restoration Shaman lack sufficiently clear leveling rankings in the initial review.

Primary research sources include:

- [Method's Forever class guides](https://www.method.gg/wow-forever/class-guides)
- [Talents Forever's published rankings](https://talentsforever.com/stat-priority)
- [Forever build chronology](https://talentsforever.com/builds)
- [Icy Veins Feral role-specific priorities](https://www.icy-veins.com/wow-forever/feral-druid-melee-dps-and-tank-pve-stat-priority)
- [Mobalytics Warrior leveling guide](https://mobalytics.gg/wow-forever/classes/warrior-leveling-guide)
- [Mobalytics Hunter leveling variants](https://mobalytics.gg/wow-forever/classes/hunter-leveling-1-60-vareion)

Each class's final research record will include direct page links, dates, version evidence, accepted variants and reasons for rejecting unsuitable sources.

### 8.3 Selection behavior

- Automatically filter recommendations by character level.
- Use sourced leveling recommendations before level 60.
- When leveling guidance is unavailable, display `Not available` and offer a clearly marked level-60 PvE preview.
- At level 60, use the appropriate endgame recommendation.
- Prompt for an explicit choice when several applicable variants exist.
- Remember each choice by character, dual-spec slot and specialization.
- Keep Feral Cat and Bear as separate stat variants under the same `FERAL` theme.
- Let users select talent- and equipment-dependent variants explicitly.
- Show `Not available` for undetermined specializations.
- Refresh upon leveling, changing specialization, selecting a variant or changing an override.

No live equipment scanning, combat-stat calculation or automatic form-based role inference is required.

## 9. Implementation sequence and subagent split

Implementation begins only after plan approval.

| Step | Work | Owner |
|---|---|---|
| 1 | Save approved plan and reviewed GladeUI/API research | Codex |
| 2 | Create TOC, manifests, bootstrap, database and combat queue | Codex |
| 3 | Implement all 27 ID mappings and specialization detector | Subagent A |
| 4 | Research and populate Warrior, Paladin, Hunter and Rogue data | Subagent B |
| 5 | Research and populate Priest, Shaman, Mage, Warlock and Druid data | Subagent C |
| 6 | Implement theme/component registries, neutral theme and lifecycle | Codex |
| 7 | Implement native settings and commands | Codex |
| 8 | Implement spec window, module container and priority renderer | Codex |
| 9 | Review every contributed mapping, source and data entry | Codex |
| 10 | Build automated tests, isolated staging copies and documentation | Codex |
| 11 | Run checks, critique implementation, correct findings and rerun | Codex |
| 12 | Rebase on `main`, push `ws1-core` and open the PR | Codex |

Subagent A will own only `ClassSpecs.lua`, `SpecDetector.lua` and its assigned specialization research. The data subagents will each own their separate class files and separately named WS1 research notes.

I will own integration, final review and the consolidated research documentation. No subagent will work in another workstream's checkout.

## 10. Testing and acceptance criteria

### 10.1 Automated tests

Provide a Lua 5.1-compatible harness with mocked WoW APIs under `.github/ws1/`, accompanied by Python validation and GitHub Actions.

| Suite | Required coverage |
|---|---|
| Syntax and manifests | Parse all owned Lua and XML files, validate ordered TOC entries and detect missing owned files. |
| Specializations | Verify all 27 unique leaders using independently checked IDs and shuffled API result order. |
| Fallbacks | Zero points, two-way ties, three-way ties, incomplete data, missing APIs, wrong classes and unavailable configurations. |
| Dual spec | Alternating slots, identical detected specs with different overrides, rapid switches and stale configuration events. |
| Talent changes | Staged allocations, cancellation, committed reset, hybrid builds and subsequent specialization changes. |
| Persistence | Fresh database, malformed fields, migrations, false-valued settings, character isolation and newer schemas. |
| Themes | Exact lookup, class fallback, neutral fallback, invalid entries, duplicate registration and effective-key changes. |
| Components | Initialization order, disabled updates, scale, option changes, failed-component isolation and duplicate prevention. |
| Combat | Immediate execution, replacement by key, multiple keys, callback failures, combat reload and interrupted queue draining. |
| Secret values | Simulated restricted values that fail if compared, calculated with or persisted. |
| Window | Automatic placement, player/pet/group collisions, manual positioning, clamping, scale and module refresh. |
| Stat data | All 27 catalog entries, attribution completeness, date/version validation, missing guidance and level/variant selection. |

Automated tests must run without depending on external websites or installed GladeUI files.

### 10.2 Client staging

Prepare two test copies outside the live WoW installation:

- **Standalone copy** containing actual WS1 production files and the agreed TOC.
- **QA copy** containing transient manifests, simulated specialization inputs and an observer component for validating theme dispatch.

The QA copy will support cycling through the complete specialization matrix and exercising fallback cases. Its simulation commands, fixtures and observer will be excluded from the shipped addon.

The production copy will never present simulated detection as genuine client behavior.

### 10.3 In-game acceptance procedure

The completed PR will include exact staging paths and installation instructions. The following is the planned test sequence.

| Test | Procedure | Expected result |
|---|---|---|
| Installation | With WoW closed, install the standalone `PythonUI` folder into `_forever_\Interface\AddOns\`. Enable only Python UI initially. | Addon loads and displays the neutral specialization window without sibling implementations. |
| API diagnostics | Run `/console scriptErrors 1`, `/reload`, then `/pythonui status`. | Correct build, class, active configuration and readable talent totals. |
| No talents | Log into a character without spent talent points. | Class DEFAULT or neutral artwork and unavailable priority state. |
| Normal build | Compare the three visible talent-tree totals with `/pythonui status`. | Unique highest tree matches the displayed specialization. |
| Hybrid and tie | Apply an available hybrid or tied build and inspect the resulting status. | Unique leader or DEFAULT according to the agreed rule. |
| Staged changes | Preview changes in the talent UI before committing them. | Existing committed specialization remains active. |
| Dual spec | Switch between primary and secondary specializations repeatedly. | Correct identities and saved choices restore without `/reload`. |
| Manual override | Open `/pythonui`, select each same-class specialization, select DEFAULT, then Auto. | Artwork, window and stat priorities stay synchronized. |
| Settings | Toggle the window, adjust scale, unlock, drag, relock and `/reload`. | Preferences and manual position persist. |
| Layout | Test Modern and Classic Edit Mode presets, a pet and a party. | Python UI avoids occupied frames where space permits. Blizzard layouts remain unchanged. |
| Combat | Enter combat and request multiple settings changes where the client permits. | Latest requested state applies after combat without blocked operations. |
| Combat reload | Reload during a controlled combat situation where permitted. | One initialization, followed by safe application of pending effects. |
| Stat priorities | Exercise leveling, missing guidance, level-60 preview and available variants. | Correct labels, attribution, caps, ties and independent saved choices. |
| QA matrix | Install the separate QA copy and execute its documented all-spec test. | All 27 identities and all nine DEFAULT cases dispatch correctly to the observer and window. |
| Compatibility | Re-enable usual addons and repeat login, layout and specialization checks. | No errors attributable to Python UI or unexpected changes to unrelated frames. |

Any test requiring unavailable characters, talent resets or particular client conditions will remain explicitly marked untested until completed.

WS3 retains responsibility for the final 27-artwork integration test after all three branches merge.

### 10.4 Definition of done

- [ ] All 27 specialization mappings pass automated detection tests.
- [ ] Zero points, ties, hybrid builds, respec and dual-spec switching behave as agreed.
- [ ] Every registered component receives the effective theme without requiring a UI reload.
- [ ] The standalone spec window works independently of WS2 and WS3 implementations.
- [ ] Neutral rendering uses only game-shipped textures.
- [ ] Settings persist independently by character and dual-spec slot as specified.
- [ ] Combat changes are safely consolidated.
- [ ] Every specialization has a reviewed stat-priority catalog entry or explicit unavailable result.
- [ ] Every published priority has source, date and version evidence.
- [ ] Automated checks pass locally and through GitHub Actions.
- [ ] GladeUI analysis and technical research are documented with file and line citations.
- [ ] No GladeUI code, artwork or other workstream files are committed.
- [ ] One regular PR is opened from `ws1-core` into `main`.
- [ ] Remaining in-game validation is clearly identified in the PR.

## 11. Design decisions and rejected alternatives

| Chosen approach | Rejected alternative | Reason |
|---|---|---|
| Trait group investment | Retail specialization IDs alone | Forever exposes a class-level specialization identity. |
| Unique highest positive tree | Strict-majority requirement | Legitimate hybrid builds can have a clear leading tree below 50%. |
| DEFAULT on ties | Arbitrary group-ID ordering | Numerical IDs have no player-intent meaning. |
| Same-class manual override | Independent cross-class cosmetic selection | Keeps art and stat recommendations consistent. |
| Slot-specific preferences | One override for both talent builds | Dual-spec users need independent choices. |
| Dynamic theme application | Reload-based switching | Automatic switching must preserve the running interface. |
| Native Settings | Separate custom settings application | Reduces UI complexity and integrates with the client. |
| Independent movable window | Moving Blizzard's protected player frame | Preserves player layouts and avoids secure-frame interference. |
| Explicit role and gear selections | Guessing from form, equipment or talent heuristics | Prevents incorrect contextual recommendations. |
| Source-backed priorities | Converting arbitrary numerical weights into rankings | Preserves the integrity of the supplied guidance. |
| Event-driven refresh | Permanent polling | Reduces idle processing and unnecessary allocations. |

## 12. Critique and revisions

Three review passes were completed during planning, including independent subagent reviews against the matching Blizzard source.

### First pass — API correctness

Identified and corrected:

- Class-level specialization IDs cannot distinguish the three talent trees.
- The active talent configuration may differ temporarily from the selected dual-spec slot.
- Uncommitted talent changes must not change the active identity.
- Missing currency rows can legitimately represent zero investment.
- Empty builds must not be rejected by an inappropriate configuration-population check.
- Manual overrides must remain usable when talent data is temporarily unavailable.

### Second pass — Integration and combat

Identified and corrected:

- Two specializations can share the same fallback theme object and still require separate component refreshes.
- A combat reload must initialize state without modifying protected frames.
- Several pending setting changes must survive consolidation together.
- Stale queue entries must not override newer immediately executed requests.
- Native Settings proxy types must agree with saved values and defaults.
- A dual-spec change can require settings refresh even when the displayed specialization is unchanged.

### Third pass — Layout, data and complexity

Identified and corrected:

- Moving below the player frame can overlap the party area. Automatic placement now checks group frames.
- Frame geometry and visibility can themselves be restricted or unavailable.
- The neutral minimap texture requires separate fitting from WS3 artwork.
- Source-labeled numeric weights do not always represent explicit priorities.
- Leveling and endgame recommendations require separate treatment.
- The standalone client test must remain independent of successful stub-assisted testing.

The final review found no further significant design changes or confirmed shared-contract violations.

## 13. Remaining risks and delivery

| Risk | Mitigation |
|---|---|
| Bare TOC references missing sibling XML files | Test the raw standalone copy separately. If the client prevents loading, stop and provide exact proposed replacement contract text before changing anything. |
| Runtime behavior differs from available Blizzard source | Provide diagnostics and explicit client validation steps. |
| Future builds alter group IDs | Validate tree and skill-line associations, fall back safely and document the new evidence before updating mappings. |
| Neutral artwork geometry differs from custom art | Coordinate the confirmed neutral convention with WS2 and test the resulting ring and button fitting. |
| Incomplete leveling research | Display unavailable guidance and offer an explicitly labeled endgame preview. |
| Branch integration timing | Rebase on the latest `main` before submitting and before merge as necessary. |

After approval, I will save this plan and the research documentation, implement WS1, review each subagent's changes, run the automated suite and prepare the two isolated test copies.

The planned pull request title is **`feat(core): add Forever specialization detection, theme engine and stat window`**.

The PR will document implementation details, automated results, client checks still awaiting your validation and the integration expectations for WS2 and WS3. It will remain unmerged.

**Planning is complete. Implementation is awaiting your approval.**
