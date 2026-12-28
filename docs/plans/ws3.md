# Workstream 3 plan: 27 visual identities and their art

## Context

Python UI must make each of the 27 class/spec combinations recognizable at a glance, without text. Workstream 3 supplies the theme tables and every texture. Workstreams 1 and 2 use them only through the shared contract. Work happens in `/home/laymer/Devel/repos/python-ui-ws3` (branch `ws3-themes`, already created, clean).

**Correction to the brief:** the installed Glade UI (0.3.0-rc.1) does have separate art for all 27 specs. What it lacks is automatic spec switching, live switching and strong differences between button borders. Python UI should compete on those three points.

## Your decisions

| # | Topic | Decision | Rejected |
|---|---|---|---|
| 1, 5 | Art source | Code only: ornate layered relief, original shapes, painterly finish. Expect carved and enameled, not hand-painted | AI finish, CC0 photo textures, supplied images |
| 2 | Style | Ornate painted look, as far as code can carry it | Bold relief, clean graphic |
| 3 | Spec contrast | Strong family: shared class base material and construction | Shape first, fully independent |
| 4 | Button layers **[SHARED]** | Full-color textures, never tinted, drawn as overlays | Swapped, grayscale |
| 6 | Feral **[SHARED]** | One theme with cat and bear | Cat only, 28th theme |
| 7 | DEFAULT | Own plain art per class | Recolors, reuse of a spec |
| 8 | Header **[SHARED]** | Always scaled at 8:1 | Stretched middle |
| 9 | Minimap | Bold broken outline, one large emblem | Round, slim |
| 10 | Color | Spec colors lead, class color is a small accent | Class leads, free |
| 11 | Screen | 1920x1080 | |
| 13 | Button fit **[SHARED]** | Solid rim within 8 px of the icon; outer 12 px only corner ornament and glow | Shrunken icons, forced spacing |
| 14 | Limits | Still textures **[SHARED]**; under 64 MB in total; skulls, bones and blood-red enamel allowed | |

The brief also asks for different border shape, ornament, material, texture and glow per spec. With "strong family", the class base material appears in every spec as the secondary material, and each spec adds its own lead material.

### Text to pass to the other two agents
The contract itself does not change. These points fill gaps in it:
1. Theme textures are full color. Do not tint them.
2. Button layers, bottom to top: buttonBackdrop, icon, buttonBorder, buttonPressed (normal blending), buttonHover and buttonGlow (additive blending). The normal border stays visible in every state.
3. The 88 px opening matches the visible icon. Icons keep their size. The solid rim ends 8 px outside the icon; only corner ornament and glow reach further. Widen button spacing where that is safe.
4. windowHeader always keeps its 8:1 shape. An emblem fills the left 64 px. Put the title between x = 80 and x = 432 of 512.
5. All textures are still images. Workstream 2 animates the glow in code.
6. FERAL is one theme for cat and bear.
7. Nine-slice margins use the default Stretched mode, so barPlate and windowPanel carry ornament only in their corners.

## Findings

### Glade UI (full notes go to `docs/research/ws3-glade-ui.md`)
Version: 0.3.0 in the .toc, 0.3.0-rc.1 in `README.txt`. Author Imatree1992, twitch.tv/imatree1992. **No licence found** in its files or in one web search, so no code or art will be copied.

