# TraitDeck L2 remodels of existing rooms from the location reference photos. Blender 5.2.
# Run inside Blender with art/src/batch.blend open:
#   exec(open(<this file>).read()); build_remodels(["shas_foyer", ...])   # or build_remodels() for all
# Each room keeps its old footprint and floor height, so the spawn, waypoint and story nodes in its
# .tscn stay valid (a few are moved next to the wall prop the photo shows; see the .tscn diffs).
# mo_office, cafe and musolla replace the imported-old-glb upgrades from build_rooms.py; their floor
# top stays at z = 0.1 (FLOOR_TOP), everything else uses z = 0. Blender (x, y, z) = Godot (x, -z, y).
import bpy, math, os
SRC = r"G:/IIUM Docs/Year 3/Sem 2/FYP 1/trait-deck/art/src"
exec(open(os.path.join(SRC, "build_l2_rooms.py")).read())

PAL.update({"slate": "6F86A6", "granite": "C49A8A", "maroon": "8E3B3B", "khaki": "C8B98A", "lime": "8FD14F", "red": "D93A3A"})
FLOOR_TOP = {"mo_office": 0.1, "cafe": 0.1, "musolla": 0.1}

def arch_y(C, name, x, cy, z0, span, rise, thick=0.25, depth=0.4, m="cream", n=9, pointed=False):
    """arch() turned 90 degrees: spans along Y (Godot Z), depth along X."""
    ry, rz = span / 2, rise
    seg = math.pi * (ry + rz) / 2 / n * 1.18
    for i in range(n):
        t = math.pi * (i + 0.5) / n
        py, pz = cy - ry * math.cos(t), z0 + rz * math.sin(t)
        if pointed:
            pz += rz * 0.25 * (1 - abs(math.cos(t))) ** 2
        ang = math.atan2(rz * math.cos(t), ry * math.sin(t))
        box(f"{name}{i}", (depth, seg, thick), (x, py, pz - thick / 2), m, C, bevel=0.03, rot=(math.degrees(ang), 0, 0), chunk=False)

def floor_tiles(C, x0, x1, z0, z1, top, base_m, line_m, step=0.6):
    """Plain tiled floor (Floor mesh + grout grid) between Godot x0..x1, z0..z1."""
    w, d = x1 - x0, z1 - z0
    cx, cy = (x0 + x1) / 2, -(z0 + z1) / 2
    box("Floor-colonly", (w, d, 0.1), (cx, cy, top - 0.1), "stone", C, bevel=0)
    box("Floor", (w, d, 0.12), (cx, cy, top - 0.12), base_m, C, bevel=0.02)
    grout(C, "Grout", x0, x1, -z1, -z0, top, step=step, m=line_m)

def walls4(C, x0, x1, z0, z1, h, m, top=0.0, t=0.4):
    """Four walls with -colonly collision; the one nearest the camera (+Z) is cut away by interior mode."""
    w, d = x1 - x0, z1 - z0
    cx, cy = (x0 + x1) / 2, -(z0 + z1) / 2
    for n, sz, lc in [("Back", (w + 2 * t, t, h), (cx, -z0 + t / 2, top)), ("Front", (w + 2 * t, t, h), (cx, -z1 - t / 2, top)),
                      ("L", (t, d, h), (x0 - t / 2, cy, top)), ("R", (t, d, h), (x1 + t / 2, cy, top))]:
        box(f"Wall{n}-colonly", sz, lc, "stone", C, bevel=0)
        box(f"Wall{n}", sz, lc, m, C, bevel=0.05)

def door(C, name, x, y, w=1.6, h=2.3, m="walnut", along="x", panels=True):
    sz = (w, 0.12, h) if along == "x" else (0.12, w, h)
    box(name, sz, (x, y, 0), m, C, bevel=0.04)
    if panels:
        for s in (-1, 1):
            for k, z in enumerate((0.3, 1.3)):
                if along == "x":
                    box(f"{name}Panel{s}{k}", (w / 2 - 0.25, 0.05, 0.8), (x + s * w / 4, y - 0.07, z), "oak", C, bevel=0.02, chunk=False)
                else:
                    box(f"{name}Panel{s}{k}", (0.05, w / 2 - 0.25, 0.8), (x - 0.07 * (1 if x > 0 else -1), y + s * w / 4, z), "oak", C, bevel=0.02, chunk=False)

def wall_board(C, name, x, y, along="x", m="oak", frame="walnut", w=1.8, h=1.1, z=1.0):
    """Cork / poster board fixed to a wall, with pinned papers."""
    sz, fsz = ((w, 0.06, h), (w + 0.12, 0.08, h + 0.12)) if along == "x" else ((0.06, w, h), (0.08, w + 0.12, h + 0.12))
    box(name + "Frame", fsz, (x, y, z - 0.06), frame, C, bevel=0.02)
    box(name, sz, (x, y, z), m, C, bevel=0.01, chunk=False)
    for k, c in enumerate(("warmwhite", "gold", "rose", "denim")):
        off = -w / 2 + 0.3 + k * (w - 0.5) / 3
        p = (x + off, y - 0.05, z + 0.25 + 0.15 * (k % 2)) if along == "x" else (x - 0.05 * (1 if x > 0 else -1), y + off, z + 0.25 + 0.15 * (k % 2))
        box(f"{name}Paper{k}", (0.3, 0.02, 0.38) if along == "x" else (0.02, 0.3, 0.38), p, c, C, bevel=0.005, chunk=False)

def shoes(C, name, x, y, n=6, spread=3.0, seed=1):
    import random
    rnd = random.Random(seed)
    for k in range(n):
        px, py = x + rnd.uniform(-spread, spread), y + rnd.uniform(-0.4, 0.4)
        c = ("ink", "denim", "walnut", "warmwhite")[k % 4]
        for s in (-1, 1):
            box(f"{name}{k}{s}", (0.11, 0.26, 0.08), (px + s * 0.08, py, 0), c, C, bevel=0.03, rot=(0, 0, rnd.uniform(-25, 25)))

def lantern(C, name, x, y, z):
    cyl(name + "Chain", 0.015, 1.2, (x, y, z + 0.5), "ink", C, bevel=0, verts=6)
    cyl(name, 0.22, 0.5, (x, y, z), "glass", C, bevel=0.02, verts=6)
    cyl(name + "Cap", 0.27, 0.12, (x, y, z + 0.5), "gold", C, bevel=0.03, r2=0.1, verts=6)
    cyl(name + "Base", 0.24, 0.06, (x, y, z - 0.04), "gold", C, bevel=0.02, verts=6)

def palm(C, name, x, y, s=1.0):
    cyl(name + "Trunk", 0.15 * s, 5.0 * s, (x, y, 0), "oak", C, bevel=0.02, r2=0.12 * s, verts=8)
    for k in range(7):
        a = k / 7 * 360
        box(f"{name}Leaf{k}", (1.6 * s, 0.35 * s, 0.06), (x + 0.7 * s * math.cos(math.radians(a)), y + 0.7 * s * math.sin(math.radians(a)), 4.9 * s),
            "leaf" if k % 2 else "sage", C, bevel=0.03, rot=(0, 20, a))

def gang_chairs(C, name, x, y, n=4, m="stone", frame="ink"):
    """Row of linked metal waiting chairs facing -Y (Godot +Z is behind them)."""
    box(name + "Beam", (n * 0.6, 0.1, 0.08), (x, y, 0.3), frame, C, bevel=0.02)
    for k in range(n):
        px = x - n * 0.3 + 0.3 + k * 0.6
        box(f"{name}Seat{k}", (0.52, 0.5, 0.07), (px, y, 0.42), m, C, bevel=0.03)
        box(f"{name}Back{k}", (0.52, 0.06, 0.5), (px, y + 0.25, 0.48), m, C, bevel=0.03, rot=(-10, 0, 0))
    for s in (-1, 1):
        box(f"{name}Leg{s}", (0.06, 0.45, 0.42), (x + s * (n * 0.3 - 0.1), y, 0), frame, C, bevel=0.01)

def fiber_table(C, name, x, y, top="gold", stools=("teal", "rose", "leaf", "gold")):
    """Mahallah cafe fibreglass table on a black frame with four round stools."""
    box(name + "Frame", (1.5, 0.1, 0.65), (x, y, 0), "ink", C, bevel=0.02)
    box(name + "Top", (1.5, 0.75, 0.06), (x, y, 0.68), top, C, bevel=0.03)
    for k, (sx, sy) in enumerate([(-0.5, -0.6), (0.5, -0.6), (-0.5, 0.6), (0.5, 0.6)]):
        cyl(f"{name}StoolLeg{k}", 0.03, 0.42, (x + sx, y + sy, 0), "ink", C, bevel=0, verts=6)
        cyl(f"{name}Stool{k}", 0.19, 0.06, (x + sx, y + sy, 0.42), stools[k % len(stools)], C, bevel=0.02, verts=12)

def slat_planter(C, name, x, y, w, d, h=0.95):
    """Low slatted timber partition with a hedge on top (cafe island)."""
    box(name, (w, d, h), (x, y, 0), "oak", C, bevel=0.03)
    for k in range(int(max(w, d) / 0.25)):
        if w >= d:
            box(f"{name}Slat{k}", (0.04, d + 0.02, h - 0.1), (x - w / 2 + 0.12 + k * 0.25, y, 0.05), "walnut", C, bevel=0, chunk=False)
        else:
            box(f"{name}Slat{k}", (w + 0.02, 0.04, h - 0.1), (x, y - d / 2 + 0.12 + k * 0.25, 0.05), "walnut", C, bevel=0, chunk=False)
    box(name + "Hedge", (w - 0.1, d - 0.1, 0.25), (x, y, h), "leaf", C, bevel=0.1, seg=3)

