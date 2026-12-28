# Python UI, Workstream 2: action bar and minimap skins

## Context
Python UI gives each of the 27 class/spec combinations its own visual identity. Workstream 2 (WS2) owns `PythonUI/Skins/`: the two components that put a theme on Blizzard's action bars and minimap. Glade UI, the inspiration, is too quiet, has no spec detection and reloads the UI for each theme change. WS2 must restyle every button state and the minimap live, without blocked actions or Lua errors in combat.

All work happens in the worktree `/home/laymer/Devel/repos/python-ui-ws2` (branch `ws2-skins`), never in `python-ui` or the other worktrees.

## Contract changes you approved (pass to all three agents)
1. Theme table: `barPlate, minimapRing, minimapOrnament, windowPanel, windowHeader, endCap,`
   Art format, new line:
   > - endCap: 256x256, the left end cap; the skin mirrors it for the right side. Shown at 154x154, bottom-aligned on Blizzard's end cap frame. Keep the main shape in the lower 158 px. The right 50 px overlap the bar, so keep nothing essential there.
2. Shared Lua interface, replacing "The core calls OnInitialize once at login, then ApplyTheme at login and on every theme change.":
   > The core calls OnInitialize once at login, then SetScale(db.scale), SetEnabled(db.enabled) and ApplyTheme, in that order. It calls ApplyTheme again on every theme change, and after the settings page has written a changed option to the component's db. Changes to enabled and scale are written to db first, then passed to SetEnabled or SetScale. The core calls ApplyTheme even while a component is disabled; the component then only stores the theme.

**Notes for WS3 (from your [SHARED] answers)**
- Textures are painted in final colors. I use `theme.colors` only for text, plain fills and state overlays.
- `button*`: keep the outer 6 px of the canvas soft or transparent, because neighbours overlap there.
- `buttonHover` must also read well desaturated and tinted with `accent`: that is the active state.
- `buttonGlow` pulses at up to 115% size. `minimapRing` may use the full canvas.

**Notes for WS1:** `scale` means art strength on the bars, and map plus ring size on the minimap. My options use only `toggle`, because the contract does not define the format of `values` for `select`.

## Findings
Verified against Blizzard's UI source for the installed build, 1.60.1.71619 (`Gethe/wow-ui-source`, branch `forever`, commit `2b3f09328`).

| Reported fact | Status |
|---|---|
| Interface 16001, `_forever_/Interface/AddOns` | Confirmed (local install, wiki) |
| TOC suffix | `_Camelot`; `_Forever` is an accepted alias (wiki) |
| Retail-style API | Confirmed. The "Camelot" game type sits on the Mainline code |
| `WOW_PROJECT_ID` 18 | Confirmed (wiki). Not needed by WS2 |
| Secret values | Confirmed for cooldowns, charges and counts. `IsUsableAction`, `IsActionInRange`, `HasAction`, `GetActionTexture` carry no secret flag |
| Protected frames in combat | Confirmed: Show, Hide, SetParent, SetScale, SetFrameLevel and SetFrameStrata are marked protected |
| Early paging and secure snippet problems | Untested. WS2 uses no secure snippets |

What shapes the design:
- **Bars:** `MainActionBar`, `MultiBarBottomLeft`, `MultiBarBottomRight`, `MultiBarLeft`, `MultiBarRight`, `MultiBar5`-`7`, `PetActionBar`, `StanceBar` and `PossessActionBar` all expose `actionButtons`. Separate cases: `OverrideActionBarButton1`-`6`, `MultiCastActionBarFrame` (totems), `SpellFlyout`.
- **No extra action button or zone ability** exists in Forever (`ExtraActionBarOverrides.lua`; the ZoneAbility TOC is Mainline only).
- **Paging changes `button.action`, not the frames,** so skins survive form and stealth changes.
- **Layout taint:** bars and `MinimapCluster` are `ResizeLayoutFrame`s that read `ignoreInLayout` from every direct child and region. Anything of ours there would change their size or taint the layout code.
- **Blizzard resets some art:** `UpdateButtonArt` re-sets the normal and pushed atlases, `UpdateFlash` sets the checked texture's alpha, and `UpdateHotkeys` re-anchors the keybind.
- **Minimap:** a 198-wide map in `MinimapContainer`, which Edit Mode scales. Nothing in Blizzard's code re-anchors `Minimap` inside the container, so it can be shifted safely.
- **Your setup:** 2560x1440, UI scale 1. Leatrix Plus is on, but its minimap module is off.

