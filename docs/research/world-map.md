# World map

Data: `PythonUI/Modules/Data/Places.lua`. Read on 2026-12-30, for patch 1.60.1.

- **Entrances of the dungeons:** positions in the tables of the game, read from [OpenMap](https://www.curseforge.com/wow/addons/openmap) (`Data/Forever/Places.lua`, MIT License, Copyright (c) 2026 OpenMap contributors).
- **Numbers of the zones:** `uiMapID` of the client.
- **Ways between two stops:** our own wording. Boats, zeppelins and airships are the lines of the game.
- **Route, levels and towns:** [quest-routes.md](quest-routes.md).
- **Flight points:** asked from the game while it runs. Which ones are learned is only certain at a flight master, so the addon remembers what each character has seen there.

With OpenMap the addon uses only its public interface, `OpenMapAPI` 1. Without it the addon draws on the map of the game.
OpenMap has one part that is not in the interface: in combat it shows a canvas of its own. The addon looks for that (`OwnCanvas`) and hides its marks if it is not found where it was.

## How the marks stay out of the way of the game

- They are a layer of our own above the map, not children of its canvas and not a data provider. Frames in the canvas can block the game's own buttons, with a controller above all.
- The window of the map is moved only outside of combat and battlegrounds, and only after the player has moved it or changed its size.
- The arrows point straight at the next stop. They do not know roads.