| Finding | Evidence | Python UI |
|---|---|---|
| 37 theme entries, including all 27 specs plus Bear | `ClassTheme.lua:20-62` | Improve |
| Auto mode uses the class only | `ClassTheme.lua:81` | Avoid |
| Every theme change reloads the UI | `ClassTheme.lua:64, 148` | Avoid: plain data and live switching |
| Predictable names: folder + fixed file name | `ClassTheme.lua:120-123` | Keep |
| One border texture per theme; no hover, press or glow art in that module | `AbilityBorders.lua:8, 28-31` | Improve: five button layers |
| All three specs share an identical border outline in 6 of 9 classes; Druid, Rogue and Warlock differ partly | Alpha comparison at 128x128 | Avoid |
| Minimap frames vary more, but Demonology/Destruction overlap 97% and Discipline/Shadow 94% | Same comparison | Improve |
| Openings differ per theme, so code holds measured offsets for each | `GladeUI.lua:18-40` | Avoid: one fixed, validated opening |
| 368 MB; 1024x1024 minimap frames; some files stored uncompressed at 4 MB | File inventory | Avoid |
| Visual language: gold filigree, wings, gems, flowers, candles, dense small detail | `Textures/Priest/MinimapFrame_preview.png` | Keep the richness, use larger forms |

I have viewed only that one image so far. A visual review of all 27 needs temporary PNG conversions, which plan mode does not allow, so it is step 1.

### Technical facts

| Fact | Status |
|---|---|
| Folder `_forever_/Interface/AddOns` | Confirmed locally |
| Interface 16001 | Confirmed by the installed addons; client build 1.60.1.71619 |
| TGA, 32-bit, power-of-two, RLE compression | Documented on the wiki for Forever, and Glade UI ships 789 such files. Not tested in game by us |
| `SetTextureSliceMargins` | Documented for Forever and used by the installed NodeSight. Not tested by us |
| Smooth downscaling of addon TGAs (mipmaps) | **Untested.** Art is designed to survive without it |
| Spec detection, secret values, protected frames | Not relevant to theme data; Workstreams 1 and 2 verify them |

### Tools
numpy, scipy, Pillow and lupa (which embeds Lua) have packages for this machine's Python 3.14. `ensurepip` is missing, so the environment is made with `python3 -m venv --without-pip` and filled with the system pip. No system packages are needed.

- **I can generate:** every texture, the theme files, validation reports and preview sheets.
- **Needs an image tool:** nothing, given the code-only decision.
- **Needs you:** judging the preview sheets and running the in-game tests.

## Art direction

### Shared rules
- Light comes from the upper left on every texture. Dark outer contour, bright upper edge, soft contact shadow.
- Three detail sizes: silhouette, ornament, surface. At 1080p the first two must survive; surface detail may fade.
- Minimum stroke: 6 px on button art, 5 px on ring art.
- Rings: solid band from radius 184 to about 208, then free silhouette out to the edge. Nothing enters the 368 px opening.
- `minimapRing` holds the band and large silhouette. `minimapOrnament` holds the emblem and front details, so it can sit above the ring.
- Class color covers roughly 5% of the art, always on the class motif.
- Window centers stay dark and calm so text is readable.

### The 27 directions
Each row gives the lead material and colors, the edge and button corners, the minimap silhouette, and the glow. Bar plate, window panel and header repeat the same edge, corner and material; the header's left emblem is a small version of the minimap emblem.

**Warrior** - base: hammered dark iron, square bolts. Accent: tan.

| Spec | Material and colors | Edge and corners | Minimap silhouette | Glow |
|---|---|---|---|---|
| Arms: disciplined, veteran | Polished steel, tan leather, ivory | Long straight bevels, cut corners with blade tips | One greatsword behind the ring, hilt lower left, tip upper right | Ivory glint |
| Fury: violent, unstable | Blood-red enamel over blackened iron | Notched, torn metal; hooked corner spikes | Two axes with crescent heads facing out, broken chains below | Ember red |
| Protection: immovable | Bronze and slate | Thick stepped plates, domed studs | Battlements over the top half, tower shield at the bottom | Pale bronze |

**Paladin** - base: white enamel plate with gold trim, wax seals. Accent: pink.

