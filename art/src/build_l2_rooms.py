# TraitDeck L2 rooms built from the location reference photos (G:/Pictures/traitdeck reference). Blender 5.2.
# Run inside Blender with art/src/batch.blend open:
#   exec(open(<this file>).read()); build_l2(["left_side_mosque", ...])   # or build_l2() for all
# Same "Cozy Campus" style as build_hero/build_rooms: pal_* palette, chunky bevels, -colonly collision,
# floor top at z = 0, assets face -Y (Godot +Z, toward the camera). Blender (x, y, z) = Godot (x, -z, y).
# Interior rooms name their floor "Floor..." and walls "Wall..." (BaseRoom._make_interior relies on it).
import bpy, bmesh, math, os
from mathutils import Matrix
SRC = r"G:/IIUM Docs/Year 3/Sem 2/FYP 1/trait-deck/art/src"
exec(open(os.path.join(SRC, "build_new_rooms.py")).read())

# Photo colours not in the hero palette: prayer-hall carpet, plaza paver plum, acoustic-panel orange,
# road asphalt, and the lighter dome/roof teal of SHAS (the photos show teal roofs, not terracotta).
PAL.update({"carpet": "B2333F", "paver": "8E6A66", "orange": "E8893A", "asphalt": "6E6A66", "roofteal": "3FAE9F"})

# ---------------------------------------------------------------- shared campus pieces
def hip_roof(C, name, x, y, z, w, d, h, m="roofteal", over=0.5, top=0.22):
    """Pyramid/hip roof: truncated square cone, overhanging the walls by `over`."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=0.7071, radius2=0.7071 * top, depth=1.0)
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 4, 3, 'Z'))
    bmesh.ops.scale(bm, vec=(w + over, d + over, h), verts=bm.verts)
    bmesh.ops.translate(bm, vec=(0, 0, h / 2), verts=bm.verts)
    return _obj(name, bm, m, C, (x, y, z), (0, 0, 0), None, 0.05, 2)

def _facade(face, x, y, w, d):
    """Returns (origin_u, origin_v, du, dv, outward) to walk along a block's visible face."""
    if face == "-y": return (x - w / 2, y - d / 2), (1, 0), (0, -1)
    if face == "+x": return (x + w / 2, y - d / 2), (0, 1), (1, 0)
    if face == "-x": return (x - w / 2, y - d / 2), (0, 1), (-1, 0)
    return (x - w / 2, y + d / 2), (1, 0), (0, 1)