### Glade UI 0.3.0 (Imatree1992, twitch.tv/imatree1992)
No licence is stated in its files and none was found online, so no code or art is copied. The full version goes to `docs/research/ws2-glade-ui.md`.

| Finding | Source | Python UI |
|---|---|---|
| "Automatic" means class only; every theme change calls `ReloadUI()` | `ClassTheme.lua:81,132,148` | Avoid: live switching |
| One static border per button; no hover, pressed, active, proc, range or empty state | `AbilityBorders.lua:28-31` | Improve: all states |
| Pet buttons get no border | `AbilityBorders.lua:39-49` | Improve: every bar |
| Border band about 2.2 UI units in 9 of 10 themes measured (Druid 3.3), mean brightness 0.40-0.64 | Measured from the TGAs | Improve: about 8 units |
| Blizzard's normal border and minimap frame are not hidden, so two styles mix | `AbilityBorders.lua`, `GladeUI.lua` | Improve: hide and restore |
| Class and spec branches throughout the layout code | `ActionBar.lua:8-39`, `GladeUI.lua:14-40` | Avoid: theme data only |
| Bar art is separate, non-secure frames under UIParent, laid out from button positions | `ActionBar.lua:99-134,207-241` | Keep the principle, with simpler anchoring |
| Layout skipped in combat, then queued at `PLAYER_REGEN_ENABLED` | `ActionBar.lua:354,1665,1698` | Keep, through `ns:RunOutOfCombat` |
| Bar art hides and lays out again up to 0.15 s after changes, never in combat | `ActionBar.lua:1674-1679` | Improve: art follows the bar by itself |
| Minimap art refits on size, scale and Edit Mode events | `GladeUI.lua:224-248` | Keep |
| Minimap ring drawn one strata below the map | `GladeUI.lua:50-73` | Improve: ring above the map edge |
| Errors swallowed by `pcall` | throughout | Avoid: guards for known cases only |

## Decisions
| Decision | Rejected alternatives |
|---|---|
| Skin Blizzard's frames | Replacing them: needs own secure paging, visibility and keybinds, with much more combat risk and no visual gain |
| Adaptive button size: canvas = button + padding + about 5, icon = canvas x 88/128 | Full-size icons (18 overlap); no overlap (icons of 32) |
| Shift the map inward only as far as the ring overflows the screen | Shrinking the map; leaving the ring cut off |
| Let the game engine switch hover, pressed and active by retexturing Blizzard's own state textures | Own overlays driven by scripts: more code and more combat paths |
| Themed end caps on Blizzard's cap frames, so Edit Mode position and hiding still work | Own frames beside the bar: in Forever the right cap belongs to the bags bar |
| Step aside per component when another addon owns the area, with a "force" option | Skinning Bartender4 or Dominos buttons |
| Gamepad bars out of scope until 0.5.0, see [the notes](/docs/research/ws2-controller.md) | Skinning a second, differently shaped bar system |

## File tree
```
PythonUI/Skins/
  Skins.xml            loads the files below, in this order
  Util.lua             ns.Skin: restore registry, secret-safe helpers, hooks, conflict check
  Buttons.lua          skins one button: art, states, proc glow, text
  ActionBars.lua       component "actionBars": bar list, plates, end caps, dividers
  Minimap.lua          component "minimap": ring, ornament, fit, header, dial, zoom
  MinimapButtons.lua   addon buttons (LibDBIcon)
docs/research/ws2-glade-ui.md
docs/research/ws2-blizzard-frames.md
docs/plans/ws2.md
```
Outside the repository: `~/Devel/python-ui-ws2-dev/` (stub core, two test themes, offline tests, sync script).

## Component definitions
Rules for both:
- No class or spec names in the code. `classToken` and `specKey` are ignored.
- Never write fields onto Blizzard frames; state lives in weak side tables.
- Record each original value once, before the first change, and restore from that record on disable.
- `ApplyTheme` may run in combat: it only swaps textures and colors. Geometry goes through `ns:RunOutOfCombat("actionBars.layout" / "minimap.layout", fn)`.
- Hooks are post-hooks (`hooksecurefunc`), installed once, and do nothing while the component is off.