| Spec | Material and colors | Edge and corners | Minimap silhouette | Glow |
|---|---|---|---|---|
| Holy: serene | Ivory and soft gold | Rounded beading, small arches | Sunburst of uneven rays over the top, chalice below | Warm rose-gold |
| Protection: sanctified fortress | Royal blue enamel and gold | Buttress steps, pointed-arch corners | Two cathedral spires left and right, kite shield below | Clear white-blue |
| Retribution: judgment | Crimson and dark gold | Sharp angular facets, wedge corners | One upright warhammer at the top, torn banners at the lower sides | White-hot gold |

**Hunter** - base: stitched leather on wood, fletching. Accent: green.

| Spec | Material and colors | Edge and corners | Minimap silhouette | Glow |
|---|---|---|---|---|
| Beast Mastery: primal bond | Tawny fur, bone, amber | Uneven fur edge, claw corners | Wolf head at the top with raised ears, large paws at the lower sides | Amber |
| Marksmanship: precise | Polished yew, brushed silver, sky blue | Thin, straight, engraved; arrowhead corners | Longbow along the left, upright arrow on the right | Cool white |
| Survival: rugged, cunning | Moss, rope, dull iron | Rope-wrapped edge, knotted corners | Open steel trap: teeth around the lower half, stakes and feathers above | Trap orange |

**Rogue** - base: worn leather and dark steel, small daggers. Accent: yellow.

| Spec | Material and colors | Edge and corners | Minimap silhouette | Glow |
|---|---|---|---|---|
| Assassination: patient, toxic | Verdigris, black leather, bone | Barbed hooks, dripping corners | Spider at the top, eight long legs gripping the ring, venom vial below | Venom green |
| Combat: swashbuckling | Worn steel, brass, deep red | Riveted hard edges, brass corner caps | Heavy brass ring, crossed cutlasses with hilts at the bottom | Warm brass |
| Subtlety: hidden, quiet | Near-black, violet, cold silver | Thin blade edge, corners fading to smoke | Crescent, thick on the left, dissolving into smoke at the upper right | Violet |

**Priest** - base: carved alabaster and cloth ribbon, candles. Accent: white.

| Spec | Material and colors | Edge and corners | Minimap silhouette | Glow |
|---|---|---|---|---|
| Discipline: ordered | Alabaster, antique gold, ice-blue glass | Straight faceted panes, hexagonal corners | Hexagon of overlapping glass shields, open book below | Ice blue |
| Holy: merciful | Warm white and sunlit gold | Soft feathered edge, small halo corners | Two large raised wings, halo at the top | Honey gold |
| Shadow: maddening | Void purple, pewter, cracked stone | Fractured edge, curling corners | Irregular tentacles, one open eye below | Magenta |

**Shaman** - base: carved wood and stone, beads, zigzag carving. Accent: blue.

| Spec | Material and colors | Edge and corners | Minimap silhouette | Glow |
|---|---|---|---|---|
| Elemental: raw storm | Basalt, copper, lava cracks | Broken rock, lightning corners | Floating rock shards with forked lightning between them | Electric white-blue |
| Enhancement: warlike spirits | Bronze, ochre hide, teal | Bound hide edge, tusk corners | Two carved totems with faces and side wings, wind swirls | Storm teal |
| Restoration: tidal calm | Driftwood, turquoise, pearl | Flowing wave edge, shell corners | One curling wave rising from lower left to upper right | Soft aqua |

**Mage** - base: dark blue lacquer with silver inlay, rune discs. Accent: light blue.

| Spec | Material and colors | Edge and corners | Minimap silhouette | Glow |
|---|---|---|---|---|
| Arcane: cosmic order | Violet lacquer, pale gold | Fine concentric lines, gem corners | Astrolabe: tilted orbit rings with gem planets | Pink-violet |
| Fire: hungry | Charred metal and molten gold | Flame-tongue edge, ember corners | Crown of flames around the upper three quarters, phoenix head on top | Bright orange |
| Frost: sharp, still | Pale ice, white, navy | Faceted crystal, shard corners | Six ice spires arranged like a snowflake | Pale cyan |

**Warlock** - base: black iron, bone and parchment, chain links. Accent: periwinkle.

