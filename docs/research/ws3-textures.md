# Texture facts (Workstream 3)

| Fact | Status | Source |
|---|---|---|
| Live folder `World of Warcraft/_forever_/Interface/AddOns` | Confirmed | Local install |
| Interface 16001 | Confirmed | .toc files of installed addons; client build 1.60.1.71619 |
| TGA: 32-bit with alpha, power-of-two, RLE supported | Documented, not tested by us in game | https://warcraft.wiki.gg/wiki/API_TextureBase_SetTexture ; Glade UI ships such files |
| TGA paths work without a file extension | Glade UI does this (`ClassTheme.lua:122` with `"AbilityBorder"`); not tested by us | |
| `SetTextureSliceMargins(left, top, right, bottom)`, default mode Stretched | Documented for Forever, not tested by us | https://warcraft.wiki.gg/wiki/API_TextureBase_SetTextureSliceMargins ; used by the installed NodeSight |
| Mipmaps for addon TGA files | Untested | Art avoids fine lines for this reason |
