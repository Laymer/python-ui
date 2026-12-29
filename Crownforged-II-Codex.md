/plan

Implement and release Crownforged II for the three Warrior specializations in Laymer/python-ui. Start by inspecting the repository and the supplied design pack. Propose a short plan with the files you expect to change, your isolation tests and the release path. Once I approve the plan, carry it through implementation, validation, PR, merge and publication using the repository’s normal permissions and required checks.

## 1. Establish the baseline

Find Crownforged-II/ at the checkout root or among my supplied files. If given Crownforged-II.zip, extract it as a working input outside the installation folder. Read README.md and manifest.json in the pack. Inspect the composite, comparison and three HUD studies in Previews/. Validate the supplied source checksums before using them. If a necessary asset is missing or damaged, identify the exact path and do not substitute a generic design.

Read repository guidance including AGENTS.md where present. Fetch current main and tags, inspect the working tree, and protect unrelated edits. Branch from the latest clean main. The reference was Python UI 1.5.0 at 50d4adcce6cbb6b1ffb91d2f3b1b1a2f3dd6ca5b. Record the actual base SHA and reconcile any changes to geometry, packaging or workflows before editing. Review tools/art/README.md, PROVENANCE.md, build.py, validate.py, test_crownforged.py, pyart/crownforged.py, kit.py, wrap.py, pad.py and the relevant Lua consumers. Capture baseline hashes, generated theme registrations, texture inventory and byte count.

## 2. Deliver a visual upgrade only

Map the pack’s Arms, Fury and Protection directories exclusively to WARRIOR_ARMS, WARRIOR_FURY and WARRIOR_PROTECTION. Treat the artwork in Layers/ as the design source. Preserve the recognizable silhouettes, engraved highlights, dark recesses and jewel colors at the real display sizes. The three titles below are art direction and release copy only. Keep the existing in-game specialization labels.

- Arms — Dawnbreaker. Center the vertical greatsword and sunstone. Preserve the wide ivory blade-feathers, golden eagle heads and crimson pennants. This should read as precise, disciplined force.
- Fury — The Ravager. Keep the horned helm silhouette with two red-hot axes, outward-facing wolves, broken chains and a cracked garnet. Separate the bright cutting edges from the black steel. Preserve the visibility of proc and low-health warnings.
- Protection — The Last Bastion. Make the crowned lion and platinum battlements feel massive. Keep the cobalt standards and brilliant sapphire keystone readable at small scale. Preserve the shield silhouette.

Keep every other class, the Warrior class default, uncommitted builds, ties, overrides, dual-spec state, saved settings and combat deferral intact. Preserve how the addon resolves each represented unit, including target, focus, party and inspected units. A non-Warrior must keep its own theme. The player’s class alone must never force a theme on other units. Keep raid class defaults and the separate Mytikas dragon dressing intact. Do not edit gameplay, stats, text, frame positions, hit areas, UI options, layout, or the logic introduced in 1.5.0.

Inspect all consumers of Warrior paths. PythonUI/Skins/MonsterThemes.lua uses Fury/BarSmoke.tga and Fury/MinimapSmoke.tga for Dragonkin. Preserve both byte-for-byte, including the recipe and processing that produce them. Freeze shared assets, resources, monsters, all other textures outside the three selected themes and all unrelated registrations. Avoid changes to the common renderer or shared Lua. Do not add a runtime dependency, an update loop or a theme selector.

## 3. Integrate the supplied art deterministically

- Copy only the 45 vetted PNG layers and relevant manifest metadata to a versioned build-source directory under tools/art/sources/. Document their origin and hashes. Preserve the original Crownforged sources, coordinates and tests. Keep the input ZIP, standalone gallery, demo art, high-resolution studies, and working files out of PythonUI/ and out of the PR unless needed for reproducibility. Do not stage unrelated untracked files.
- Implement a small per-theme source loader in the existing Warrior art pipeline. Honor manifest key names, dimensions, straight alpha and top-left orientation. Reject missing, mismatched and duplicate keys. These are pre-aligned PNGs. No historical 416 × 784 crop coordinates apply. Preserve the existing texture paths, groups and Lua contract. Keep standard PR review images outside the installable directory.
- Feed the new border into kit.hover, kit.pressed and kit.glow. Use the resulting glow and border for pad.buttons, including its clear atlas gutter. Derive pad.wrap from the updated bar pair. Keep the established generation for unsupplied layers, including buttonBackdrop, barPlate, minimapSigils, smoke and portraitDress. Preserve the repository’s alpha cutoff, kit.bleed, SOFTER, pack and 32-bit RLE TGA export in the correct order. Do not ship the PNGs as runtime assets.
- Preserve clear centers, circular lip coverage, split atlas gutters, window and bar repeats, nine-slice corners, style.rim and readable title zones. Keep existing color semantics, natural rage color and live portraits, icons, tooltips, cooldowns and numeric overlays. Never flatten the preview art into the addon. Match the supplied art closely. If testing reveals clipping, lost contrast, a size overrun or an indistinct frame, fix the affected Warrior source and document the correction. Keep all validation thresholds intact.
- Use the repository’s pinned tools/art environment. Render twice into two separate scratch directories with the exact IDs. From tools/art run the following with a distinct --out each time.

  .venv/bin/python build.py --out out/warrior-a --theme WARRIOR_ARMS --theme WARRIOR_FURY --theme WARRIOR_PROTECTION

  Compare the two sets byte-for-byte. At the reference commit this yields 78 TGA files, 26 per specialization. Overlay only intended changes and verify the actual changed-path list. The class-wide build can also emit globals, defaults, registrations and XML. Isolate that build if needed and review any generated Warrior.lua changes. Prefer unchanged registrations.