def stall(C, name, x, y, w=4.0, sign="walnut", accent="rose"):
    """Food stall: wooden counter, glass display, dark sign band with coloured menu boards (no text)."""
    box(name, (w, 0.8, 1.0), (x, y, 0), "oak", C, bevel=0.04)
    box(name + "Top", (w + 0.1, 0.9, 0.06), (x, y, 1.0), "warmwhite", C, bevel=0.02)
    box(name + "Display", (w * 0.4, 0.5, 0.45), (x - w * 0.2, y, 1.06), "glass", C, bevel=0.03)
    box(name + "Back", (w, 0.2, 2.6), (x, y + 1.2, 0), "cream", C, bevel=0.04)
    box(name + "Sign", (w + 0.2, 0.25, 0.7), (x, y + 0.2, 2.5), sign, C, bevel=0.04)
    for k in range(3):
        box(f"{name}Menu{k}", (0.5, 0.05, 0.4), (x - w / 2 + 0.6 + k * 0.7, y + 0.06, 2.65), (accent, "gold", "peach")[k], C, bevel=0.01, chunk=False)
    for s in (-1, 1):
        box(f"{name}Post{s}", (0.15, 0.15, 2.5), (x + s * (w / 2), y + 0.2, 0), "oak", C, bevel=0.03)

def cafe_pillar(C, name, x, y, h=4.6):
    """White square pillar with maroon inlay strips and a maroon capital (cafe)."""
    box(name, (0.7, 0.7, h), (x, y, 0), "warmwhite", C, bevel=0.05)
    box(name + "Base", (0.85, 0.85, 0.25), (x, y, 0), "stone", C, bevel=0.04)
    for s in (-1, 1):
        box(f"{name}InlayX{s}", (0.18, 0.04, h - 1.4), (x, y + s * 0.36, 0.8), "maroon", C, bevel=0.01, chunk=False)
        box(f"{name}InlayY{s}", (0.04, 0.18, h - 1.4), (x + s * 0.36, y, 0.8), "maroon", C, bevel=0.01, chunk=False)
    box(name + "Cap", (0.95, 0.95, 0.25), (x, y, h), "maroon", C, bevel=0.05)

def fret_arch(C, name, x0, x1, y, z0, rise=1.4):
    """Maroon arch with lattice fretwork above it, spanning between two pillars along X."""
    arch(C, name, (x0 + x1) / 2, y, z0, x1 - x0, rise, thick=0.18, depth=0.2, m="maroon", n=8)
    span = x1 - x0
    for k in range(int(span / 0.6)):
        box(f"{name}Fret{k}", (0.05, 0.08, 1.2), (x0 + 0.3 + k * 0.6, y, z0 + rise - 0.2), "maroon", C, bevel=0, chunk=False, rot=(0, 40 if k % 2 else -40, 0))
    box(name + "Beam", (span, 0.25, 0.25), ((x0 + x1) / 2, y, z0 + rise + 0.9), "maroon", C, bevel=0.04)

def lattice_panel(C, name, x, y, along="x", z=1.6, s=1.1):
    """White square panel with a walnut diamond-in-square motif (mo_office walls)."""
    if along == "x":
        box(name, (s, 0.05, s), (x, y, z), "warmwhite", C, bevel=0.01)
        box(name + "Ring", (s * 0.8, 0.07, s * 0.8), (x, y, z + s * 0.1), "walnut", C, bevel=0.01, chunk=False)
        box(name + "Inner", (s * 0.6, 0.09, s * 0.6), (x, y, z + s * 0.2), "warmwhite", C, bevel=0.01, chunk=False)
        box(name + "Diamond", (s * 0.42, 0.1, s * 0.42), (x, y, z + s * 0.2), "walnut", C, bevel=0.01, chunk=False, rot=(0, 45, 0))
    else:
        box(name, (0.05, s, s), (x, y, z), "warmwhite", C, bevel=0.01)
        box(name + "Ring", (0.07, s * 0.8, s * 0.8), (x, y, z + s * 0.1), "walnut", C, bevel=0.01, chunk=False)
        box(name + "Inner", (0.09, s * 0.6, s * 0.6), (x, y, z + s * 0.2), "warmwhite", C, bevel=0.01, chunk=False)
        box(name + "Diamond", (0.1, s * 0.42, s * 0.42), (x, y, z + s * 0.2), "walnut", C, bevel=0.01, chunk=False, rot=(45, 0, 0))

