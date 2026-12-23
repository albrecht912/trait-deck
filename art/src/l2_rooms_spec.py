# Layout for the four L2 rooms built from the location photos, in GODOT coordinates; floor top y = 0.
# Read by gen_new_room_scenes.py:  python -I art/src/gen_new_room_scenes.py art/src/l2_rooms_spec.py
# Geometry is in build_l2_rooms.py. After generating, re-bake the walkable areas with
# tools/bake_navmeshes.gd (editor closed); the quad written here is only a starting navmesh.

FLOOR = dict(x0=-9.0, x1=9.0, z0=-9.0, z1=5.0)
WALK = dict(x0=-6.5, x1=6.5, z0=-6.0, z1=3.5)
OUTDOOR_BOUNDS = "AABB(-7, -5, -6.5, 14, 20, 10.5)"
INDOOR_BOUNDS = "AABB(-8.6, -5, -8.6, 17.2, 20, 13.3)"
INDOOR_WALK = dict(x0=-8.5, x1=8.5, z0=-8.5, z1=4.5)

ROOMS = {
    # Act II-1 opening (was the SHAS grand staircase)
    "left_side_mosque": dict(
        title="LeftSideMosque", spawn=(-4.0, 0, 3.5), waypoint=(0.0, 0.5, -5.0),
        collectibles={}, npcs=[], pois=[],
        crowd=(2.0, 0, 0.6), crowd_visual=True, decor=[], labels=[],
        walk_bounds=OUTDOOR_BOUNDS,
    ),
    # Act II-1 and the Bai'ah (replaces icc_inside); the exhibition board POI moves here from icc_inside
    "shas_prayer_hall": dict(
        title="ShasPrayerHall", spawn=(0.0, 0, 4.2), waypoint=(-1.2, 0.5, -0.1),
        collectibles={}, npcs=[],
        pois=[],
        crowd=None, crowd_visual=False, decor=[], labels=[],
        camera_mode="Interior", walk_bounds=INDOOR_BOUNDS, walk=INDOOR_WALK,
    ),
    # Act II-3 safety briefing and Act II-4 marathon briefings (replaces icc_inside)
    "kulliyyah_hall": dict(
        title="KulliyyahHall", spawn=(0.0, 0, 3.8), waypoint=(0.0, 0.5, -1.2),
        collectibles={}, npcs=[], pois=[],
        crowd=None, crowd_visual=False, decor=[("facilitator_m", (2.6, 0, -8.0), 0)], labels=[],
        camera_mode="Interior", walk_bounds=INDOOR_BOUNDS, walk=INDOOR_WALK,
    ),
    # Act III-4 epilogue (was the SHAS foyer -> CELPAD -> IRK hallway walk)
    "behind_masjid_courtyard": dict(
        title="BehindMasjidCourtyard", spawn=(-0.15, 0, 4.1), waypoint=(1.0, 0.5, -5.4),
        collectibles={}, npcs=[], pois=[],
        crowd=(-2.0, 0, 2.9), decor=[], labels=[],  # booths, students and names: hand-placed in the .tscn
        walk_bounds="AABB(-3.1, -5, -7.7, 6.1, 20, 12.6)",
    ),
}