| Spec | Material and colors | Edge and corners | Minimap silhouette | Glow |
|---|---|---|---|---|
| Affliction: slow decay | Withered wood, gray-green, sickly violet | Thorny edge, shackle corners | Dead vines massed at the lower left, hanging soul lantern on the right | Sickly violet |
| Demonology: dominion | Dark bone and obsidian | Ridged horn edge, talon corners | Two huge horns sweeping out from the top, horned skull below | Fel green |
| Destruction: cataclysm | Cracked obsidian and hot brass | Heavy broken slabs, molten seams | Infernal meteor at the upper right, debris trail to the lower left | Deep red-orange |

**Druid** - base: living wood, leaves. Accent: orange.

| Spec | Material and colors | Edge and corners | Minimap silhouette | Glow |
|---|---|---|---|---|
| Balance: eclipse | Midnight blue, silver, sun gold | Smooth arcs, star corners | Moon on the left, sun on the right, antler branches on top | Moon white |
| Feral: predatory | Dark hide, bone, amber | Torn hide, fang corners | Cat head on the left, bear head on the right, claw marks below | Blood orange |
| Restoration: growth | Green bark, moss, pink blossom | Woven vines, leaf corners | Leaf canopy on top, spreading roots below, flowers | Spring green |

**DEFAULT (nine themes):** the class base material with a plain edge, one small class motif, a nearly round ring without a large emblem, and a soft class-colored glow.

## File tree

```
PythonUI/Themes/Themes.xml                 lists the nine Lua files
PythonUI/Themes/{Warrior,...,Druid}.lua    generated: 4 Register calls each
PythonUI/Media/<Class>/<Spec>/<Key>.tga    10 files x 36 themes = 360
tools/art/README.md, requirements.txt, .gitignore, PROVENANCE.md
tools/art/pyart/      shapes, relief lighting, materials, motifs, TGA writer
tools/art/themes/     one recipe file per class: colors, materials, shapes
tools/art/build.py    render, name, write TGA and Lua
tools/art/validate.py all checks below
tools/art/preview.py  preview sheets
tools/art/preview/    final sheets (PNG)
docs/plans/ws3.md, docs/research/ws3-glade-ui.md, docs/research/ws3-textures.md
```

## Components

- **Renderer (`pyart/`).** Curves are drawn at 4x size, turned into distance fields and beveled height maps, then lit. Materials (iron, brass, enamel, wood, stone, bone, crystal, cloth, hide, smoke) add color variation, wear and brush-like strokes. Fixed random seeds make every build identical.
- **Motif library.** Shared shapes such as blade, feather, leaf, horn, skull, flame, crystal, chain and rune. Class recipes may add private shapes.
- **Recipes (`themes/<class>.py`).** The only place a theme is defined. They produce both textures and Lua, so colors cannot drift apart.
- **TGA writer.** 32-bit, RLE, bottom-left origin as in Glade UI's files. Edge colors extend slightly into transparent pixels to prevent dark fringes.
- **Theme Lua.** Plain `ns.Themes:Register(classToken, specKey, {...})` calls with literal values and full paths. No events, frames or extra shared names.

## Steps

1. Save this plan and the research notes. Convert Glade UI's textures to PNG in the scratchpad only, review all 27 and finish the analysis.
2. Build the environment, renderer, TGA writer, validator and preview tool, with tests.
3. Fix the shared style rules and motif library in code.
4. **Checkpoint A, all 27 together:** gray silhouettes of ring and button border. You confirm they differ before detail work starts.
5. Produce full art for all 36 themes (subagents, below).
6. Review all 27 side by side, fix look-alikes, then run every check.
7. **Checkpoint B:** preview sheets with and without labels. You judge recognizability; I revise.
8. Commit final art once, so rejected versions do not bloat the repository. Open one pull request from `ws3-themes`.
9. After Workstreams 1 and 2 merge: rebase and run the integration test of all 36 themes. You merge.