### actionBars
- `defaults = { enabled = true, scale = 1, glow = true, rangeTint = true, platesMainOnly = false, endCaps = true, macroNames = false, force = false }`
- `options`: toggles for every key except `enabled` and `scale`, which the core provides.
- `SetScale(s)`: clamped to 0.85-1.25. Multiplies the art canvas, plate margin and end caps. Button frames and click areas never change.

| State | How it is shown |
|---|---|
| Normal | Own `buttonBackdrop` (below the icon) and `buttonBorder` (above); Blizzard's normal, slot art and slot background set to alpha 0 |
| Hover, pressed | Blizzard's `HighlightTexture` and `PushedTexture` retextured and resized; reapplied after `UpdateButtonArt` |
| Active | `CheckedTexture` = `buttonHover`, desaturated, tinted `accent`, additive |
| Proc | Hook `ActionButtonSpellAlertManager` ShowAlert/HideAlert: Blizzard's alert frame to alpha 0, own `buttonGlow` with burst, then pulse. The Assisted Combat alert stays Blizzard's |
| Cooldown, charges | Blizzard's frames, re-inset to fill the square icon. Values are never read |
| Out of range | Red overlay above the icon, from `ActionButton_UpdateRangeIndicator`; rechecked after `Update` so paging leaves no stale red |
| No mana, unusable | Blizzard's blue and grey icon colors, untouched |
| Empty | Border at 45%, set after `Update` when the icon is hidden |
| Equipped | Blizzard's green `Border`, retextured with `buttonBorder` |

- **Icon:** round mask removed, icon inset to the opening. Cast, autocast and assisted-combat overlays scale to match.
- **Text:** same fonts with a thicker outline, moved inside the icon; reapplied after `UpdateHotkeys`. Macro names use alpha 0 unless enabled.
- **Plates:** one non-secure frame per bar, parented to that bar's first button container and anchored to the bar. It follows visibility, fading and Edit Mode size without code. `barPlate` uses `SetTextureSliceMargins(32,32,32,32)` at half scale so 30-high bars also work. Hidden when no button is shown.
- **Main bar:** `BorderArt`, dividers and Blizzard's cap textures at alpha 0; `endCap` drawn on the cap frames, mirrored on the right. If a theme has no `endCap`, caps are hidden.
- **Totem bar, flyouts, override bar:** themed buttons. Only the totem bar also gets a plate.

### minimap
- `defaults = { enabled = true, scale = 1, ornament = true, fadeAddonButtons = true, force = false }`; toggles for the last three.
- **Ring and ornament:** one frame parented to `Minimap`, size = map width x 512/368 (about 275), above the map edge and below the header.
- **Fit:** compute the ring's screen rectangle and shift `Minimap` inside its container by the overflow on any edge. Runs at login, on `EditMode.Exit`, `Minimap.OnScaleUpdated`, `UI_SCALE_CHANGED` and `DISPLAY_SIZE_CHANGED`.
- `SetScale(s)`: clamped to 0.8-1.4, applied to `Minimap`, then refit.
- **Blizzard frame:** compass art at alpha 0. With a rotating minimap, the north pointer stays visible above the ring.
- **Header:** dark plaque in theme colors behind zone text and clock. PvP colors of the zone text are kept. Calendar, tracking, mail and the addon counter get small themed rims and keep their positions.
- **Day/night dial:** moved onto the ring band, reapplied after Blizzard's `SetEditModeScale`.
- **Zoom:** Blizzard's buttons, tinted and moved to the inner ring edge. **Markers** are untouched; Edit Mode's icon scale still applies.
- **Addon buttons:** through `LibStub("LibDBIcon-1.0", true)` if present: `SetButtonRadius` to the ring edge and `ShowOnEnter`. New buttons are caught by `LibDBIcon_IconCreated`. Previous values are restored.

### Conflicts
Checked at login with `C_AddOns.IsAddOnLoaded`. Bars: Bartender4, Dominos, ElvUI, Masque, GladeUI. Minimap: ElvUI, SexyMap, GladeUI, and Leatrix Plus only when `LeaPlusDB.MinimapModder == "On"`. The affected component stays off and prints one chat message, unless `force` is set.

