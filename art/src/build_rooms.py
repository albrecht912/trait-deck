# TraitDeck room upgrades + new rooms, "Cozy Campus" style. Blender 5.2.
# Run inside Blender: exec(open(<this file>).read()); build_upgrades(); build_new_rooms()
# Upgrades re-import the original glb and KEEP every "-col" object's geometry, so baked navmeshes and
# placements in the .tscn files stay valid; they are only repainted/bevelled, then themed detail and
# outdoor surroundings are added outside or above the walkable area.
import bpy, math, os, random
exec(open(os.path.join(r"G:/IIUM Docs/Year 3/Sem 2/FYP 1/trait-deck/art/src", "build_characters.py")).read())

def import_old(C, glb):
    lc = bpy.context.view_layer.layer_collection.children[C.name]
    bpy.context.view_layer.active_layer_collection = lc
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=PROJECT + "assets/" + glb)
    return [o for o in bpy.data.objects if o not in before]

def restyle(objs, matmap, bevel=0.05, skip_bevel=("floor", "grass", "track", "field")):
    """matmap: list of (name-substring, palette name); first match wins."""
    for o in objs:
        if o.type != 'MESH': continue
        n = o.name.lower()
        m = next((p for key, p in matmap if key in n), "cream")
        o.data.materials.clear(); o.data.materials.append(mat(m))
        for p in o.data.polygons: p.use_smooth = True
        if not any(k in n for k in skip_bevel):
            b = o.modifiers.new("Bevel", 'BEVEL'); b.width = bevel * CHUNK; b.segments = 2
            b.limit_method = 'ANGLE'; b.harden_normals = True; b.use_clamp_overlap = True

def bunting(C, name, p0, p1, z, n=14, sag=0.35):
    """Pennant string sagging between two wall points; one string segment per flag so it follows the sag."""
    colours = ("rose", "gold", "teal", "denim", "peach", "lilac")
    ang = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
    pts = []
    for k in range(n + 1):
        t = k / n
        pts.append((p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t, z - sag * math.sin(math.pi * t)))
    for k in range(n):
        a, b = pts[k], pts[k + 1]
        mid = [(a[i] + b[i]) / 2 for i in range(3)]
        cyl(f"{name}Flag{k}", 0.16, 0.32, (mid[0], mid[1], mid[2]), colours[k % 6], C, bevel=0, r2=0.0, verts=3,
            rot=(180, 0, math.degrees(ang)))
        seg = math.dist(a, b); pitch = math.degrees(math.atan2(b[2] - a[2], math.dist(a[:2], b[:2])))
        cyl(f"{name}String{k}", 0.012, seg, (a[0], a[1], a[2]), "ink", C, bevel=0, verts=4,
            rot=(0, 90 - pitch, math.degrees(ang)))

def band(C, src, name, zlo, zhi, outset, m):
    """Copy a wall mesh, squash it into the [zlo, zhi] height band and push it out along normals:
    a wainscot/rail/baseboard that follows any imported wall shape."""
    me = src.data.copy(); me.transform(src.matrix_world)
    zs = [v.co.z for v in me.vertices]; z0, z1 = min(zs), max(zs)
    for v in me.vertices:
        v.co.z = zlo + (v.co.z - z0) / max(z1 - z0, 1e-6) * (zhi - zlo)
    o = bpy.data.objects.new(name, me); C.objects.link(o)
    me.materials.clear(); me.materials.append(mat(m))
    d = o.modifiers.new("Out", 'DISPLACE'); d.strength = outset; d.mid_level = 0.0; d.direction = 'NORMAL'
    return o

def wall_bands(C, walls, floor_z):
    for w in walls:
        band(C, w, w.name + "Wain", floor_z, floor_z + 1.1, 0.025, "sage")
        band(C, w, w.name + "Rail", floor_z + 1.1, floor_z + 1.2, 0.05, "warmwhite")
        band(C, w, w.name + "Base", floor_z, floor_z + 0.18, 0.045, "warmwhite")