# ---------------------------------------------------------------- remodels (new-style rooms: floor top 0)
def m_shas_foyer(C, O):
    """SHAS foyer: slate-blue tiled hall, red shoes-off line with everyone's shoes behind it, three
    booths each with a roped queue lane, then marble steps up to a platform with carved double doors,
    sandstone pillars, big arches onto the plaza, lanterns, water table, notice board (user's plan, 2026-12-22)."""
    BACK = -15.0  # Godot z of the back wall; the steps run from z -10 to -12.4
    TOP = 0.75    # door platform height
    floor_tiles(C, -9, 9, BACK, 5, 0.0, "slate", "tile", step=0.8)
    box("TileBand", (18, 0.3, 0.008), (0, -3.9, 0.0), "tile", C, bevel=0, chunk=False)
    box("ShoesLine", (17.6, 0.12, 0.012), (0, -2.6, 0.0), "rose", C, bevel=0, chunk=False)
    for k in range(3):  # three clusters so the pairs don't pile up
        shoes(C, f"Shoe{k}", -5.6 + k * 5.6, -3.15, n=7, spread=2.5, seed=3 + k)
    for i in range(5):  # marble steps up to the door platform
        z0 = -10.0 - i * 0.6
        box(f"Step{i}", (18, z0 - BACK, TOP / 5 * (i + 1)), (0, -(z0 + BACK) / 2, 0), "warmwhite" if i % 2 else "cream", C, bevel=0.03)
    box("WallBack-colonly", (18.8, 0.4, 7.5), (0, 0.2 - BACK, 0), "stone", C, bevel=0)
    box("WallBack", (18.8, 0.4, 7.5), (0, 0.2 - BACK, 0), "stone", C, bevel=0.06)
    box("WallBackSkirt", (18, 0.08, 0.6), (0, -BACK - 0.03, TOP), "warmwhite", C, bevel=0.02)
    for z in (4.4, 6.6):
        box(f"WallBackBand{z}", (19.0, 0.5, 0.3), (0, 0.15 - BACK, z), "cream", C, bevel=0.05)
    for k in range(6):  # dark gallery openings above the doors
        box(f"Gallery{k}", (2.0, 0.06, 1.5), (-7.25 + k * 2.9, -BACK - 0.02, 4.9), "ink", C, bevel=0.01, chunk=False)
    before = set(C.objects)
    for k, x in enumerate((-6.0, 0.0, 6.0)):
        for s in (-1, 1):
            door(C, f"Door{k}{s}", x + s * 0.85, -BACK - 0.05, w=1.65, h=2.7)
        box(f"DoorFrame{k}", (3.8, 0.14, 0.2), (x, -BACK - 0.05, 2.75), "cream", C, bevel=0.03)
    for k, x in enumerate((-3.0, 3.0)):
        box(f"WallLamp{k}", (0.18, 0.2, 0.3), (x, -BACK - 0.1, 2.3), "ink", C, bevel=0.04)
    for o in set(C.objects) - before:
        o.location.z += TOP
    for k, (bx, c) in enumerate([(-4.0, "denim"), (0.0, "gold"), (4.0, "lilac")]):  # booths
        x, y = g(bx, -7.0)
        box(f"Booth{k}Counter", (2.6, 0.8, 1.0), (x, y, 0), c, C, bevel=0.06)
        box(f"Booth{k}Top", (2.8, 0.95, 0.08), (x, y, 1.0), "oak", C, bevel=0.03)
        box(f"Booth{k}Sign", (2.8, 0.15, 0.65), (x, 9.05, 2.45), "warmwhite", C, bevel=0.05)
        box(f"Booth{k}SignBand", (2.85, 0.16, 0.12), (x, 9.05, 2.45), c, C, bevel=0.03)
        for s in (-1, 1):
            cyl(f"Booth{k}Pole{s}", 0.05, 2.5, (x + s * 1.3, 9.05, 0), "walnut", C, bevel=0.01, verts=8)
        box(f"Booth{k}Screen", (0.5, 0.05, 0.35), (x + 0.8, y + 0.1, 1.08), "ink", C, bevel=0.02, rot=(-15, 0, 0))
    zs = [-5.6, -4.7, -3.8, -2.9, -2.0, -1.1, -0.2]  # queue stanchions down both sides of each lane
    for lane, bx in enumerate((-4.0, 0.0, 4.0)):
        for s in (-1, 1):
            for k, z in enumerate(zs):
                gap = bx == 0.0 and s == 1  # the opening the queue cutter slips through
                if gap and z == -3.8:
                    continue
                x, y = g(bx + s * 0.95, z)
                n = f"{lane}{s}{k}"
                cyl(f"StanchionBase{n}", 0.16, 0.05, (x, y, 0), "copper", C, bevel=0.015, verts=12)
                cyl(f"Stanchion{n}", 0.04, 0.9, (x, y, 0.05), "copper", C, bevel=0.01, verts=8)
                ball(f"StanchionTop{n}", 0.06, (x, y, 0.97), "gold", C, u=8, v=6)
                if k and not (gap and z == -2.9):
                    cyl(f"Rope{n}", 0.025, 0.9, (x, y, 0.88), "rose", C, bevel=0, verts=6, rot=(-90, 0, 0))
    # left side: huge arches open onto the plaza; right side: sandstone wall
    for k, (z0, z1) in enumerate([(-14.6, -9.4), (-8.6, -3.2), (-2.4, 3.6)]):
        y0, y1 = -z1, -z0
        for e, y in enumerate((y0, y1)):  # a pier at each end of the arch
            box(f"WallLPier{k}{e}", (0.9, 0.9, 7.5), (-9.2, y, 0), "stone", C, bevel=0.06)
        arch_y(C, f"PlazaArch{k}", -9.2, (y0 + y1) / 2, 4.6, y1 - y0 - 0.9, 2.2, thick=0.6, depth=0.9, m="stone", n=11)
    box("WallLTop", (0.9, 20.6, 1.4), (-9.2, 4.8, 6.6), "stone", C, bevel=0.06)
    box("WallLPierFront", (0.9, 0.9, 7.5), (-9.2, -4.8, 0), "stone", C, bevel=0.06)
    box("WallR-colonly", (0.4, 20.4, 7.5), (9.2, 5.0, 0), "stone", C, bevel=0)
    box("WallR", (0.4, 20.4, 7.5), (9.2, 5.0, 0), "stone", C, bevel=0.06)
    for i in range(12):  # diamond lattice relief high on the right wall
        for j in range(2):
            box(f"LatticeR{i}{j}", (0.06, 0.9, 0.9), (8.97, -3.0 + i * 1.3, 5.2 + j * 1.0), "cream", C, bevel=0.01, chunk=False, rot=(45, 0, 0))
    for k, gz in enumerate((-10.6, -4.2, 0.8)):  # sandstone pillars: beside the steps and inside the hall
        for s in (-1, 1):
            x, y = g(s * 7.6, gz)
            box(f"Pillar{s}{k}", (1.1, 1.1, 7.0), (x, y, 0), "stone", C, bevel=0.06)
            box(f"PillarSkirt{s}{k}", (1.16, 1.16, 0.6 if gz > -10 else 1.2), (x, y, 0), "warmwhite", C, bevel=0.04)
    for k, (gx, gz) in enumerate([(-4.0, -9.2), (4.0, -9.2)]):  # behind the booths, clear of the camera
        lantern(C, f"Lantern{k}", *g(gx, gz), 4.4)
    wall_board(C, "NoticeR", 8.96, -1.0, along="y", m="maroon", frame="walnut", w=1.6, h=1.0, z=1.2)
    box("ShoeRack", (0.45, 2.0, 0.9), (8.7, 2.8, 0), "walnut", C, bevel=0.03)
    for i in range(3):
        box(f"ShoeRackShelf{i}", (0.42, 1.95, 0.04), (8.7, 2.8, 0.25 + i * 0.3), "oak", C, bevel=0.01, chunk=False)
    cyl("Bin", 0.25, 0.75, (*g(8.4, -6.2), 0), "ink", C, bevel=0.04, verts=10)
    x, y = g(6.55, 0.7)  # refreshment table with water dispensers against the pillar; the electrolyte sachet lies on it
    box("WaterTable", (0.8, 1.8, 0.75), (x, y, 0), "warmwhite", C, bevel=0.04)
    box("WaterTable-colonly", (0.8, 1.8, 0.75), (x, y, 0), "warmwhite", C, bevel=0)
    for k, dy in enumerate((0.0, 0.6)):
        box(f"Dispenser{k}", (0.4, 0.4, 0.6), (x + 0.1, y + dy, 0.75), "denim", C, bevel=0.05)
        cyl(f"DispenserJug{k}", 0.16, 0.4, (x + 0.1, y + dy, 1.35), "glass", C, bevel=0.04, verts=12)
    for k in range(4):
        cyl(f"Cup{k}", 0.04, 0.1, (x - 0.25, y + 0.15 + k * 0.12, 0.75), "warmwhite", C, bevel=0, verts=8)
    # notice board by the left pillar, turned to face into the hall (+X)
    x, y = g(-6.75, 0.55)
    for s in (-1, 1):
        cyl(f"PrayerBoardPost{s}", 0.06, 1.7, (x, y + s * 1.3, 0), "teal", C, bevel=0.02, verts=8)
    box("PrayerBoardFrame", (0.1, 2.8, 1.2), (x, y, 0.6), "teal", C, bevel=0.04)
    box("PrayerBoardPanel", (0.06, 2.6, 1.0), (x + 0.04, y, 0.7), "warmwhite", C, bevel=0.02)
    for k, c in enumerate(("gold", "leaf", "denim", "rose")):
        box(f"PrayerBoardStrip{k}", (0.02, 1.1, 0.12), (x + 0.075, y - 0.6, 1.45 - k * 0.2), c, C, bevel=0.01, chunk=False)
        box(f"PrayerBoardPaper{k}", (0.02, 0.45, 0.35), (x + 0.075, y + 0.35 + 0.55 * (k % 2), 0.8 + 0.42 * (k // 2)), ("peach", "gold", "rose", "denim")[k], C, bevel=0.005, chunk=False)
    # the plaza seen through the arches: paving, palms, the small domed pavilion
    box("Plaza", (14, 22, 0.05), (-17, 4.0, -0.05), "stone", O, bevel=0, chunk=False)
    paving(O, "PlazaPaver", -24, -10, -7, 15)
    for k, y in enumerate((-4.0, 2.0, 8.0)):
        palm(O, f"Palm{k}", -13.0, y, 1.1)
    for s in (-1, 1):
        cyl(f"PavilionCol{s}", 0.18, 3.0, (-19.0 + s * 1.4, 4.0, 0), "warmwhite", O, bevel=0.03, verts=10)
        cyl(f"PavilionColB{s}", 0.18, 3.0, (-19.0, 4.0 + s * 1.4, 0), "warmwhite", O, bevel=0.03, verts=10)
    box("PavilionRing", (3.6, 3.6, 0.4), (-19.0, 4.0, 3.0), "roofteal", O, bevel=0.08)
    ball("PavilionDome", 1.5, (-19.0, 4.0, 3.4), "roofteal", O, scale=(1, 1, 0.9), u=20, v=10)
    block(O, "PlazaBlock", -24.0, 4.0, 6.0, 14.0, 8.0, face="+x", floors=3, arcade=True)

def m_mosque_walkway(C, O):
    """Shaded mosque walkway: granite pillars and pointed cream arches across a mosaic-floored arcade,
    white window wall behind, panel ceiling; plaza paving in front with bushes, a railing with
    a bench in front of it and a trash bin by the left pillar (user's plan, 2026-12-23)."""
    box("Floor-colonly", (18, 14, 0.1), (0, 2.0, -0.1), "stone", C, bevel=0)
    box("Floor", (18.3, 7.0, 0.12), (0, -1.6, -0.12), "stone", C, bevel=0.03)  # plaza part (z -1.4..5)
    paving(C, "Paver", -9, 9, -5, 1.6)
    box("WalkFloor", (18.3, 6.8, 0.12), (0, 5.2, -0.12), "tile", C, bevel=0.02)  # arcade part (z -8.4..-1.6)
    for k in range(7):  # blue star mosaics + rose border bands
        x = -7.5 + k * 2.5
        for a in (0, 45):
            box(f"Star{k}{a}", (0.9, 0.9, 0.012), (x, 5.0, 0.0), "denim", C, bevel=0, chunk=False, rot=(0, 0, a))
            box(f"StarCore{k}{a}", (0.6, 0.6, 0.016), (x, 5.0, 0.0), "tile", C, bevel=0, chunk=False, rot=(0, 0, a))
    for y in (2.0, 8.1):
        box(f"Border{y}", (18, 0.22, 0.012), (0, y, 0.0), "paver", C, bevel=0, chunk=False)
    box("Drain", (18, 0.35, 0.012), (0, 1.55, 0.0), "ink", C, bevel=0, chunk=False)
    # white window wall at the back
    box("WallBack-colonly", (18.6, 0.4, 4.4), (0, 8.6, 0), "stone", C, bevel=0)
    box("WallBack", (18.6, 0.4, 4.4), (0, 8.6, 0), "warmwhite", C, bevel=0.05)
    box("WallBackSkirt", (18.4, 0.08, 0.25), (0, 8.38, 0), "paver", C, bevel=0.02)
    for k in range(6):
        x = -7.0 + k * 2.8
        box(f"Window{k}", (1.3, 0.1, 2.0), (x, 8.38, 0.9), "ink", C, bevel=0.03)
        box(f"WindowGlass{k}", (1.1, 0.06, 1.8), (x, 8.33, 1.0), "glass", C, bevel=0.02)
        for i in range(3):
            box(f"WindowBar{k}{i}", (0.04, 0.08, 1.8), (x - 0.35 + i * 0.35, 8.31, 1.0), "ink", C, bevel=0, chunk=False)
        box(f"WallLamp{k}", (0.15, 0.15, 0.25), (x + 1.3, 8.35, 2.6), "gold", C, bevel=0.03)
    # granite pillars along the plaza edge, pointed arches across the arcade, panel ceiling
    for k in range(7):
        x = -9.0 + k * 3.0
        box(f"Pillar{k}", (0.75, 0.75, 3.6), (x, 1.85, 0), "granite", C, bevel=0.04)
        box(f"PillarBase{k}", (0.82, 0.82, 0.2), (x, 1.85, 0), "paver", C, bevel=0.03)
        box(f"PillarBand{k}", (0.8, 0.8, 0.06), (x, 1.85, 1.6), "warmwhite", C, bevel=0.01, chunk=False)
        arch_y(C, f"ArchX{k}", x, 5.2, 2.4, 6.4, 1.3, thick=0.28, depth=0.45, m="cream", n=9, pointed=True)
    box("Beam", (18.6, 0.5, 0.45), (0, 1.85, 3.6), "cream", C, bevel=0.05)
    box("Ceiling", (18.6, 7.2, 0.15), (0, 5.2, 4.05), "warmwhite", C, bevel=0.03)
    # plaza: bushes, low green railing segment, stone bench, kitten spot, sign
    for k, (gx, gz) in enumerate([(-6.2, 3.0), (6.0, 3.2)]):
        box(f"BushBed{k}", (3.4, 1.4, 0.35), (*g(gx, gz), 0), "stone", C, bevel=0.04)
        box(f"Bush{k}", (3.2, 1.2, 0.55), (*g(gx, gz), 0.35), "leaf", C, bevel=0.2, seg=3)
    hedge_row(C, "HedgeFront", -4.7, x0=-9, x1=9)
    x0 = 3.4
    for i in range(5):
        cyl(f"RailPost{i}", 0.04, 0.8, (x0 + i * 0.9, 1.3, 0), "teal", C, bevel=0, verts=6)
    box("RailTop", (3.8, 0.06, 0.06), (x0 + 1.8, 1.3, 0.8), "teal", C, bevel=0.02)
    box("RailMid", (3.8, 0.04, 0.04), (x0 + 1.8, 1.3, 0.4), "teal", C, bevel=0.01)
    x, y = g(5.3, -0.75)
    box("BenchSeat", (1.7, 0.55, 0.14), (x, y, 0.4), "stone", C, bevel=0.05)
    for s in (-1, 1):
        box(f"BenchLeg{s}", (0.25, 0.45, 0.4), (x + s * 0.6, y, 0), "stone", C, bevel=0.05)
    x, y = g(-5.95, -0.95)
    cyl("TrashBin", 0.3, 0.8, (x, y, 0.04), "teal", C, bevel=0.03, r2=0.34, verts=20)
    cyl("TrashBinFoot", 0.27, 0.05, (x, y, 0), "ink", C, bevel=0.01, verts=20)
    cyl("TrashBinRim", 0.37, 0.08, (x, y, 0.82), "ink", C, bevel=0.02, verts=20)
    ball("TrashBinLid", 0.34, (x, y, 0.88), "teal", C, scale=(1, 1, 0.45), u=20, v=10)
    box("TrashBinFlap", (0.32, 0.03, 0.14), (x, y - 0.29, 0.92), "ink", C, bevel=0.01, chunk=False, rot=(-20, 0, 0))
    box("TrashBinLabel", (0.2, 0.02, 0.2), (x, y - 0.325, 0.42), "warmwhite", C, bevel=0.01, chunk=False)
    x, y = g(-3.0, -6.6)
    sign_board(C, "WalkwaySign", x, y, panel="warmwhite", frame="walnut", strips=("teal",))
    teal_dome(O, 1.0, 19.0, r=4.0, base=7.0, gap=7.5)
    block(O, "BlockBehind", -11.0, 13.0, 9.0, 5.0, 8.0, face="-y", floors=3, balconies=True)
    surroundings(O, -9.5, 9.5, -5.5, 9.0, 31, skyline=False)

def m_kulliyyah_courtyard(C, O):
    """Kulliyyah courtyard (ECONS/CELPAD): concrete plaza, octagonal grass planters with trees, brick strip,
    covered walkway with square pillars and a blind-arch wall, gazebo on the lawn, fountain, signpost,
    stairs to level 2 with blue signs, faculty blocks with balconies."""
    shell(C, "stone", "grout", 1.5)
    for k in range(18):  # brick-paver strip
        box(f"Brick{k}", (0.95, 0.5, 0.012), (-8.5 + k * 1.0, -1.2, 0.0), "paver" if k % 2 else "terracotta", C, bevel=0, chunk=False)
    box("Lawn", (4.0, 4.6, 0.06), (-7.0, -3.0, 0.0), "grass", C, bevel=0.02, chunk=False)
    for k, (gx, gz, t) in enumerate([(-6.2, -6.8, True), (-6.2, -1.75, False), (0.4, -7.3, True), (4.4, 2.6, False)]):
        x, y = g(gx, gz)
        cyl(f"Octo{k}", 1.2, 0.5, (x, y, 0), "stone", C, bevel=0.05, verts=8)
        cyl(f"OctoGrass{k}", 1.05, 0.06, (x, y, 0.5), "grass", C, bevel=0.02, verts=8)
        if t:
            tree(f"OctoTree{k}", x, y, 1.0, C)
    cyl("Octo3Top-colonly", 1.05, 0.56, (*g(4.4, 2.6), 0), "stone", C, bevel=0, verts=8)  # the umbrella rests on it
    # covered walkway on the right with a blind-arch wall and a drain grate
    box("WallR-colonly", (0.4, 14.4, 5.0), (9.2, 2.0, 0), "stone", C, bevel=0)
    box("WallR", (0.4, 14.4, 5.0), (9.2, 2.0, 0), "cream", C, bevel=0.05)
    for k in range(5):
        y = -3.5 + k * 2.8
        box(f"BlindArch{k}", (0.1, 1.6, 2.4), (8.97, y, 0.2), "stone", C, bevel=0.03)
        ball(f"BlindArchTop{k}", 0.8, (8.97, y, 2.6), "stone", C, scale=(0.12, 1, 0.7), u=12, v=6)
    for k, gz in enumerate((-7.0, -4.2, -1.4, 1.4)):
        box(f"WalkPillar{k}", (0.6, 0.6, 3.4), (*g(7.4, gz), 0), "cream", C, bevel=0.04)
    box("WalkRoof", (2.4, 12.0, 0.3), (8.3, 2.8, 3.4), "roofteal", C, bevel=0.06)
    box("Drain", (0.35, 13.5, 0.012), (8.6, 2.0, 0.0), "ink", C, bevel=0, chunk=False)
    # gazebo on the lawn, fountain, signpost, lamps
    x, y = g(-7.2, 3.4)
    box("GazeboDeck", (2.4, 2.4, 0.25), (x, y, 0), "walnut", C, bevel=0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(f"GazeboPost{sx}{sy}", (0.15, 0.15, 2.4), (x + sx * 1.05, y + sy * 1.05, 0.25), "ink", C, bevel=0.02)
    hip_roof(C, "GazeboRoof", x, y, 2.6, 2.4, 2.4, 1.1, m="ink", over=0.6, top=0.05)
    box("GazeboBench", (2.0, 0.4, 0.4), (x, y + 0.8, 0.25), "walnut", C, bevel=0.03)
    x, y = g(0.1, -1.9)
    cyl("FountainBasin", 1.3, 0.5, (x, y, 0), "stone", C, bevel=0.06, verts=20)
    cyl("FountainWater", 1.1, 0.05, (x, y, 0.47), "denim", C, bevel=0, verts=20)  # just proud of the solid basin
    cyl("FountainStem", 0.2, 1.0, (x, y, 0.5), "stone", C, bevel=0.04, verts=12)
    cyl("FountainBowl", 0.55, 0.2, (x, y, 1.4), "stone", C, bevel=0.05, r2=0.7, verts=16)
    cyl("FountainBowlWater", 0.56, 0.05, (x, y, 1.57), "denim", C, bevel=0, verts=16)
    x, y = g(-3.7, 1.55)
    sign_board(C, "Directory", x, y, panel="warmwhite", frame="teal", strips=("teal", "gold", "rose", "denim", "lilac", "leaf"))
    for k, (gx, gz) in enumerate([(-2.2, 1.6), (3.4, -4.4)]):
        lamp(C, f"Lamp{k}", *g(gx, gz))
    # stairs to IRK level 2 with blue signs, and the faculty blocks
    for i in range(8):
        box(f"Stair{i}", (2.4, 0.4, 0.22 * (i + 1)), (4.8, 8.4 + i * 0.35 - 0.3, 0), "stone", C, bevel=0.02)
    box("StairRail", (0.06, 3.0, 0.06), (3.55, 9.4, 2.4), "denim", C, bevel=0.02, rot=(30, 0, 0))
    for k in range(3):
        box(f"BlueSign{k}", (0.9, 0.06, 0.35), (2.4 + k * 1.2, 9.6, 2.3), "denim", C, bevel=0.02)
    block(C, "FacultyBack", 0.0, 13.0, 22.0, 6.0, 12.0, face="-y", floors=4, arcade=True, balconies=True)
    box("Bridge", (6.0, 2.0, 0.5), (-4.0, 9.8, 4.0), "cream", C, bevel=0.05)
    box("BridgeRail", (6.0, 0.08, 0.8), (-4.0, 8.85, 4.5), "teal", C, bevel=0.02)
    block(O, "FacultyL", -14.5, 2.0, 7.0, 13.0, 11.0, face="+x", floors=4, balconies=True)
    surroundings(O, -11, 11, -5.5, 16, 32, skyline=False)

def m_rain_corridor(C, O):
    """Back-corridor rain path / ECONS tunnel: red-post zinc walkway running away from the camera,
    star-inlaid concrete path, old admin wall with locked doors and a noticeboard on the left,
    stone retaining wall with hedges and croton on the right, the concrete pipe tunnel at the far end."""
    shell(C, "stone", "grout", 1.2)
    box("Path", (4.2, 14.2, 0.04), (0, 2.0, 0.0), "tile", C, bevel=0.01)
    for k in range(4):
        for a in (0, 45):
            box(f"Star{k}{a}", (1.0, 1.0, 0.012), (0, -2.5 + k * 3.2, 0.04), "ink", C, bevel=0, chunk=False, rot=(0, 0, a))
            box(f"StarCore{k}{a}", (0.94, 0.94, 0.016), (0, -2.5 + k * 3.2, 0.04), "tile", C, bevel=0, chunk=False, rot=(0, 0, a))
    for k in range(6):  # red steel posts on plinths, timber trusses, zinc roof
        y = -4.4 + k * 2.6
        for s in (-1, 1):
            box(f"Plinth{s}{k}", (0.45, 0.45, 0.55), (s * 2.0, y, 0), "stone", C, bevel=0.03)
            cyl(f"RedPost{s}{k}", 0.09, 3.1, (s * 2.0, y, 0.55), "maroon", C, bevel=0.02, verts=10)
        box(f"Truss{k}", (4.6, 0.18, 0.2), (0, y, 3.6), "walnut", C, bevel=0.03)
        box(f"TubeLight{k}", (0.9, 0.12, 0.08), (0, y + 1.3, 3.5), "warmwhite", C, bevel=0.02)
    for s in (-1, 1):  # gable: each zinc sheet rises toward the centre ridge (camera stays under the eaves)
        box(f"Zinc{s}", (2.6, 15.0, 0.08), (s * 1.15, 2.0, 3.8), "stone", C, bevel=0.01, rot=(0, s * 10, 0))
        for i in range(10):
            box(f"ZincRib{s}{i}", (2.6, 0.06, 0.06), (s * 1.15, -5.0 + i * 1.5, 3.87), "grout", C, bevel=0, chunk=False, rot=(0, s * 10, 0))
    box("Ridge", (0.3, 15.0, 0.15), (0, 2.0, 4.0), "grout", C, bevel=0.03)
    for k, (gx, gz, r) in enumerate([(-1.5, -3.9, 0.55), (1.45, -1.1, 0.5), (-2.5, -1.9, 0.45), (2.6, -3.2, 0.5), (-1.3, 1.9, 0.5), (0.9, -5.2, 0.6)]):
        cyl(f"Puddle{k}", r, 0.012, (*g(gx, gz), 0.04 if abs(gx) < 2.1 else 0.0), "glass", C, bevel=0, verts=14)
    # left: old admin wing wall with locked doors, noticeboard (hotline) and a maintenance box
    box("WallL-colonly", (0.4, 14.4, 4.2), (-3.6, 2.0, 0), "stone", C, bevel=0)
    box("WallL", (0.4, 14.4, 4.2), (-3.6, 2.0, 0), "cream", C, bevel=0.05)
    box("WallLSkirt", (0.1, 14.2, 0.6), (-3.36, 2.0, 0), "stone", C, bevel=0.02)
    for k, gz in enumerate((-1.0, -7.4)):
        door(C, f"OfficeDoor{k}", -3.38, -gz, w=1.3, h=2.2, along="y")
        box(f"Padlock{k}", (0.06, 0.1, 0.14), (-3.28, -gz + 0.2, 1.1), "gold", C, bevel=0.02)
    wall_board(C, "Noticeboard", -3.36, -0.65, along="y", m="oak", frame="walnut", w=1.6, h=1.0, z=1.1)
    box("MaintenanceBox", (0.35, 0.8, 1.0), (-3.2, 8.4, 0.4), "sage", C, bevel=0.04)
    box("MaintenanceStripe", (0.37, 0.82, 0.12), (-3.2, 8.4, 1.0), "gold", C, bevel=0.02, chunk=False)
    # right: stone retaining wall, hedge and croton bank
    box("RetainR", (0.8, 14.4, 1.0), (3.6, 2.0, 0), "stone", C, bevel=0.06)
    for k in range(14):  # rubble pattern
        box(f"Rubble{k}", (0.05, 0.6, 0.35), (3.18, -4.6 + k * 1.0, 0.2 + 0.3 * (k % 2)), "grout", C, bevel=0.02, chunk=False)
    box("BankR", (5.0, 15.0, 1.2), (6.4, 2.0, 0), "grass", C, bevel=0.2)
    box("HedgeR", (1.0, 14.0, 0.7), (4.4, 2.0, 1.0), "leaf", C, bevel=0.25, seg=3)
    for k in range(9):
        ball(f"CrotonBush{k}", 0.55, (5.6 + 0.4 * (k % 2), -4.5 + k * 1.6, 1.6), "rose" if k % 3 else "peach", C, scale=(1, 1, 0.8), u=12, v=8)
    # far end: concrete pipe tunnel mouth
    cyl("TunnelOuter", 3.0, 7.0, (0, 9.6, 2.1), "stone", C, bevel=0.1, rot=(-90, 0, 0), verts=24)
    cyl("TunnelInner", 2.4, 7.2, (0, 9.5, 2.1), "ink", C, bevel=0, rot=(-90, 0, 0), verts=24)
    box("TunnelGutter", (0.3, 6.0, 0.05), (1.8, 12.0, 0.0), "ink", C, bevel=0, chunk=False)
    for s in (-1, 1):  # headwall framing the pipe mouth (left open in the middle)
        box(f"Headwall{s}", (2.2, 0.6, 5.2), (s * 4.0, 9.3, 0), "stone", C, bevel=0.06)
    box("HeadwallTop", (10.4, 0.6, 0.9), (0, 9.3, 5.1), "stone", C, bevel=0.06)
    box("TunnelBank", (12.0, 6.0, 5.6), (0, 13.6, 0), "grass", C, bevel=0.4)
    surroundings(O, -10, 10, -5.5, 16, 33, skyline=False)

def gang_chairs_y(C, name, x, z0, z1, face, m="stone", frame="ink"):
    """Row of linked chairs along Godot Z from z0 to z1, sitters facing `face` (+1: +X, -1: -X)."""
    n = int(round((z1 - z0) / 0.62)); step = (z1 - z0) / n
    box(name + "Beam", (0.1, z1 - z0, 0.08), (x, -(z0 + z1) / 2, 0.3), frame, C, bevel=0.02)
    for k in range(n):
        y = -(z0 + (k + 0.5) * step)
        box(f"{name}Seat{k}", (0.5, 0.52, 0.07), (x, y, 0.42), m, C, bevel=0.03)
        box(f"{name}Back{k}", (0.06, 0.52, 0.5), (x - face * 0.25, y, 0.48), m, C, bevel=0.03, rot=(0, -10 * face, 0))
    for k, z in enumerate((z0 + 0.15, (z0 + z1) / 2, z1 - 0.15)):
        box(f"{name}Leg{k}", (0.45, 0.06, 0.42), (x, -z, 0), frame, C, bevel=0.01)

def glass_partition(C, name, x, z0, z1):
    """Half-height oak partition along Godot Z with glass above and a white cap."""
    y, d = -(z0 + z1) / 2, z1 - z0
    box(name, (0.14, d, 1.05), (x, y, 0), "oak", C, bevel=0.03)
    box(name + "Glass", (0.06, d - 0.1, 0.85), (x, y, 1.05), "glass", C, bevel=0.01)
    box(name + "Cap", (0.14, d, 0.07), (x, y, 1.9), "warmwhite", C, bevel=0.02)
    box(name + "Post", (0.16, 0.16, 1.97), (x, -z1 + 0.08, 0), "warmwhite", C, bevel=0.02)

def m_iium_clinic(C, O):
    """IIUM Sejahtera Clinic waiting room (annotated plan 2026-12-23): registration and dispensary walled off
    along the back, the consultation door left of them, chairs down the left wall and in three rows
    across the floor, plants between, and a magazine shelf at the front."""
    floor_tiles(C, -9, 9, -9, 5, 0.0, "warmwhite", "grout", step=0.8)
    walls4(C, -9, 9, -9, 5, 4.0, "warmwhite")
    box("MintWall", (0.06, 14.0, 3.8), (8.97, 2.0, 0), "sage", C, bevel=0.02)
    for n, sz, lc in [("Back", (18, 0.1, 0.16), (0, 8.96, -0.03)), ("L", (0.1, 14, 0.16), (-8.96, 2, -0.03)), ("R", (0.1, 14, 0.16), (8.94, 2, -0.03))]:
        box(f"Skirt{n}", sz, lc, "stone", C, bevel=0.01, chunk=False)
    # consultation door, where the doctor waits
    door(C, "ConsultDoor", -3.6, 8.93, w=1.2, h=2.3, panels=True)
    box("ConsultSign", (1.9, 0.06, 0.4), (-3.6, 8.95, 2.5), "teal", C, bevel=0.02)
    # registration: oak wall, teal inset, counter across the front
    box("OakWall", (5.2, 0.12, 3.6), (1.1, 8.93, 0), "oak", C, bevel=0.03)
    box("SignBand", (3.6, 0.08, 0.5), (1.1, 8.86, 2.75), "warmwhite", C, bevel=0.02)
    box("TealInset", (3.0, 0.1, 1.5), (1.1, 8.88, 0.9), "teal", C, bevel=0.02)
    glass_partition(C, "RegSide", -1.6, -9.0, -3.9)
    x, y = g(1.0, -4.2)
    box("Counter", (5.1, 0.6, 1.05), (x, y, 0), "oak", C, bevel=0.04)
    box("CounterTop", (5.2, 0.75, 0.07), (x, y, 1.05), "warmwhite", C, bevel=0.02)
    box("Marble", (2.2, 0.08, 0.9), (x, y - 0.31, 0.08), "warmwhite", C, bevel=0.02)
    for k, dx in enumerate((-1.3, 1.3)):
        box(f"Monitor{k}", (0.5, 0.06, 0.35), (x + dx, y + 0.1, 1.2), "ink", C, bevel=0.02)
        box(f"MonitorFoot{k}", (0.1, 0.1, 0.12), (x + dx, y + 0.1, 1.1), "ink", C, bevel=0.01)
        box(f"DeskChair{k}", (0.5, 0.5, 0.1), (x + dx, y + 1.1, 0.45), "denim", C, bevel=0.04)
        box(f"DeskChairBack{k}", (0.5, 0.08, 0.5), (x + dx, y + 1.36, 0.55), "denim", C, bevel=0.04)
        cyl(f"DeskChairLeg{k}", 0.05, 0.45, (x + dx, y + 1.1, 0), "ink", C, bevel=0, verts=8)
    for k in range(3):
        box(f"Files{k}", (0.22, 0.3, 0.05), (x - 0.25 + k * 0.02, y, 1.12 + k * 0.05), ("peach", "denim", "gold")[k], C, bevel=0.01, chunk=False)
    box("Cabinet", (1.6, 0.5, 1.2), (-0.6, 8.55, 0), "warmwhite", C, bevel=0.03)
    # dispensary: its own glass side, white counter, medicine shelves
    glass_partition(C, "DispSide", 3.85, -9.0, -3.9)
    x, y = g(6.5, -4.2)
    box("Dispensary", (4.9, 0.6, 1.05), (x, y, 0), "warmwhite", C, bevel=0.05)
    box("DispensaryTop", (5.0, 0.75, 0.07), (x, y, 1.05), "teal", C, bevel=0.02)
    box("CrossH", (0.5, 0.04, 0.16), (x, y - 0.32, 0.5), "leaf", C, bevel=0.01, chunk=False)
    box("CrossV", (0.16, 0.05, 0.5), (x, y - 0.32, 0.33), "leaf", C, bevel=0.01, chunk=False)
    box("DispSign", (2.6, 0.08, 0.5), (x, 8.9, 2.75), "warmwhite", C, bevel=0.02)
    for s in (-1, 1):
        box(f"ShelfEnd{s}", (0.06, 0.4, 2.4), (x + s * 2.2, 8.75, 0.1), "warmwhite", C, bevel=0.01)
    for i in range(4):
        box(f"Shelf{i}", (4.4, 0.4, 0.05), (x, 8.75, 0.6 + i * 0.5), "warmwhite", C, bevel=0.01)
        for j in range(8):
            box(f"Med{i}{j}", (0.3, 0.25, 0.24), (x - 1.85 + j * 0.53, 8.72, 0.65 + i * 0.5), ("peach", "denim", "leaf", "rose")[(i + j) % 4], C, bevel=0.02, chunk=False)
    # queue number screen on the post between the two counters
    box("QueuePole", (0.08, 0.08, 0.5), (3.85, 3.98, 1.95), "ink", C, bevel=0.01)
    box("QueueScreen", (1.0, 0.1, 0.55), (3.85, 3.9, 2.35), "ink", C, bevel=0.03)
    box("QueueScreenGlow", (0.86, 0.05, 0.39), (3.85, 3.84, 2.43), "leaf", C, bevel=0.01)
    # left wall: two blue rows between plants, posters and a clock over them
    gang_chairs_y(C, "WallRowA", -8.45, -7.2, -2.4, 1, m="denim")
    gang_chairs_y(C, "WallRowB", -8.45, -0.7, 3.6, 1, m="denim")
    for k, gz in enumerate((-8.2, -1.55, 4.4)):
        planter(C, f"PlantL{k}", -8.4, -gz, w=0.75, d=0.75)
    for k, (gz, c) in enumerate([(-6.0, "peach"), (-3.8, "teal"), (0.4, "lilac"), (2.6, "gold")]):
        box(f"Poster{k}", (0.04, 1.0, 1.2), (-8.96, -gz, 1.4), c, C, bevel=0.02)
        for i in range(3):
            box(f"PosterLine{k}{i}", (0.02, 0.7 - 0.15 * i, 0.08), (-8.93, -gz, 2.2 - i * 0.22), "warmwhite", C, bevel=0, chunk=False)
    cyl("Clock", 0.3, 0.06, (-8.95, 1.55, 2.6), "warmwhite", C, bevel=0.02, rot=(0, 90, 0), verts=20)
    for k, gz in enumerate((-6.5, 1.5)):
        box(f"WallLamp{k}", (0.12, 1.4, 0.14), (-8.92, -gz, 3.2), "warmwhite", C, bevel=0.04)
    # three rows across the floor, facing the consultation side
    for k, gx in enumerate((-0.2, 2.85, 5.9)):
        gang_chairs_y(C, f"Row{k}", gx, -2.1, 2.9, -1)
    # front: plant, magazine shelf (the oral salts rest on it), plant
    for k, (gx, gz) in enumerate([(0.0, 4.35), (7.7, 4.35)]):
        planter(C, f"PlantF{k}", gx, -gz, w=0.8, d=0.75)
    x, y = g(3.65, 4.5)
    box("MagShelf", (5.3, 0.55, 0.85), (x, y, 0), "oak", C, bevel=0.04)
    box("MagShelf-colonly", (5.3, 0.55, 0.9), (x, y, 0), "oak", C, bevel=0)
    box("MagShelfTop", (5.4, 0.62, 0.05), (x, y, 0.85), "walnut", C, bevel=0.02)
    for k in range(7):  # magazines fanned out on top; the right end stays clear
        box(f"Mag{k}", (0.3, 0.4, 0.03), (x - 2.35 + k * 0.52, y + 0.02 * (k % 2), 0.9), ("rose", "denim", "gold", "teal", "lilac", "peach", "leaf")[k], C, bevel=0.005, chunk=False, rot=(0, 0, (-12, 6, 14, -5, 9, -14, 4)[k]))
        box(f"MagTitle{k}", (0.22, 0.07, 0.01), (x - 2.35 + k * 0.52, y + 0.1, 0.93), "warmwhite", C, bevel=0, chunk=False, rot=(0, 0, (-12, 6, 14, -5, 9, -14, 4)[k]))
        box(f"MagFront{k}", (0.42, 0.04, 0.5), (x - 2.2 + k * 0.72, y + 0.3, 0.25), ("teal", "gold", "rose", "lilac", "denim", "leaf", "peach")[k], C, bevel=0.01, chunk=False)

def build_clinic_bed():
    """Treatment bed, drip stand and folding screen for Act III-2, shown after the fade. Origin: the floor under
    whoever sits on the edge, facing -Y (Godot +Z); mattress top at chair height."""
    _use_scene()
    C = coll("EX_clinic_bed")
    box("BedFrame", (2.4, 0.95, 0.12), (-0.1, 0.33, 0.24), "stone", C, bevel=0.03)
    for sx in (-1.2, 1.0):
        for sy in (-0.05, 0.7):
            cyl("BedLeg", 0.035, 0.24, (sx, sy, 0), "ink", C, bevel=0, verts=8)
    box("Mattress", (2.35, 0.92, 0.13), (-0.1, 0.33, 0.36), "warmwhite", C, bevel=0.05)
    box("Pillow", (0.4, 0.62, 0.13), (-1.0, 0.38, 0.48), "warmwhite", C, bevel=0.06)
    box("Blanket", (0.8, 0.96, 0.05), (0.65, 0.33, 0.45), "glass", C, bevel=0.04)
    for sx in (-1.3, 1.1):
        box("BedEnd", (0.05, 0.9, 0.75), (sx, 0.33, 0.1), "sage", C, bevel=0.03)
    cyl("DripPole", 0.02, 1.85, (-1.55, 0.45, 0), "stone", C, bevel=0, verts=8)
    cyl("DripFoot", 0.2, 0.05, (-1.55, 0.45, 0), "ink", C, bevel=0.01, verts=12)
    box("DripArm", (0.3, 0.03, 0.03), (-1.55, 0.45, 1.83), "stone", C, bevel=0)
    box("DripBag", (0.17, 0.07, 0.28), (-1.43, 0.45, 1.5), "glass", C, bevel=0.03)
    for k in range(4):
        x = -1.5 + k * 0.76
        box("ScreenPanel", (0.72, 0.03, 1.65), (x, 1.0 + 0.05 * (k % 2), 0.2), "sage", C, bevel=0.02, rot=(0, 0, (8, -8)[k % 2]))
        cyl("ScreenPost", 0.025, 1.9, (x - 0.38, 1.03, 0), "warmwhite", C, bevel=0, verts=8)
    cyl("ScreenPost", 0.025, 1.9, (1.16, 1.03, 0), "warmwhite", C, bevel=0, verts=8)
    export(C, "assets/props/clinic_bed.glb")
    return tris(C)

# ---------------------------------------------------------------- remodels (old rooms, floor top 0.1)
def m_mo_office(C, O):
    """Mahallah office lobby: white tiles with sage/khaki bands, maroon doors, cork noticeboards,
    lattice wall panels round the glass doors, yellow pillar and parcel lockers, basin, trolley."""
    floor_tiles(C, -10, 10, -10, 10, 0.0, "tile", "grout", step=0.6)
    for k, (gz, m) in enumerate([(-5.0, "sage"), (1.0, "khaki"), (6.0, "sage")]):
        box(f"BandZ{k}", (20, 0.55, 0.012), (0, -gz, 0.0), m, C, bevel=0, chunk=False)
    for k, (gx, m) in enumerate([(-6.0, "khaki"), (5.0, "sage")]):
        box(f"BandX{k}", (0.55, 20, 0.012), (gx, 0, 0.0), m, C, bevel=0, chunk=False)
    for k, (gx, gz) in enumerate([(0.0, -5.0), (-6.0, 1.0)]):
        box(f"Inlay{k}", (2.2, 2.2, 0.014), (*g(gx, gz), 0.0), "khaki", C, bevel=0, chunk=False, rot=(0, 0, 45))
        box(f"InlayCore{k}", (1.2, 1.2, 0.018), (*g(gx, gz), 0.0), "tile", C, bevel=0, chunk=False, rot=(0, 0, 45))
    walls4(C, -10, 10, -10, 10, 4.5, "warmwhite")
    for n, sz, lc in [("Back", (20, 0.08, 0.3), (0, 9.97, 0)), ("L", (0.08, 20, 0.3), (-9.97, 0, 0)), ("R", (0.08, 20, 0.3), (9.97, 0, 0))]:
        box(f"Skirt{n}", sz, lc, "khaki", C, bevel=0.01, chunk=False)
    # back wall: glass double doors to the cafe framed by lattice panels, maroon doors either side
    box("GlassDoorFrame", (3.2, 0.16, 2.8), (0, 9.95, 0), "walnut", C, bevel=0.03)
    box("GlassDoor", (2.8, 0.1, 2.6), (0, 9.9, 0), "glass", C, bevel=0.02)
    for i in range(6):
        for j in range(2):
            x = -4.4 + i * 1.75
            if abs(x) < 2.0:
                continue
            lattice_panel(C, f"Lattice{i}{j}", x, 9.93, z=1.0 + j * 1.3)
    lattice_panel(C, "LatticeTopL", -1.2, 9.93, z=3.1); lattice_panel(C, "LatticeTopR", 1.2, 9.93, z=3.1)
    for k, x in enumerate((-7.5, 7.0)):
        door(C, f"MaroonDoor{k}", x, 9.92, w=1.2, h=2.3, m="maroon", panels=False)
    # left wall: office double door, welcome plaque, cork noticeboards (NoticeBoard POI stands here)
    door(C, "OfficeDoor", -9.93, 5.0, w=2.0, h=2.4, m="maroon", along="y", panels=False)
    box("Plaque", (0.05, 1.2, 0.4), (-9.94, 5.0, 2.7), "stone", C, bevel=0.02)
    wall_board(C, "CorkA", -9.95, -2.0, along="y", m="oak", frame="walnut", w=2.2, h=1.1, z=1.1)
    wall_board(C, "CorkB", -9.95, 1.2, along="y", m="oak", frame="walnut", w=1.6, h=1.0, z=1.1)
    # right wall: yellow pillar and parcel lockers, glass exit doors with green signs, standing fan
    box("YellowPillar", (0.9, 0.9, 4.5), (*g(8.9, -1.0), 0), "gold", C, bevel=0.05)
    for k in range(4):
        x, y = g(9.4, -7.6 + k * 1.3)
        box(f"Locker{k}", (0.9, 1.2, 2.1), (x, y, 0), "gold", C, bevel=0.03)
        for i in range(4):
            box(f"LockerLine{k}{i}", (0.92, 1.0, 0.03), (x - 0.01, y, 0.4 + i * 0.45), "walnut", C, bevel=0, chunk=False)
        box(f"LockerScreen{k}", (0.05, 0.35, 0.28), (x - 0.47, y, 1.3), "ink", C, bevel=0.01, chunk=False)
    for k, gz in enumerate((4.5, 7.2)):
        box(f"ExitDoor{k}", (0.12, 1.8, 2.5), (*g(9.93, gz), 0), "glass", C, bevel=0.03)
        box(f"ExitFrame{k}", (0.14, 1.9, 0.15), (*g(9.93, gz), 2.5), "maroon", C, bevel=0.02)
        box(f"ExitSign{k}", (0.08, 0.6, 0.2), (*g(9.9, gz), 2.8), "leaf", C, bevel=0.02)
    # fire extinguisher against the right wall, with its wall sign
    x, y = g(9.7, 2.2)
    cyl("ExtinguisherBody", 0.11, 0.55, (x, y, 0), "red", C, bevel=0.04, verts=14)
    cyl("ExtinguisherNeck", 0.04, 0.07, (x, y, 0.55), "ink", C, bevel=0.01, verts=10)
    box("ExtinguisherHandle", (0.05, 0.16, 0.03), (x, y - 0.03, 0.62), "ink", C, bevel=0.01, chunk=False)
    cyl("ExtinguisherHose", 0.018, 0.42, (x - 0.08, y - 0.04, 0.2), "ink", C, bevel=0, verts=6, rot=(0, -10, 0))
    box("ExtinguisherLabel", (0.005, 0.12, 0.16), (x - 0.11, y, 0.2), "warmwhite", C, bevel=0, chunk=False)
    box("ExtinguisherSign", (0.03, 0.3, 0.4), (9.96, y, 1.3), "red", C, bevel=0.01, chunk=False)
    box("ExtinguisherSignMark", (0.01, 0.12, 0.22), (9.94, y, 1.39), "warmwhite", C, bevel=0, chunk=False)
    # pillars, pedestal basin, parcel trolley, bins
    for k, (gx, gz) in enumerate([(-5.5, -6.5), (5.5, -6.5)]):
        box(f"Pillar{k}", (0.8, 0.8, 4.5), (*g(gx, gz), 0), "warmwhite", C, bevel=0.05)
    x, y = g(-8.8, -8.6)
    cyl("BasinStand", 0.15, 0.85, (x, y, 0), "gold", C, bevel=0.03, verts=10)
    cyl("Basin", 0.35, 0.18, (x, y, 0.85), "gold", C, bevel=0.04, r2=0.42, verts=14)
    x, y = g(6.8, -3.4)
    box("TrolleyBed", (0.8, 1.2, 0.08), (x, y, 0.15), "stone", C, bevel=0.02)
    box("TrolleyHandle", (0.8, 0.05, 0.9), (x, y + 0.6, 0.15), "ink", C, bevel=0.02)
    box("Parcel", (0.5, 0.5, 0.35), (x, y, 0.23), "oak", C, bevel=0.03)
    box("Parcel-colonly", (0.5, 0.5, 0.35), (x, y, 0.23), "oak", C, bevel=0)  # the highlighter pen rests on it
    cyl("Bin", 0.22, 0.6, (*g(-8.9, -0.4), 0), "denim", C, bevel=0.04, verts=10)

def m_cafe(C, O):
    """Mahallah cafe food court: white tiles with sage bands, white pillars with maroon inlays and
    maroon fretwork arches, slatted timber canopies with paper lanterns, slatted planters,
    fibreglass tables with round stools, food stalls along the back, Pak Cik's island drink stall
    in the middle, a snack kiosk cart by the left wall."""
    floor_tiles(C, -10, 10, -10, 10, 0.0, "tile", "grout", step=0.6)
    for k, gz in enumerate((-4.4, 0.6, 5.6)):
        box(f"Band{k}", (20, 0.5, 0.012), (0, -gz, 0.0), "sage", C, bevel=0, chunk=False)
    cols_x, cols_z = (-7.5, -2.5, 2.5, 7.5), (-6.8, -1.6, 3.6)
    for i, gx in enumerate(cols_x):
        for j, gz in enumerate(cols_z):
            if (abs(gx), gz) == (2.5, -1.6):
                continue  # Pak Cik's island drink stall stands between these two
            if gz == cols_z[-1] and abs(gx) < 5:
                continue  # front row: only the outer pillars, so the camera isn't boxed in
            cafe_pillar(C, f"Pillar{i}{j}", *g(gx, gz))
    for j, gz in enumerate(cols_z[:-1]):
        y = g(0, gz)[1]
        for i in range(3):
            if (j, i) == (1, 1):
                continue  # no pillars left to carry the arch over the drink stall
            fret_arch(C, f"Arch{j}{i}", cols_x[i] + 0.35, cols_x[i + 1] - 0.35, y, 3.3)
    for k, (gx, gz, w, d) in enumerate([(0.0, -4.2, 7.0, 3.2), (0.0, 1.0, 5.0, 2.6)]):  # open timber slats (no board, so the camera sees under) + lanterns
        x, y = g(gx, gz)
        for i in range(int(w / 0.3)):
            box(f"CanopySlat{k}{i}", (0.06, d, 0.08), (x - w / 2 + 0.15 + i * 0.3, y, 4.52), "walnut", C, bevel=0, chunk=False)
        for i in range(4):
            for jj in range(2):
                px, py = x - w / 2 + w / 8 + i * w / 4, y - d / 4 + jj * d / 2
                cyl(f"LanternCord{k}{i}{jj}", 0.01, 0.9, (px, py, 3.7), "ink", C, bevel=0, verts=4)
                ball(f"PaperLantern{k}{i}{jj}", 0.22, (px, py, 3.55), "warmwhite", C, u=12, v=8)
    slat_planter(C, "Island", *g(0.0, -4.9), 5.0, 1.0)
    for side, gx in (("L", -7.5), ("R", 7.5)):  # hedges between the back pillars on each side
        slat_planter(C, "Planter" + side, *g(gx, -4.2), 1.0, 3.0)
    # the last three: the dining-freshmen table, the corner table (Act I-4 cards A/B), one more full table
    for k, (gx, gz, top) in enumerate([(-5.6, -3.2, "gold"), (-5.6, -0.6, "rose"), (5.4, 2.0, "gold"),
                                       (8.0, 0.4, "rose"), (-3.8, 3.4, "teal"), (-4.95, 1.45, "peach"),
                                       (-4.85, 5.5, "leaf"), (5.65, 4.4, "teal")]):
        fiber_table(C, f"Table{k}", *g(gx, gz), top=top)
    x, y = g(5.6, 6.4)  # blue plastic chairs + grey table in the front corner
    box("PlasticTable", (1.4, 0.8, 0.72), (x, y, 0), "stone", C, bevel=0.03)
    for k, (sx, sy) in enumerate([(-0.5, -0.6), (0.5, -0.6), (-0.5, 0.6), (0.5, 0.6)]):
        box(f"PlasticChair{k}", (0.45, 0.45, 0.45), (x + sx, y + sy, 0), "denim", C, bevel=0.06)
        box(f"PlasticChairBack{k}", (0.45, 0.06, 0.5), (x + sx, y + sy + (0.22 if sy > 0 else -0.22), 0.45), "denim", C, bevel=0.03)
    # food stalls along the back wall, Pak Cik's drink stall, snack kiosk cart (cat treats)
    for k, (gx, accent) in enumerate([(-6.5, "rose"), (-1.5, "gold"), (3.5, "peach")]):
        stall(C, f"Stall{k}", *g(gx, -8.6), w=4.2, accent=accent)
    # Pak Cik's island drink stall: U of counters, open at the back for him to step in
    for k, (gx, gz, w, d) in enumerate([(-0.15, -1.5, 5.0, 0.7), (-2.3, -2.8, 0.7, 1.9), (2.0, -2.8, 0.7, 1.9),
                                         (-1.45, -3.4, 1.0, 0.7), (1.15, -3.4, 1.0, 0.7)]):
        x, y = g(gx, gz)
        box(f"DrinkStall{k}", (w, d, 1.05), (x, y, 0), "oak", C, bevel=0.04)
        box(f"DrinkStallTop{k}", (w + 0.1, d + 0.1, 0.06), (x, y, 1.05), "warmwhite", C, bevel=0.02)
    x, y = g(-0.15, -1.5)
    for i, c in enumerate(("peach", "rose", "gold")):
        cyl(f"DrinkJug{i}", 0.17, 0.5, (x - 0.9 + i * 0.9, y, 1.11), "glass", C, bevel=0.04, verts=12)
        cyl(f"DrinkJugFill{i}", 0.14, 0.3, (x - 0.9 + i * 0.9, y, 1.13), c, C, bevel=0.03, verts=12)
    box("DrinkSign", (5.2, 0.2, 0.5), (x, y - 0.25, 2.3), "walnut", C, bevel=0.03)
    for s in (-1, 1):
        box(f"DrinkPost{s}", (0.12, 0.12, 2.3), (x + s * 2.45, y - 0.25, 0), "oak", C, bevel=0.02)
    # snack kiosk cart against the left wall, turned to face into the cafe (+x)
    x, y = g(-7.3, 0.3)
    box("KioskCart", (0.8, 1.6, 1.0), (x, y, 0.15), "stone", C, bevel=0.04)
    for s in (-1, 1):
        cyl(f"KioskWheel{s}", 0.14, 0.1, (x + 0.4, y + s * 0.6, 0.14), "ink", C, bevel=0.02, rot=(0, 90, 0), verts=12)
    box("KioskShelf", (0.5, 1.5, 0.8), (x - 0.1, y, 1.15), "glass", C, bevel=0.02)
    for i in range(4):
        box(f"Snack{i}", (0.2, 0.25, 0.25), (x - 0.1, y - 0.5 + i * 0.33, 1.2), ("rose", "gold", "teal", "peach")[i], C, bevel=0.02, chunk=False)
    hip_roof(C, "KioskCanopy", x, y, 2.4, 1.2, 1.8, 0.6, m="sage", over=0.3, top=0.05)
    for sx in (-1, 1):
        cyl(f"KioskPole{sx}", 0.03, 2.3, (x - 0.4, y + sx * 0.8, 0.15), "ink", C, bevel=0, verts=6)
    # side walls with clerestory windows (no roof: the cafe keeps the outdoor camera and sunlight)
    for s, n in ((-1, "L"), (1, "R")):
        box(f"Wall{n}", (0.4, 20.4, 3.2), (s * 10.2, 0, 0), "warmwhite", C, bevel=0.05)
        box(f"Wall{n}-colonly", (0.4, 20.4, 3.2), (s * 10.2, 0, 0), "stone", C, bevel=0)
        box(f"Wall{n}Tile", (0.06, 20.0, 1.2), (s * 9.98, 0, 0), "tile", C, bevel=0.01, chunk=False)
        for k in range(5):
            box(f"Win{n}{k}", (0.1, 2.4, 1.0), (s * 10.0, -8 + k * 4.0, 1.6), "glass", C, bevel=0.03)
    surroundings(O, -11.5, 11.5, -11.5, 11.5, 34)

def m_musolla(C, O):
    """Mahallah musolla: red prayer carpet with beige rows at the front, lime-green square pillars,
    green qibla wall, wooden glass-front cabinet, bookshelves, noticeboards, dark-framed sliding
    glass doors on the right, the imam's prayer mat, the wall outlet for the charger student, CELPAD table."""
    floor_tiles(C, -10, 10, -10, 10, 0.0, "carpet", "carpet", step=100)
    for k in range(12):
        box(f"Saf{k}", (19.6, 0.08, 0.008), (0, -8.6 + k * 1.2, 0.0), "gold", C, bevel=0, chunk=False)
    box("FrontRows", (19.6, 6.0, 0.01), (0, -7.0, 0.0), "stone", C, bevel=0, chunk=False)
    for k in range(4):
        box(f"FrontSaf{k}", (19.6, 0.08, 0.014), (0, -9.4 + k * 1.2, 0.0), "walnut", C, bevel=0, chunk=False)
    walls4(C, -10, 10, -10, 10, 4.0, "warmwhite")
    box("GreenWall", (20, 0.06, 3.9), (0, 9.97, 0), "lime", C, bevel=0.01)
    box("Cabinet", (2.4, 0.6, 2.4), (-7.0, 9.6, 0), "walnut", C, bevel=0.04)  # back-left corner
    for s in (-1, 1):
        box(f"CabinetGlass{s}", (0.9, 0.05, 1.8), (-7.0 + s * 0.55, 9.28, 0.4), "glass", C, bevel=0.02)
    x, y = g(0.2, -7.2)  # the imam's prayer mat at the front, pointing to the qibla wall
    box("ImamMat", (1.1, 1.9, 0.02), (x, y, 0), "teal", C, bevel=0, chunk=False)
    box("ImamMatPanel", (0.8, 1.3, 0.026), (x, y - 0.15, 0), "sage", C, bevel=0, chunk=False)
    box("ImamMatArch", (0.42, 0.42, 0.026), (x, y + 0.55, 0), "sage", C, bevel=0, chunk=False, rot=(0, 0, 45))
    for k, gx in enumerate((-5.0, 0.0, 5.0)):  # evenly spaced across the hall
        box(f"Pillar{k}", (0.75, 0.75, 4.0), (*g(gx, -3.2), 0), "lime", C, bevel=0.04)
    # right: dark-framed sliding glass doors / windows
    for k in range(6):
        y = -8.0 + k * 3.0
        box(f"SlideGlass{k}", (0.08, 2.8, 2.6), (9.95, y, 0.2), "glass", C, bevel=0.02)
        box(f"SlideFrame{k}", (0.12, 0.08, 2.8), (9.95, y - 1.4, 0.1), "ink", C, bevel=0.01)
    box("SlideRail", (0.12, 20, 0.08), (9.95, 0, 2.8), "ink", C, bevel=0.01)
    # left: bookshelves, noticeboards, framed pictures, wall outlet (charger student), wall fan
    for k, y in enumerate((-6.0, -4.4)):
        box(f"Bookshelf{k}", (0.45, 1.4, 2.0), (-9.7, y, 0), "walnut", C, bevel=0.03)
        for i in range(4):
            for j in range(5):
                box(f"Book{k}{i}{j}", (0.25, 0.18, 0.32), (-9.6, y - 0.5 + j * 0.25, 0.15 + i * 0.48),
                    ("teal", "rose", "gold", "denim", "leaf")[(i + j + k) % 5], C, bevel=0.01, chunk=False)
    wall_board(C, "NoticeBlue", -9.95, 2.6, along="y", m="denim", frame="ink", w=1.4, h=1.0, z=1.2)
    for k, y in enumerate((-1.6, 5.4)):
        box(f"Frame{k}", (0.05, 0.8, 0.6), (-9.95, y, 1.7), "gold", C, bevel=0.02)
        box(f"FrameArt{k}", (0.04, 0.65, 0.45), (-9.93, y, 1.77), "leaf", C, bevel=0.01, chunk=False)
    for s in (-1, 1):  # fluorescent wall fittings ("WallLamp": reactive_lighting makes them glow as you walk up)
        for k, y in enumerate((-6.0, 0.0, 6.0)):
            box(f"WallLamp{s}{k}", (0.12, 1.2, 0.14), (s * 9.9, y, 3.0), "warmwhite", C, bevel=0.04)
    box("Outlet", (0.04, 0.25, 0.15), (-9.96, -0.5, 0.4), "warmwhite", C, bevel=0.01)
    box("ChargerCable", (0.03, 0.03, 0.4), (-9.9, -0.5, 0.05), "ink", C, bevel=0, chunk=False)
    x, y = g(3.4, 9.6)  # the empty CELPAD table against the front wall; the campus map lies on it
    box("CelpadTable", (1.4, 0.7, 0.72), (x, y, 0), "warmwhite", C, bevel=0.03)
    box("CelpadTable-colonly", (1.4, 0.7, 0.72), (x, y, 0), "warmwhite", C, bevel=0)
    for sx in (-1, 1):
        box(f"CelpadLeg{sx}", (0.05, 0.6, 0.7), (x + sx * 0.62, y, 0), "ink", C, bevel=0.01)

REMODELS = {"shas_foyer": m_shas_foyer, "mosque_walkway": m_mosque_walkway, "kulliyyah_courtyard": m_kulliyyah_courtyard,
            "rain_corridor": m_rain_corridor, "iium_clinic": m_iium_clinic,
            "mo_office": m_mo_office, "cafe": m_cafe, "musolla": m_musolla}

def build_remodels(only=None):
    _use_scene(); out = {}
    for name, fn in REMODELS.items():
        if only and name not in only:
            continue
        C, O = coll("EX_" + name), coll("EX_" + name + "_outside")
        fn(C, O)
        flat_decals(C, O)
        lift = FLOOR_TOP.get(name, 0.0)
        if lift:  # old rooms keep their 0.1 m floor top so the .tscn placements still sit on it
            for o in list(C.objects) + list(O.objects):
                if o.parent is None:
                    o.location.z += lift
        out[name] = finish(name, C, O)
    bpy.ops.wm.save_as_mainfile(filepath=PROJECT + "art/src/batch.blend")
    return out