## Implementation steps
1. In `python-ui-ws2`: save this plan to `docs/plans/ws2.md` and the two research notes; commit.
2. Dev kit outside the repository:
   - stub core that follows the contract, with `/pydev theme`, `/pydev off`, `/pydev scale`
   - two contrasting test themes from textures that ship with the game
   - generated calibration textures in the exact contract sizes, because game textures cannot prove the fit
   - sync script that writes only to `Interface/AddOns/PythonUI_WS2Dev`
3. `Util.lua` and `Skins.xml`, written by me first because both components use them.
4. Two subagents in parallel, with no shared files:
   - A: `Buttons.lua`, `ActionBars.lua`
   - B: `Minimap.lua`, `MinimapButtons.lua`
5. I review both against the Blizzard source, the contract and the rules above, then run the offline tests.
6. In-game rounds with you; fix and repeat.
7. Rebase on `main`, push, open one pull request. I do not merge it.

## Verification
**Offline (me).** No Lua is installed here, so I use a Python virtual environment in the dev folder with `lupa` (Lua 5.1).
- Every file parses, and no globals leak.
- A mock-frame test applies theme A, then B, then disables: every recorded property returns to its original value.
- The mock raises an error if a protected method is called on a Blizzard frame during simulated combat.
- A search confirms there are no class or spec names in `Skins/`.

**In-game (you, about one session per class).** First: `/console scriptErrors 1`, `/console taintLog 2`, `/reload`. I read `Logs/taint.log` afterwards.

| # | Steps | Expected |
|---|---|---|
| 1 | `/pydev theme` several times, in and out of combat | Bars and minimap change at once, no reload |
| 2 | Hover, click, toggle auto-attack, lose range, run out of mana, trigger a proc, drag a spell to an empty slot | Each state looks different |
| 3 | Warrior: change stance in combat on a dummy | Main bar pages, no errors |
| 4 | Rogue: Stealth in and out; or druid: every form, in combat | Same, no stale red or glow |
| 5 | Hunter or warlock: call, dismiss and lose the pet in combat | Pet bar and plate appear and disappear together |
| 6 | Shaman: totem bar and its flyout in combat | Buttons work and are themed |
| 7 | Edit Mode: icon size, padding, rows, vertical bar, hide bar art, minimap size, header underneath, rotate minimap | Art refits after closing Edit Mode |
| 8 | UI scale 0.65 and 1; windowed 1920x1080 | Ring fully on screen |
| 9 | `/pydev off`, then on | Blizzard's look returns completely |
| 10 | Enable Glade UI | Both components step aside with a message |

## Acceptance criteria
- Switching themes restyles all states and the minimap without `/reload`.
- No Lua errors, "action blocked" messages or PythonUI entries that block actions in the taint log for tests 1-7.
- The ring is fully on screen at default Edit Mode placement; map markers, icons, cooldowns, charges and keybinds are readable.
- Disabling restores Blizzard's look without `/reload`.
- Only `PythonUI/Skins/`, `docs/research/ws2-*.md` and `docs/plans/ws2.md` are changed. The stub is not committed.

## Risks and open points
- **Taint is proven only in-game.** Fallback if a per-button hook causes it: replace that hook with an event.
- **North pointer:** the engine rotates `MinimapCompassTexture`; whether alpha changes interact with that is untested.
- **Ring over buffs:** at default placement the ring overlaps the first buff column by about 20. Move the buffs in Edit Mode if it bothers you.
- **Smaller icons:** about 36 instead of 45. More Edit Mode padding makes them grow.
- **Vehicle and possess bars** may be hard to reach in Forever. If you cannot trigger them, the pull request lists them as untested.
- **Final art:** real fit can be judged only once WS3's textures exist.

## What the critique changed
1. Plates were children of the bar. That would have tainted Blizzard's layout code, so they moved to the first button container.
2. Active state relied on alpha, which `UpdateFlash` overwrites; it now uses texture and tint.
3. Range tint could stay red after paging; it is now rechecked on every button update.
4. 32 px plate margins do not fit 30-high bars at full scale; plates now render at half scale.
5. End caps were placed at the main bar's right edge; they now use Blizzard's cap frames.
6. `select` options were dropped because the contract does not define `values`.
7. Extra action button support was removed, since the client has none.
8. Calibration textures were added, because game textures cannot verify the contract sizes.