def block(C, name, x, y, w, d, h, face="-y", floors=3, arcade=False, m="cream", roof="roofteal", balconies=False):
    """Campus building: cream box, teal hip roof, window rows (and arcade/balconies) on `face`."""
    box(name, (w, d, h), (x, y, 0), m, C, bevel=0.08)
    hip_roof(C, name + "Roof", x, y, h, w, d, min(2.2, h * 0.28), roof)
    o, du, out = _facade(face, x, y, w, d)
    length = w if face in ("-y", "+y") else d
    n = max(2, int(length // 2.4))
    for f in range(floors):
        z = 1.0 + f * (h - 1.6) / floors + (1.4 if arcade and f == 0 else 0)
        for i in range(n):
            t = (i + 0.5) / n * length
            px, py = o[0] + du[0] * t + out[0] * 0.05, o[1] + du[1] * t + out[1] * 0.05
            sz = (1.1, 0.12, 1.0) if face in ("-y", "+y") else (0.12, 1.1, 1.0)
            if arcade and f == 0:
                box(f"{name}Arch{i}", (sz[0] * 1.2, sz[1], 1.9), (px, py, 0), "stone", C, bevel=0.04)
                ball(f"{name}ArchTop{i}", 0.66, (px, py, 1.9), "stone", C,
                     scale=(1, 0.12, 0.6) if face in ("-y", "+y") else (0.12, 1, 0.6), u=12, v=6)
                continue
            box(f"{name}Win{f}{i}", sz, (px, py, z), "glass", C, bevel=0.03)
            if balconies and f > 0:
                bs = (1.5, 0.5, 0.12) if face in ("-y", "+y") else (0.5, 1.5, 0.12)
                box(f"{name}Balc{f}{i}", bs, (px + out[0] * 0.25, py + out[1] * 0.25, z - 0.2), "warmwhite", C, bevel=0.03)
                rs = (1.5, 0.06, 0.6) if face in ("-y", "+y") else (0.06, 1.5, 0.6)
                box(f"{name}Rail{f}{i}", rs, (px + out[0] * 0.48, py + out[1] * 0.48, z - 0.1), "warmwhite", C, bevel=0.02)

def arch(C, name, cx, y, z0, span, rise, thick=0.25, depth=0.4, m="warmwhite", n=9, pointed=False):
    """Arch in the X-Z plane (depth along Y), built from short bevelled boxes along an ellipse."""
    rx, rz = span / 2, rise
    seg = math.pi * (rx + rz) / 2 / n * 1.18
    for i in range(n):
        t = math.pi * (i + 0.5) / n
        px, pz = cx - rx * math.cos(t), z0 + rz * math.sin(t)
        if pointed:  # lift toward the apex so the arch meets in a point, like the prayer-hall arches
            pz += rz * 0.25 * (1 - abs(math.cos(t))) ** 2
        ang = math.atan2(rz * math.cos(t), rx * math.sin(t))
        box(f"{name}{i}", (seg, depth, thick), (px, y, pz - thick / 2), m, C, bevel=0.03, rot=(0, -math.degrees(ang), 0), chunk=False)

def stained_window(C, name, cx, y, z0, w, h, colours=("teal", "gold", "rose", "denim", "leaf")):
    """Tall arched window of coloured glass strips under a round head, framed by a warm-white arch."""
    k = len(colours)
    for i, c in enumerate(colours):
        box(f"{name}Pane{i}", (w / k * 0.92, 0.1, h), (cx - w / 2 + (i + 0.5) * w / k, y, z0), c, C, bevel=0.01, chunk=False)
    ball(f"{name}Head", w / 2, (cx, y + 0.02, z0 + h), "glass", C, scale=(1, 0.1, 0.9), u=16, v=8)
    arch(C, f"{name}Frame", cx, y - 0.08, z0 + h, w + 0.3, w / 2 * 0.95, thick=0.22, depth=0.2)
    for s in (-1, 1):
        box(f"{name}Jamb{s}", (0.22, 0.2, h), (cx + s * (w / 2 + 0.11), y - 0.08, z0), "warmwhite", C, bevel=0.03)

def teal_dome(O, x, y, r=4.5, base=8.0, minarets=True, gap=7.5):
    cyl("DomeDrum", r * 0.85, 2.2, (x, y, base), "cream", O, bevel=0.15, verts=28)
    ball("Dome", r, (x, y, base + 2.2), "roofteal", O, scale=(1, 1, 0.85), u=32, v=16)
    cyl("DomeFinial", 0.12, 1.4, (x, y, base + 2.2 + r * 0.85), "gold", O, bevel=0.03, verts=8)
    ball("DomeFinialBall", 0.28, (x, y, base + 3.4 + r * 0.85), "gold", O, u=10, v=8)
    if minarets:
        for k, dx in enumerate((-gap, gap)):
            cyl(f"Minaret{k}", 0.7, 15, (x + dx, y, 0), "cream", O, bevel=0.1, verts=12)
            cyl(f"MinaretRing{k}", 1.0, 0.35, (x + dx, y, 11), "warmwhite", O, bevel=0.06, verts=12)
            cyl(f"MinaretCap{k}", 0.8, 2.6, (x + dx, y, 15), "roofteal", O, bevel=0.04, r2=0.04, verts=12)

def slender_tree(C, name, x, y, s=1.0):
    """The tall, thin planter trees of the SHAS plazas: layered flat canopies on a slim trunk."""
    cyl(f"{name}Trunk", 0.1 * s, 5.2 * s, (x, y, 0.5), "walnut", C, bevel=0.02, r2=0.06 * s, verts=8)
    for k, (z, r) in enumerate([(2.6, 0.95), (3.5, 1.05), (4.4, 0.85), (5.3, 0.6)]):
        ball(f"{name}Leaf{k}", r * s, (x + 0.12 * (k % 2 - 0.5), y, (z + 0.5) * s), "sage" if k % 2 else "leaf", C,
             scale=(1, 1, 0.32), u=12, v=6)

def sq_planter(C, name, x, y, w=1.5, h=0.55, tree=False, m="walnut"):
    box(name, (w, w, h), (x, y, 0), m, C, bevel=0.05)
    box(name + "Soil", (w - 0.2, w - 0.2, 0.05), (x, y, h - 0.02), "grass", C, bevel=0, chunk=False)
    ball(name + "Bush", w * 0.36, (x, y, h + 0.05), "leaf", C, scale=(1, 1, 0.45), u=12, v=8)
    if tree:
        slender_tree(C, name + "Tree", x, y, 0.95)

def lamp(C, name, x, y, h=4.2):
    cyl(name + "Base", 0.14, 0.25, (x, y, 0), "warmwhite", C, bevel=0.03, verts=10)
    cyl(name + "Pole", 0.06, h, (x, y, 0.2), "warmwhite", C, bevel=0, verts=8)
    ball(name + "Globe", 0.22, (x, y, h + 0.35), "warmwhite", C, u=12, v=8)
    cyl(name + "Cap", 0.16, 0.08, (x, y, h + 0.52), "stone", C, bevel=0.02, verts=10)

def bollard(C, name, x, y):
    cyl(name, 0.11, 0.8, (x, y, 0), "warmwhite", C, bevel=0.03, verts=10)
    cyl(name + "Cap", 0.12, 0.08, (x, y, 0.8), "ink", C, bevel=0.02, verts=10)

def tent(C, name, x, y, w=3.2, colour="teal", turn=0):
    """Club stall: four posts, white pyramid canopy, grey skirt on three sides, table + club banner.
    turn: degrees; 90 opens to +x, -90 to -x (low side skirts and a second banner toward the camera)."""
    def at(dx, dy):
        return {0: (x + dx, y + dy), 90: (x - dy, y + dx), -90: (x + dy, y - dx)}[turn]
    rot = (0, 0, turn)
    h = 2.3
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(f"{name}Post{sx}{sy}", 0.05, h, (x + sx * w / 2, y + sy * w / 2, 0), "stone", C, bevel=0, verts=6)
    box(f"{name}Valance", (w + 0.1, w + 0.1, 0.3), (x, y, h - 0.1), "warmwhite", C, bevel=0.04)
    hip_roof(C, f"{name}Canopy", x, y, h + 0.2, w, w, 1.3, "warmwhite", over=0.25, top=0.02)
    box(f"{name}SkirtBack", (w, 0.06, h - 0.3), (*at(0, w / 2), 0), "stone", C, bevel=0.02, rot=rot)
    for sx in (-1, 1):
        box(f"{name}Skirt{sx}", (0.06, w, 0.7 if turn else h - 0.3), (*at(sx * w / 2, 0), 0), "stone", C, bevel=0.02, rot=rot)
    box(f"{name}Table", (w - 0.6, 0.75, 0.75), (*at(0, -0.3), 0), colour, C, bevel=0.04, rot=rot)
    box(f"{name}TableTop", (w - 0.5, 0.85, 0.06), (*at(0, -0.3), 0.75), "warmwhite", C, bevel=0.02, rot=rot)
    box(f"{name}Banner", (w - 0.4, 0.06, 0.6), (*at(0, -w / 2 - 0.02), h - 0.6), colour, C, bevel=0.03, rot=rot)
    if turn:
        box(f"{name}SideBanner", (w - 0.4, 0.06, 0.6), (x, y - w / 2 - 0.02, h - 0.6), colour, C, bevel=0.03)
    for k, c in enumerate(("gold", "peach", "lilac")):
        box(f"{name}Flyer{k}", (0.24, 0.32, 0.02), (*at(-0.6 + k * 0.6, -0.45), 0.81), c, C, bevel=0.005, chunk=False, rot=(0, 0, turn + 8 * k - 8))
    return at

def paving(C, name, x0, x1, y0, y1, step_x=3.0, step_y=2.4):
    """SHAS plaza paving: plum-brown rectangles set into the grey stone grid."""
    j = 0
    y = y0 + 0.6
    while y + 1.2 < y1:
        x = x0 + (0.6 if j % 2 else 1.8)
        while x + 1.8 < x1:
            box(f"{name}{j}_{int(x * 10)}", (2.0, 1.1, 0.012), (x + 1.0, y + 0.55, 0.0), "paver", C, bevel=0, chunk=False)
            x += step_x
        y += step_y; j += 1

def kerb(C, name, y, x0=-12, x1=12):
    for k in range(int((x1 - x0) / 1.0)):
        box(f"{name}{k}", (0.95, 0.35, 0.22), (x0 + 0.5 + k, y, -0.05), "gold" if k % 2 else "ink", C, bevel=0.03)
    box(name + "Road", (x1 - x0, 6.0, 0.04), ((x0 + x1) / 2, y - 3.2, -0.06), "asphalt", C, bevel=0, chunk=False)

def interior_shell(C, floor_m, h, wall_m="cream", x0=-9.0, x1=9.0, z0=-9.0, z1=5.0):
    """Indoor room: Floor + four walls (the front one is cut away at runtime) and -colonly collision."""
    w, d = x1 - x0, z1 - z0
    cx, cy = (x0 + x1) / 2, -(z0 + z1) / 2
    box("Floor-colonly", (w, d, 0.1), (cx, cy, -0.1), "stone", C, bevel=0)
    box("Floor", (w, d, 0.12), (cx, cy, -0.12), floor_m, C, bevel=0.02)
    for n, sz, lc in [("Back", (w + 0.8, 0.4, h), (cx, -z0 + 0.2, 0)), ("Front", (w + 0.8, 0.4, h), (cx, -z1 - 0.2, 0)),
                      ("L", (0.4, d, h), (x0 - 0.2, cy, 0)), ("R", (0.4, d, h), (x1 + 0.2, cy, 0))]:
        box(f"Wall{n}-colonly", sz, lc, "stone", C, bevel=0)
        box(f"Wall{n}", sz, lc, wall_m, C, bevel=0.05)
    return w, d, cx, cy

# ---------------------------------------------------------------- rooms
def r_left_side_mosque(C, O):
    """Plaza on the left side of SHAS Mosque: paving, square planters with slender trees, lamps,
    the stained-glass side entrance, teal dome and minarets, campus blocks either side."""
    shell(C, "stone", "cream", 1.2)
    paving(C, "Paver", -9, 9, -5, 9)
    for k, (gx, gz, t) in enumerate([(-6.5, 1.5, True), (6.5, 1.5, True), (-3.5, -2.5, True), (3.5, -2.5, True),
                                     (-7.0, -4.5, False), (7.0, -4.5, False), (-6.0, -7.5, True), (6.0, -7.5, True)]):
        sq_planter(C, f"Planter{k}", *g(gx, gz), tree=t)
    for k, (gx, gz) in enumerate([(-4.5, 3.0), (4.5, 3.0), (-1.8, -4.0), (1.8, -4.0)]):
        lamp(C, f"Lamp{k}", *g(gx, gz))
    for s in (-1, 1):  # long raised beds flanking the entrance, like the photo
        box(f"Bed{s}", (4.2, 1.2, 0.6), (s * 4.6, 8.0, 0), "walnut", C, bevel=0.06)
        box(f"BedHedge{s}", (4.0, 1.0, 0.35), (s * 4.6, 8.0, 0.6), "leaf", C, bevel=0.15, seg=3)
    ball("Urn", 0.35, (*g(-8.2, 3.6), 0.9), "warmwhite", C, scale=(1, 1, 0.6), u=12, v=8)
    cyl("UrnStand", 0.14, 0.8, (*g(-8.2, 3.6), 0), "warmwhite", C, bevel=0.03, verts=8)
    ball("UrnBush", 0.32, (*g(-8.2, 3.6), 1.15), "leaf", C, u=12, v=8)
    # mosque side wing with the big stained-glass arched entrance
    box("MosqueWing", (12, 3.0, 8.0), (0, 11.0, 0), "cream", C, bevel=0.1)
    box("MosqueWingBand", (12.3, 3.2, 0.5), (0, 11.0, 7.6), "roofteal", C, bevel=0.08)
    box("MosqueWing-colonly", (12, 3.0, 8.0), (0, 11.0, 0), "stone", C, bevel=0)
    stained_window(C, "MainArch", 0, 9.45, 0.0, 3.6, 3.8)
    for s in (-1, 1):
        stained_window(C, f"SideArch{s}", s * 3.6, 9.45, 0.0, 2.0, 2.8, colours=("teal", "gold", "denim"))
        box(f"Lattice{s}", (2.4, 0.08, 2.2), (s * 3.6, 9.45, 5.0), "warmwhite", C, bevel=0.02)
        for i in range(4):
            box(f"LatticeBar{s}{i}", (0.06, 0.1, 2.0), (s * 3.6 - 0.9 + i * 0.6, 9.4, 5.1), "stone", C, bevel=0, chunk=False)
    box("GreenSign", (0.9, 0.06, 0.35), (2.6, 9.4, 3.2), "leaf", C, bevel=0.02)
    teal_dome(O, 0, 16.5, r=4.2, base=8.0, gap=8.5)
    block(C, "BlockL", -13.5, 4.0, 7.0, 13.0, 8.5, face="+x", floors=3, arcade=True)
    block(C, "TowerL", -11.0, 11.5, 4.0, 4.0, 11.0, face="-y", floors=4)
    block(C, "BlockR", 13.5, 4.0, 7.0, 13.0, 8.0, face="-x", floors=3, arcade=True)
    block(C, "TowerR", 11.0, 11.5, 4.0, 4.0, 11.5, face="-y", floors=4)
    surroundings(O, -17, 17, -6, 18, 21, skyline=False)

def r_shas_prayer_hall(C, O):
    """SHAS Main Prayer Hall: red carpet with gold saf lines, white pillars (no arches or chandelier,
    per the Act II-1 plan), mihrab wall with lattice panels, minbar, side mezzanines, fans and rehal shelves."""
    w, d, cx, cy = interior_shell(C, "carpet", 7.0, wall_m="warmwhite")
    for k in range(13):  # saf (prayer row) lines
        y = -4.4 + k * 1.05
        box(f"Saf{k}", (17.6, 0.06, 0.008), (0, y, 0.0), "gold", C, bevel=0, chunk=False)
    box("CarpetBorderL", (0.5, 13.8, 0.01), (-8.6, 2.0, 0.0), "gold", C, bevel=0, chunk=False)
    box("CarpetBorderR", (0.5, 13.8, 0.01), (8.6, 2.0, 0.0), "gold", C, bevel=0, chunk=False)
    # pillars (Godot z -6.5, -2.5, 1.5 at x +-4.5); the arches between them were removed for Act II-1
    for k, gz in enumerate((-6.5, -2.5, 1.5)):
        for s in (-1, 1):
            x, y = g(s * 4.5, gz)
            box(f"PillarBase{s}{k}", (0.9, 0.9, 0.6), (x, y, 0), "warmwhite", C, bevel=0.06)
            cyl(f"Pillar{s}{k}", 0.34, 4.6, (x, y, 0.6), "warmwhite", C, bevel=0.03, verts=16)
            box(f"PillarCap{s}{k}", (0.9, 0.9, 0.45), (x, y, 5.2), "stone", C, bevel=0.06)
            cyl(f"Fan{s}{k}", 0.3, 0.08, (x, y - 0.4, 3.2), "ink", C, bevel=0.02, rot=(90, 0, 0), verts=14)
            ball(f"FanHub{s}{k}", 0.08, (x, y - 0.5, 3.2), "gold", C, u=8, v=6)
    # qibla wall: mihrab niche, lattice panels, minbar
    by = -(-9.0) - 0.02
    box("MihrabPanel", (5.0, 0.12, 5.4), (0, by, 0.4), "tile", C, bevel=0.04)
    for i in range(9):
        box(f"MihrabLatticeV{i}", (0.05, 0.14, 4.8), (-2.2 + i * 0.55, by - 0.02, 0.6), "gold", C, bevel=0, chunk=False)
    box("MihrabNiche", (1.6, 0.2, 2.8), (0, by - 0.06, 0), "warmwhite", C, bevel=0.05)
    arch(C, "MihrabArch", 0, by - 0.12, 2.8, 2.0, 1.0, thick=0.2, depth=0.25, m="teal", pointed=True)
    box("MihrabInner", (1.2, 0.1, 2.5), (0, by - 0.16, 0), "stone", C, bevel=0.03)
    for i in range(5):  # minbar steps
        box(f"Minbar{i}", (1.0, 0.5, 0.35 + i * 0.35), (2.6, by - 0.4 - i * 0.45, 0), "walnut", C, bevel=0.03)
    box("MinbarCanopy", (1.2, 0.8, 0.25), (2.6, by - 0.4, 2.7), "walnut", C, bevel=0.05)
    for s in (-1, 1):  # side arched niches on the qibla wall
        for k, x in enumerate((s * 5.5, s * 7.6)):
            box(f"QiblaNiche{s}{k}", (1.4, 0.12, 2.6), (x, by - 0.03, 0.5), "tile", C, bevel=0.03)
            arch(C, f"QiblaNicheArch{s}{k}", x, by - 0.08, 3.1, 1.5, 0.75, thick=0.16, depth=0.18, m="warmwhite")
    # side mezzanines (above head height) with white railings, and high windows above them
    for s in (-1, 1):
        x = s * 8.3
        box(f"Mezzanine{s}", (1.6, 13.0, 0.3), (x, 2.0, 3.4), "warmwhite", C, bevel=0.05)
        box(f"MezzRail{s}", (0.08, 13.0, 0.1), (s * 7.55, 2.0, 4.6), "warmwhite", C, bevel=0.02)
        for i in range(14):
            box(f"MezzBaluster{s}{i}", (0.06, 0.06, 0.9), (s * 7.55, -4.3 + i * 0.95, 3.7), "warmwhite", C, bevel=0, chunk=False)
        for i in range(4):
            box(f"HighWin{s}{i}", (0.12, 1.4, 1.2), (s * 8.98, -2.0 + i * 3.0, 5.2), "glass", C, bevel=0.03)
    # rehal bookshelves by the pillars
    for k, (gx, gz) in enumerate([(-5.6, -2.0), (5.6, -6.0), (-5.6, 2.0)]):
        x, y = g(gx, gz)
        box(f"Shelf{k}", (0.9, 0.4, 0.9), (x, y, 0), "walnut", C, bevel=0.03)
        for i, c in enumerate(("teal", "leaf", "gold", "rose")):
            box(f"Mushaf{k}{i}", (0.16, 0.24, 0.3), (x - 0.3 + i * 0.2, y, 0.9), c, C, bevel=0.01, chunk=False)

def r_kulliyyah_hall(C, O):
    """Kulliyyah hall: wooden floor, beige acoustic panels with orange stripes, projector screen,
    raised stage with the front table and podium, rows of blue chairs and narrow tables either side of a
    centre aisle, doors on the right (user's plan, 2026-12-23)."""
    STAGE = 0.9  # stage height, Godot z -9 to -6.2
    w, d, cx, cy = interior_shell(C, "oak", 6.0, wall_m="stone")
    for i in range(36):  # floor boards
        box(f"Board{i}", (0.03, d, 0.006), (-9 + 0.5 * (i + 0.5), cy, 0.0), "walnut", C, bevel=0, chunk=False)
    # acoustic panels: walnut dado, beige panels with orange stripes, panel seams
    for wall, (sx, sy, along) in {"Back": (0, 8.98, "x"), "L": (-8.98, cy, "y"), "R": (8.98, cy, "y")}.items():
        length = 18.0 if along == "x" else d
        sz = (lambda a, b, c: (a, b, c) if along == "x" else (b, a, c))
        box(f"Wall{wall}Dado", sz(length, 0.08, 1.1), (sx, sy, 0), "walnut", C, bevel=0.02)
        box(f"Wall{wall}Panel", sz(length, 0.06, 3.6), (sx, sy, 1.2), "cream", C, bevel=0.02)
        for zz in (2.0, 3.1, 4.2):
            box(f"Wall{wall}Stripe{zz}", sz(length, 0.1, 0.1), (sx, sy, zz), "orange", C, bevel=0.02, chunk=False)
        for i in range(int(length // 2.2)):
            off = -length / 2 + (i + 1) * 2.2
            loc = (sx + (off if along == "x" else 0), sy + (off if along == "y" else 0), 1.2)
            box(f"Wall{wall}Seam{i}", sz(0.05, 0.1, 3.6), loc, "stone", C, bevel=0, chunk=False)
    box("Stage-colonly", (18, 2.8, STAGE), (0, 7.6, 0), "stone", C, bevel=0)
    box("Stage", (18, 2.8, STAGE), (0, 7.6, 0), "walnut", C, bevel=0.03)
    box("StageTop", (18, 2.74, 0.05), (0, 7.63, STAGE - 0.03), "oak", C, bevel=0.01)
    box("StageEdge", (18, 0.1, 0.1), (0, 6.2, STAGE - 0.06), "orange", C, bevel=0.02)
    for i in range(3):  # steps up from the aisle
        box(f"StageStep{i}", (1.8, 0.3 * (3 - i), 0.225 * (i + 1)), (0, 6.2 - 0.15 * (3 - i), 0), "oak", C, bevel=0.02)
    before = set(C.objects)  # the screen hangs higher and the furniture stands on the stage
    box("ScreenFrame", (4.6, 0.12, 2.8), (0, 8.9, 1.9), "ink", C, bevel=0.04)
    box("Screen", (4.3, 0.06, 2.5), (0, 8.84, 2.05), "warmwhite", C, bevel=0.02)
    box("SlideBand", (3.4, 0.04, 0.5), (0, 8.8, 3.7), "teal", C, bevel=0.01, chunk=False)
    box("SlideBox", (1.2, 0.04, 1.1), (-1.0, 8.8, 2.35), "gold", C, bevel=0.01, chunk=False)
    for i in range(3):
        box(f"SlideLine{i}", (1.6, 0.04, 0.12), (0.9, 8.8, 3.1 - i * 0.35), "stone", C, bevel=0, chunk=False)
    for o in set(C.objects) - before:
        o.location.z += 0.4
    cyl("Projector", 0.25, 0.2, (0, 3.0, 5.6), "warmwhite", C, bevel=0.04, verts=12)
    for s in (-1, 1):
        box(f"Speaker{s}", (0.5, 0.4, 0.7), (s * 5.0, 8.8, 3.6), "ink", C, bevel=0.04)
    # front table with cloth, podium
    x, y = g(-2.5, -7.4)
    box("FrontTable", (3.6, 0.8, 0.76), (x, y, STAGE), "rose", C, bevel=0.05)
    box("FrontTableTop", (3.7, 0.9, 0.05), (x, y, STAGE + 0.76), "warmwhite", C, bevel=0.02)
    x, y = g(2.6, -7.2)
    box("Podium", (0.9, 0.7, 0.85), (x, y, STAGE), "walnut", C, bevel=0.05)
    cyl("Mic", 0.02, 0.35, (x, y - 0.1, STAGE + 0.85), "ink", C, bevel=0, verts=6, rot=(-25, 0, 0))
    # audience: rows of blue chairs + narrow walnut tables, centre aisle x -1.2..1.2
    for r in range(6):
        gz = -4.6 + r * 1.55
        for s in (-1, 1):
            tx, ty = g(s * 4.6, gz - 0.55)
            box(f"Desk{s}{r}", (6.4, 0.45, 0.72), (tx, ty, 0), "walnut", C, bevel=0.03)
            for i in range(7):
                x, y = g(s * (1.9 + i * 0.9), gz)
                box(f"Chair{s}{r}{i}", (0.5, 0.48, 0.45), (x, y, 0), "denim", C, bevel=0.06)
                box(f"ChairBack{s}{r}{i}", (0.5, 0.08, 0.55), (x, y - 0.22, 0.45), "denim", C, bevel=0.04)
    for k, gz in enumerate((-3.0, 1.5)):  # side doors with green exit signs, on the right
        x, y = g(8.95, gz)
        box(f"Door{k}", (0.12, 1.6, 2.3), (x, y, 0), "walnut", C, bevel=0.04)
        box(f"Exit{k}", (0.1, 0.6, 0.25), (x, y, 2.5), "leaf", C, bevel=0.02)

def r_behind_masjid_courtyard(C, O):
    """Courtyard behind SHAS Mosque: concrete plaza with a diamond inlay, a tree planter in each corner,
    two club tents each side of the walkway to the porch, the mosque's back facade, kerb and bollards."""
    shell(C, "stone", "grout", 1.6)
    box("Diamond", (3.2, 3.2, 0.012), (*g(0, -2), 0.0), "tile", C, bevel=0, chunk=False, rot=(0, 0, 45))
    box("DiamondCore", (1.44, 1.44, 0.016), (*g(0, -2), 0.0), "stone", C, bevel=0, chunk=False, rot=(0, 0, 45))
    for k, (gx, gz) in enumerate([(-7.35, -7.4), (7.4, -7.5), (-7.6, 3.6), (7.3, 3.5)]):
        sq_planter(C, f"Corner{k}", *g(gx, gz), w=2.0, m="stone")
        tree(f"YardTree{k}", *g(gx, gz), 1.15, C)
    for k in range(8):
        bollard(C, f"Bollard{k}", -7.0 + k * 2.0, -4.6)
    # club booths: cats, silat (left), debate, adventure (right); names are Label3Ds in the .tscn
    cats, silat, debate, adventure = [tent(C, f"Tent{k}", *g(gx, gz), colour=c, turn=t) for k, (gx, gz, c, t) in enumerate(
        [(-4.2, 0.9, "peach", 90), (-4.25, -3.9, "rose", 90), (4.2, 0.9, "denim", -90), (4.15, -3.85, "leaf", -90)])]
    for k, m in enumerate(("teal", "gold")):  # food bowls beside the kitten
        cyl(f"CatBowl{k}", 0.13, 0.07, (*cats(0.95 - k * 0.32, -0.1), 0.81), m, C, bevel=0.02, r2=0.16, verts=12)
    def trophy(n, p):
        cyl(n + "Base", 0.09, 0.06, (*p, 0.81), "walnut", C, bevel=0.01, verts=12)
        cyl(n + "Stem", 0.025, 0.12, (*p, 0.87), "gold", C, bevel=0, verts=8)
        cyl(n + "Cup", 0.05, 0.17, (*p, 0.97), "gold", C, bevel=0.01, r2=0.11, verts=12)
    trophy("SilatTrophy", silat(-0.9, -0.1)); trophy("DebateTrophy", debate(0.9, -0.1))
    box("SilatUniform", (0.42, 0.34, 0.1), (*silat(0.85, -0.2), 0.81), "ink", C, bevel=0.03, rot=(0, 0, 90))
    box("SilatSash", (0.1, 0.36, 0.12), (*silat(0.85, -0.2), 0.81), "gold", C, bevel=0.01, rot=(0, 0, 90))
    cyl("MicBase", 0.09, 0.03, (*debate(-0.85, -0.25), 0.81), "ink", C, bevel=0.01, verts=12)
    cyl("MicStand", 0.015, 0.32, (*debate(-0.85, -0.25), 0.84), "ink", C, bevel=0, verts=6)
    ball("MicHead", 0.06, (*debate(-0.85, -0.25), 1.18), "ink", C, u=10, v=8)
    cyl("MiniTent", 0.3, 0.32, (*adventure(-0.85, -0.2), 0.81), "orange", C, bevel=0.01, r2=0.02, verts=4)
    kerb(C, "Kerb", -5.35)
    # mosque back facade with arched windows, lattice panels and a small teal-roofed porch + banner screen
    box("MosqueBack", (22, 3.0, 9.0), (0, 11.5, 0), "cream", C, bevel=0.1)
    box("MosqueBack-colonly", (22, 3.0, 9.0), (0, 11.5, 0), "stone", C, bevel=0)
    box("MosqueBackBand", (22.4, 3.3, 0.5), (0, 11.5, 4.2), "roofteal", C, bevel=0.08)
    for i in range(9):
        x = -9.0 + i * 2.25
        if abs(x) < 1.5:
            continue
        box(f"BackWin{i}", (1.0, 0.1, 1.6), (x, 9.95, 1.4), "glass", C, bevel=0.03)
        ball(f"BackWinHead{i}", 0.5, (x, 9.97, 3.0), "glass", C, scale=(1, 0.1, 0.8), u=12, v=6)
        box(f"BackLattice{i}", (1.2, 0.08, 1.4), (x, 9.95, 5.6), "warmwhite", C, bevel=0.02)
    box("Porch", (4.0, 2.4, 3.0), (0, 9.2, 0), "cream", C, bevel=0.08)
    hip_roof(C, "PorchRoof", 0, 9.2, 3.0, 4.0, 2.4, 1.0)
    box("PorchDoor", (1.8, 0.1, 2.2), (0, 7.96, 0), "walnut", C, bevel=0.04)
    box("BannerScreen", (2.4, 0.12, 1.1), (0, 7.9, 3.3), "denim", C, bevel=0.04)
    box("BannerStripe", (2.0, 0.06, 0.25), (0, 7.82, 3.75), "gold", C, bevel=0.01, chunk=False)
    teal_dome(O, 0, 15.5, r=3.6, base=9.0, gap=7.0)
    block(C, "DormR", 15.0, 5.0, 8.0, 14.0, 9.0, face="-x", floors=3, arcade=True, balconies=True)
    block(C, "DormL", -15.0, 6.0, 8.0, 12.0, 8.0, face="+x", floors=3, balconies=True)
    surroundings(O, -19, 19, -9, 18, 22, skyline=False)

L2_NEW = {"left_side_mosque": r_left_side_mosque, "shas_prayer_hall": r_shas_prayer_hall,
          "kulliyyah_hall": r_kulliyyah_hall, "behind_masjid_courtyard": r_behind_masjid_courtyard}

def flat_decals(*cols):
    """Unbevelled boxes (paving, saf lines, inlays) keep hard edges: smooth shading bends their
    normals across the thin sides and shows as a dark gradient on the top face."""
    for col in cols:
        for o in col.all_objects:
            if o.type == 'MESH' and not o.modifiers and len(o.data.polygons) == 6:
                for p in o.data.polygons:
                    p.use_smooth = False

def build_l2(only=None):
    _use_scene(); out = {}
    for name, fn in L2_NEW.items():
        if only and name not in only:
            continue
        C, O = coll("EX_" + name), coll("EX_" + name + "_outside")
        fn(C, O)
        flat_decals(C, O)
        out[name] = finish(name, C, O)
    bpy.ops.wm.save_as_mainfile(filepath=PROJECT + "art/src/batch.blend")
    return out