### Subagents
Nine, one per class, starting only after step 3, in groups of three. Each edits only `tools/art/themes/<class>.py` and renders to its own scratch folder. The shared renderer stays with me; agents request changes instead of editing it. I review every result and do the cross-class pass myself.

## Acceptance criteria

| Check | Pass condition |
|---|---|
| Registration | 36 themes register in Lua 5.1 with a stub; all fields filled; colors between 0 and 1; no unknown keys |
| Files | All 360 exist with exact path case; no unreferenced files |
| Format | 32-bit TGA, contract size, readable by a second decoder (Pillow) |
| Openings | Alpha is 0 in the 88x88 square of buttonBorder and in the 368 px circle of ring and ornament |
| Button fit | Solid rim ends 8 px outside the icon; edge middles are clear beyond that, glow layers excepted |
| Nine-slice | No ornament crosses a margin; checked by rendering at several sizes, including vertical bars |
| Text contrast | `text` color at least 4.5:1 against the lightest part of the window center and header title zone |
| Shape difference | Ring area outside radius 208 overlaps at most 55% between any two specs; button outlines at most 85% |
| Color blindness | Simulated red-, green- and blue-weak views plus grayscale stay distinguishable on the sheet |
| Small size | Sheet at real 1080p pixel size, at UI scale 0.64, 0.8 and 1.0, with simple downscaling |
| Size | Under 64 MB; each theme reported separately |
| Recognition | You tell the specs apart with labels hidden |

The two overlap limits are my starting values. If one proves impractical, I will report the measured number rather than quietly loosen it.

## In-game tests (you run these)
I will supply a small local test addon, not committed, that shows any theme without the other workstreams.
1. Copy the two folders I name into `_forever_/Interface/AddOns/` and restart the game fully, since new files are not picked up by a reload.
2. Type `/pytheme` and step through all 36 themes. Report green or missing textures.
3. Look at button edges for shimmer or jagged lines, and at stretched panels for distorted corners.
4. View over snow, a dark cave and grass, at your normal UI scale.
5. After all merges: change spec on a real character out of combat and check that bars, minimap and window all switch without a reload.

## Risks and open points
- **Ornate look from code (highest risk).** Animal heads, wings and the phoenix are the hardest shapes. Checkpoint A shows them early. If they disappoint, the fallbacks are simpler emblems or reopening the AI-finish option with you.
- **Strong family against instant recognition.** Shape limits apply inside each class too, so family resemblance cannot become sameness.
- **Fine ornament at 1080p.** Minimum strokes and the real-size sheet guard against mush.
- **Similar pairs to watch:** Fire/Destruction, Holy Paladin/Holy Priest, both Protections, Subtlety/Shadow, Balance/Subtlety.
- **Button spacing** on Forever is unverified; Workstream 2 must measure it.
- **Other minimap addons and buttons** may overlap the broad silhouettes; Workstream 2 controls layering.

## What the critique changed
1. Corrected the brief's Glade UI premise and moved the goal to live switching and shape differences.
2. Found that 20 px borders cover neighboring icons; added the 8 px rim rule and question 13.
3. Moved ornament on bars and windows into the corners, because stretching would distort it elsewhere.
4. Stopped relying on smooth downscaling in the client; added minimum strokes and a matching preview.
5. Reserved a calm title zone in the header, since a centered emblem would collide with the title.
6. Measured ring differences only outside the common band; otherwise the shared circle hides similarity.
7. Replaced hand-written Lua with generated Lua to prevent mismatched colors and paths.
8. Dropped a shared Lua path helper, which would have added a name outside the contract.
9. Added Checkpoint A across all 27, so style problems surface early without a one-class prototype.
10. Changed duplicated motifs: the spider is only Assassination's, wings only Holy Priest's, the wolf only Beast Mastery's.

A final pass found no further significant change.