def grout(C, name, xmin, xmax, ymin, ymax, z, step=1.0, m="grout"):
    nx, ny = int((xmax - xmin) / step), int((ymax - ymin) / step)
    for i in range(1, nx):
        box(f"{name}X{i}", (0.035, ymax - ymin, 0.005), (xmin + i * step, (ymin + ymax) / 2, z), m, C, bevel=0, chunk=False)
    for j in range(1, ny):
        box(f"{name}Y{j}", (xmax - xmin, 0.035, 0.005), ((xmin + xmax) / 2, ymin + j * step, z), m, C, bevel=0, chunk=False)

def planter(C, name, x, y, w=1.4, d=0.6):
    box(name, (w, d, 0.45), (x, y, 0), "terracotta", C, bevel=0.05)
    for k in range(3):
        ball(f"{name}Bush{k}", 0.28, (x - w / 3 + k * w / 3, y, 0.55), "leaf" if k % 2 == 0 else "sage", C, u=12, v=8)

def surroundings(O, xmin, xmax, ymin, ymax, seed, margin=2.5, skyline=True, open_side=None):
    """Grass, a ring of trees just outside the playable bounds, and a far campus skyline."""
    rnd = random.Random(seed)
    cx, cy = (xmin + xmax) / 2, (ymin + ymax) / 2
    box("Grass", (xmax - xmin + 160, ymax - ymin + 160, 0.05), (cx, cy, -0.06), "grass", O, bevel=0, chunk=False)
    k = 0
    for side in ("n", "s", "e", "w"):
        if side == open_side: continue
        length = (xmax - xmin) if side in "ns" else (ymax - ymin)
        for i in range(max(2, int(length // 6))):
            t = (i + 0.5) / max(2, int(length // 6))
            if side == "n": x, y = xmin + t * (xmax - xmin), ymax + margin + rnd.uniform(0, 3)
            elif side == "s": x, y = xmin + t * (xmax - xmin), ymin - margin - rnd.uniform(0, 3)
            elif side == "e": x, y = xmax + margin + rnd.uniform(0, 3), ymin + t * (ymax - ymin)
            else: x, y = xmin - margin - rnd.uniform(0, 3), ymin + t * (ymax - ymin)
            tree(f"Tree{k}", x, y, rnd.uniform(1.3, 1.9), O); k += 1
    if skyline:
        far = ymax + 22
        for j, (dx, w, h) in enumerate([(-18, 9, 6), (-5, 10, 7.5), (8, 9, 6.5), (20, 8, 5.5)]):
            x = cx + dx
            box(f"Block{j}", (w, 5, h), (x, far, 0), "cream", O, bevel=0.15)
            box(f"Block{j}Roof", (w + 0.8, 5.8, 0.6), (x, far, h), "terracotta", O, bevel=0.2)
            for i in range(int(w // 1.6)):
                box(f"Block{j}Win{i}", (0.7, 0.1, 0.9), (x - w / 2 + 1.0 + i * 1.6, far - 2.52, h * 0.55), "glass", O, bevel=0.05)

def finish(name, C, O):
    for o in O.all_objects: C.objects.link(o)
    export(C, f"assets/rooms/{name}.glb")
    t = tris(C)
    for o in list(O.objects): C.objects.unlink(o)
    return t

# ---------------------------------------------------------------- upgrades (Blender axes: Godot z = -Blender y)
def up_mo_office():
    C, O = coll("EX_mo_office"), coll("EX_mo_office_outside")
    objs = import_old(C, "mo_office.glb")
    restyle(objs, [("floor", "tile"), ("wall", "cream"), ("door", "walnut"), ("blackboard", "leaf")])
    wall_bands(C, [o for o in objs if "wall" in o.name.lower()], 0.1)
    grout(C, "Grout", -10, 10, -10, 10, 0.1, step=1.0)
    for y in (2.0, 5.5, 8.5):
        bunting(C, f"Bunting{y}", (-9.8, y), (9.8, y), 4.6)
    for k, x in enumerate((-9.2, 9.2)):
        planter(C, f"Planter{k}", x, 9.5, w=1.0, d=0.5)
    surroundings(O, -10, 10, -10, 10, 1)
    return finish("mo_office", C, O)

def up_cafe():
    C, O = coll("EX_cafe"), coll("EX_cafe_outside")
    objs = import_old(C, "cafe.glb")
    restyle(objs, [("floor", "tile"), ("table", "oak")])
    for k, (x, y) in enumerate([(-10, -10), (10, -10), (-10, 10), (10, 10)]):
        cyl(f"Post{k}", 0.15, 4.2, (x, y, 0), "walnut", C, bevel=0.03, verts=12)
    for y in (-9.9, 9.9):
        bunting(C, f"BuntingEW{y}", (-10, y), (10, y), 4.1, n=18)
    for x in (-9.9, 9.9):
        bunting(C, f"BuntingNS{x}", (x, -10), (x, 10), 4.1, n=18)
    for k, (x, y) in enumerate([(-6, -10.8), (0, -10.8), (6, -10.8), (-6, 10.8), (0, 10.8), (6, 10.8)]):
        planter(C, f"Planter{k}", x, y)
    for k, (x, y) in enumerate([(-10.8, -5), (-10.8, 5), (10.8, -5), (10.8, 5)]):
        planter(C, f"PlanterSide{k}", x, y, w=0.6, d=1.4)
    surroundings(O, -11.5, 11.5, -11.5, 11.5, 2)
    return finish("cafe", C, O)

def up_musolla():
    C, O = coll("EX_musolla"), coll("EX_musolla_outside")
    objs = import_old(C, "musolla.glb")
    restyle(objs, [("floor", "stone"), ("pillar", "warmwhite"), ("saf", "teal"), ("sejadah", "rose"), ("wall", "cream")])
    wall_bands(C, [o for o in objs if "wall" in o.name.lower()], 0.1)
    for o in objs:
        if o.name.lower().startswith("pillar"):
            band(C, o, "PillarBase", 0.1, 0.7, 0.05, "teal")
            band(C, o, "PillarCap", 4.4, 5.0, 0.06, "gold")
    grout(C, "Grout", -10, 10, -10, 10, 0.1, step=1.25, m="cream")
    # mihrab niche on the back (qibla) wall beside the imam's sejadah (x 5..9), clear of the centre pillar
    mx, wy = 7.0, 9.85
    box("MihrabFrame", (2.4, 0.3, 3.4), (mx, wy, 0.1), "teal", C, bevel=0.08)
    box("MihrabNiche", (1.7, 0.34, 2.6), (mx, wy - 0.03, 0.1), "warmwhite", C, bevel=0.06)
    ball("MihrabArchFrame", 1.2, (mx, wy + 0.05, 3.3), "gold", C, scale=(1, 0.15, 0.6), u=20, v=10)
    ball("MihrabArch", 0.85, (mx, wy - 0.05, 2.7), "warmwhite", C, scale=(1, 0.22, 0.75), u=20, v=10)
    for s in (-1, 1):
        box(f"Shelf{s}", (0.3, 1.6, 0.06), (s * 9.8, 3, 1.5), "walnut", C, bevel=0.02)
        for k in range(4):
            box(f"Mushaf{s}{k}", (0.2, 0.08, 0.28), (s * 9.8, 2.5 + k * 0.2, 1.56), ("teal", "leaf", "gold", "rose")[k], C, bevel=0.012)
        for k, y in enumerate((-6, 0, 6)):
            box(f"WallLamp{s}{k}", (0.15, 0.3, 0.5), (s * 9.9, y, 3.0), "gold", C, bevel=0.05)
    surroundings(O, -10.5, 10.5, -10.5, 10.5, 5)
    return finish("musolla", C, O)

UPGRADES = {"mo_office": up_mo_office, "cafe": up_cafe, "musolla": up_musolla}

def build_upgrades(only=None):
    _use_scene(); out = {}
    for name, fn in UPGRADES.items():
        if only and name not in only: continue
        out[name] = fn()
    bpy.ops.wm.save_as_mainfile(filepath=PROJECT + "art/src/batch.blend")
    return out