## 4. Prove the result

Check every out-of-scope texture against the actual base, including Warrior default and Dragonkin’s two borrowed files. Compare all 33 unaffected registrations. Keep the historical baseline tests and add direct coverage for the new manifest, deterministic output, strict scope and new artwork. Investigate any baseline discrepancy. Do not relax checks or simply regenerate expected values. Check that the addon still has 1,032 textures within 80,000,000 bytes for the reference layout. Validate alpha, distinctness and at least 4.5:1 text contrast using the actual TGA output.

Run these from the repository root with Lua 5.1 and the pinned art environment.

  python3 .github/ws1/validate.py
  tools/art/.venv/bin/python tools/art/validate.py
  tools/art/.venv/bin/python tools/art/test_crownforged.py
  (cd tools/art && .venv/bin/python review.py out/review)

Run all additional current CI checks and your new tests. Inspect the rendered images. Include before/after evidence for each specialization, a Warrior default and an unchanged non-Warrior. Check 1080p, 1440p and 2160p at 0.64, 0.8 and 1.0, especially 1080p at 0.64. Check Full, Calm and Minimal, optional player dragon, portrait with bars, small unit variants, mirrored target, Dragonkin, minimap markers, gamepad, one and three bar rows, bag and gear slots, all seven current window pages, hover, pressed, proc and warning states. Supplement review.py where necessary. Test switching and fallback behavior. Clearly separate offline renders, automated assertions and any actual in-client observations. Report any client-only checks that could not be run.

## 5. Publish the release

Re-read .github/workflows/release.yml and .github/release/{verify.py,curseforge.sh}. Use 1.6.0 if main is still 1.5.0 and the version is unused. Otherwise choose the next available stable feature version under the project’s conventions. Update PythonUI/PythonUI.toc, README release references, docs/release/<VERSION>.md, art provenance and required release metadata. Keep Interface 16001 and PythonUIDB as found at the baseline unless main has advanced. Describe the Warrior-only visual upgrade and preservation of other classes. Include an accurate release title on the first line.

Commit only reviewed files. Build a trial archive from the committed tree with VERSION set to the chosen number without v, then verify it.

  git archive --format=zip -9 -o "PythonUI-$VERSION.zip" HEAD PythonUI/
  python3 .github/release/verify.py "PythonUI-$VERSION.zip"

Push the branch, open a PR with visual evidence and test results, satisfy branch protections and merge after required checks and approvals. Check the version is still free immediately before merge. Under the reference workflow the push to main creates the tag and GitHub release for the new TOC version and automatically submits the verified ZIP as a stable release to CurseForge project 1911874. Let the workflow own publication. Never pre-create or move the tag, bypass protection, or upload a duplicate.

Follow the Release run to completion. Verify the exact main commit, v<VERSION> tag, GitHub release, ZIP contents and SHA-256, then check the separate curseforge/v<VERSION> commit status, upload file ID and public listing. A green run alone is insufficient if CF_API_TOKEN was missing. A file awaiting moderation is accepted but not public. If the POST outcome is ambiguous, do not retry. Use the existing manual recovery only when its required “No upload attempted for <digest>” status matches the original ZIP and the author dashboard confirms absence, including pending files. Never expose a secret or claim verification you lack.

Finish with the PR and commit links, visual comparisons, checks and limitations, changed-file scope, package size, version and tag, GitHub release and ZIP links, CurseForge file URL and precise publication state. If permissions or an external dependency prevent completion, finish independent work and identify the remaining step.
