"""Lion of the Alliance. Coordinates on the original 416 px ring."""

# Follow the outside of the shield past the ramparts and under the lion's chin.
CREST = [
    (124, 0), (298, 0), (298, 55), (286, 59), (284, 76), (280, 98),
    (276, 113), (272, 128), (264, 136), (252, 145), (239, 154),
    (229, 160), (219, 169), (211, 181), (202, 170), (194, 162),
    (184, 155), (171, 146), (159, 137), (149, 128), (143, 111),
    (139, 90), (137, 71), (136, 59), (124, 56),
]

# The two towers share their base with the banner. Trace the gold fringe
# separately from the strip of blue enamel on the ring behind it.
SIDE = [
    (0, 20), (123, 20), (123, 67), (137, 78), (139, 94), (141, 103),
    (145, 119), (133, 125), (119, 136), (111, 143), (116, 149),
    (111, 156), (103, 158), (101, 162), (98, 182), (95, 201),
    (93, 220), (92, 250), (93, 259), (89, 262), (90, 275),
    (77, 284), (77, 300), (79, 314), (80, 319),
    (68, 321), (70, 324), (74, 385), (0, 385),
]

# Keep the short silver spikes attached to the faceted sapphire by the
# little blue-and-gold bridge between their settings.
JEWEL = [
    (143, 400), (145, 382), (147, 372), (156, 363), (159, 357),
    (172, 361), (185, 364), (182, 349), (212, 322), (241, 349),
    (239, 364), (251, 361), (265, 357), (270, 366), (278, 373),
    (281, 400), (266, 383), (260, 379), (238, 382), (219, 401), (214, 414),
    (209, 414), (205, 401), (186, 382), (165, 379), (156, 385),
]

# Lower right, between the gold clamp and the first silver spike.
RIM = (136, 152)
BUTTON_TINT = '#3497ff'
SLOT = 1

# Placement in target pixels. Each triple gives center x, center y and height.
RIM_WIDTH = 31
PORTRAIT_SIDE = (84, 119, 154)  # x measured from the portrait center
MAP_FLANK = (174, 128, 238)
MAP_JEWEL_Y = 459
BAR_SIDE = (161, 128, 174)
BAR_CREST_HEIGHT = 103
