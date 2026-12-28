# Python UI

Python UI for WoW Forever 1.60.1 selects a theme and stat priorities from the character’s committed talents. A unique positive leader wins. A tie or an empty build selects the class default. The addon supports all nine classes and 27 specializations.

## Installation and controls

With WoW closed, copy the **PythonUI** directory into `_forever_\Interface\AddOns\`. Check that `PythonUI.toc` sits directly inside `AddOns\PythonUI`. Enable Python UI at character selection.

- Open **Settings → AddOns → Python UI** with `/pythonui`. Select Automatic, Class default or a specialization. The choice follows the current dual-spec slot.
- Unlock the Spec Window to drag its header outside combat. Reset position restores automatic placement. Component preferences and positions follow the character.
- Choose a variant when prompted. Select **View all** for caps, conditions and sources. Scroll with the mouse wheel when space is limited. The level-60 preview is optional when no leveling list applies.
- Run `/pythonui status` for the build, class, active configuration, totals, override, theme, fallback and pending state. During combat the last requested settings take effect once combat ends.

## WS1 testing

This branch supplies the core and modules. The TOC reserves Themes and Skins for WS3 and WS2. **Standalone loading with those two XML files absent still needs live verification.** The built-in Neutral theme uses game textures. The [acceptance checklist](docs/plans/ws1.md#103-in-game-acceptance-procedure) covers standalone and QA tests. If the client rejects an absent manifest, record the exact error and stop the standalone test before installing QA.

From the repository root with Python 3.10+ and Lua 5.1 on PATH, run the offline suite and optionally stage both test copies.

```sh
python3 .github/ws1/validate.py
python3 .github/ws1/validate.py --stage /tmp/python-ui-ws1
```

Install one copy at a time. Test `standalone/PythonUI` first. The separate `qa/PythonUI` includes transient manifests and an observer. Run `/pythonuiqa all` outside combat to step through 36 simulated identities at two-second intervals, then return to the live detector. Use `/pythonuiqa stop` to return early. The matrix tests theme dispatch. Verify actual talent detection separately with live characters.

## Reference

- [Integration notes for WS2 and WS3](docs/ws1-integration.md)
- [Approved WS1 plan](docs/plans/ws1.md)
- [Forever API](docs/research/ws1-forever-api.md) and [specialization IDs](docs/research/ws1-specializations.md)
- [Stat priorities, source dates and conditions](docs/research/ws1-stat-priorities.md)
- [Glade UI research](docs/research/ws1-glade-ui.md)
- [Laymer on CurseForge](https://www.curseforge.com/members/laymer/projects)
