"""Gera modelos low-poly ORIGINAIS do andar 1 (Projeto Vértice) para Roblox.

Convenções para o Roblox Studio (3D Importer):
  - 1 unidade Blender = 1 stud
  - cada modelo tem uma peça "HumanoidRootPart" (caixa, deixar invisível no Studio)
  - pontos fracos são malhas separadas com o mesmo nome usado em Config (ex.: "Head", "Core")
  - saída: <Nome>.fbx + <Nome>.blend + preview <Nome>.png
Uso: python build_models.py <pasta_saida>
"""
import math
import os
import sys

import bpy
from mathutils import Vector

OUT = sys.argv[-1]
os.makedirs(OUT, exist_ok=True)


# ---------------------------------------------------------------- utilidades
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb, emission=0.0, rough=0.7):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = rough
    if emission > 0:
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1)
        bsdf.inputs["Emission Strength"].default_value = emission
    m.diffuse_color = (*rgb, 1)
    return m


def finish(obj, name, material, parent=None, smooth=False):
    obj.name = name
    obj.data.name = name
    obj.data.materials.clear()
    obj.data.materials.append(material)
    if smooth:
        bpy.ops.object.shade_smooth()
    else:
        bpy.ops.object.shade_flat()
    if parent:
        obj.parent = parent
    return obj


def cube(name, size, loc, material, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, name, material)


def sphere(name, radius, loc, material, scale=(1, 1, 1), segs=12, rings=8, smooth=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc)
    o = bpy.context.active_object
    o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, name, material, smooth=smooth)


def cone(name, r1, r2, depth, loc, material, rot=(0, 0, 0), verts=8):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    return finish(bpy.context.active_object, name, material)


def cyl(name, r, depth, loc, material, rot=(0, 0, 0), verts=8):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    return finish(bpy.context.active_object, name, material)


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    o.data.name = name
    return o


def root_box(size, loc):
    m = mat("Root_Invisible", (1, 0, 1))
    r = cube("HumanoidRootPart", size, loc, m)
    r.display_type = "WIRE"
    r.hide_render = True
    return r


def preview_and_export(name):
    scene = bpy.context.scene
    # câmera enquadrando tudo
    objs = [o for o in scene.objects if o.type == "MESH" and not o.hide_render]
    mn = Vector((min(v[i] for o in objs for v in [o.matrix_world @ Vector(c) for c in o.bound_box]) for i in range(3)))
    mx = Vector((max(v[i] for o in objs for v in [o.matrix_world @ Vector(c) for c in o.bound_box]) for i in range(3)))
    center = (mn + mx) / 2
    radius = (mx - mn).length / 2
    bpy.ops.object.camera_add(location=center + Vector((1.0, -1.25, 0.65)).normalized() * radius * 2.6)
    cam = bpy.context.active_object
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    bpy.ops.object.light_add(type="SUN", location=center + Vector((4, -4, 10)))
    bpy.context.active_object.data.energy = 3.5
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.6, 0.7, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    scene.world = world
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.render.resolution_x = 640
    scene.render.resolution_y = 480
    scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)

    # export: só malhas (sem câmera/luz)
    bpy.ops.object.select_all(action="DESELECT")
    for o in scene.objects:
        if o.type == "MESH":
            o.select_set(True)
    bpy.ops.export_scene.fbx(
        filepath=os.path.join(OUT, name + ".fbx"),
        use_selection=True,
        object_types={"MESH"},
        apply_unit_scale=True,
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
    )
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, name + ".blend"))
    tris = sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons)
    print(f"[OK] {name}: {tris} triângulos")


# ---------------------------------------------------------------- modelos
def pebble_serpent():
    """Serpente-Seixo: corpo de placas de pedra, listras de musgo brilhante. Ponto fraco: Head."""
    reset()
    stone = mat("Stone", (0.42, 0.40, 0.36), rough=0.9)
    moss = mat("MossGlow", (0.35, 0.95, 0.45), emission=1.5)
    belly = mat("Belly", (0.72, 0.66, 0.52))
    eye = mat("EyeAmber", (1.0, 0.65, 0.1), emission=3)
    segs = []
    stripes = []
    n = 14
    for i in range(n):
        t = i / (n - 1)
        x = -t * 16
        y = math.sin(t * math.pi * 2.2) * 2.5
        z = 1.2 + (0.0 if i > 2 else (3 - i) * 0.9)
        r = 1.25 * (1 - t * 0.65)
        segs.append(sphere(f"Seg{i}", r, (x, y, z), stone, scale=(1.25, 1, 0.85), segs=8, rings=6, smooth=False))
        if i % 2 == 0 and i > 0:
            stripes.append(cube(f"Stripe{i}", (0.35, r * 1.6, 0.25), (x, y, z + r * 0.75), moss))
    body = join(segs, "Body")
    join(stripes, "MossStripes")
    # cabeça (ponto fraco)
    head = sphere("Head", 1.4, (2.0, 0, 4.0), stone, scale=(1.6, 1.05, 0.8), segs=10, rings=6, smooth=False)
    jaw = cube("Jaw", (2.4, 1.6, 0.5), (2.4, 0, 3.3), belly)
    for s in (-1, 1):
        sphere(f"Eye{'L' if s < 0 else 'R'}", 0.28, (3.0, s * 0.9, 4.45), eye, segs=8, rings=6)
        cone(f"Plate{'L' if s < 0 else 'R'}", 0.6, 0.0, 1.4, (1.0, s * 0.8, 5.0), stone, rot=(s * 0.5, -0.6, 0), verts=4)
    for k in range(3):
        cone(f"Fang{k}", 0.18, 0.0, 0.7, (3.4, -0.5 + k * 0.5, 3.15), belly, rot=(math.pi, 0, 0), verts=4)
    root_box((6, 4, 5), (0, 0, 2.5))
    _ = (body, head, jaw)
    preview_and_export("Mob_PebbleSerpent")


def drum_boar():
    """Javali-Tambor: barriga em forma de tambor ressonante. Pontos fracos: DrumBelly, Head."""
    reset()
    fur = mat("FurBrown", (0.38, 0.22, 0.12), rough=0.95)
    hide = mat("DrumHide", (0.86, 0.75, 0.55), rough=0.6)
    band = mat("BrassBand", (0.85, 0.62, 0.2), rough=0.35)
    tusk = mat("Tusk", (0.95, 0.92, 0.82))
    eye = mat("EyeRed", (1, 0.2, 0.1), emission=3)
    sphere("Body", 2.6, (0, 0, 3.3), fur, scale=(1.5, 1.0, 0.9), segs=10, rings=7, smooth=False)
    cyl("DrumBelly", 1.9, 2.4, (0, 0, 2.6), hide, rot=(math.pi / 2, 0, 0), verts=12)
    for s in (-1, 1):
        cyl(f"Band{'L' if s < 0 else 'R'}", 2.0, 0.25, (0, s * 1.2, 2.6), band, rot=(math.pi / 2, 0, 0), verts=12)
    sphere("Head", 1.5, (3.8, 0, 3.6), fur, scale=(1.2, 0.95, 0.9), segs=10, rings=6, smooth=False)
    cyl("Snout", 0.7, 0.9, (5.2, 0, 3.3), hide, rot=(0, math.pi / 2, 0), verts=8)
    for s in (-1, 1):
        side = "L" if s < 0 else "R"
        cone(f"Tusk{side}", 0.25, 0.0, 1.8, (5.3, s * 0.75, 3.6), tusk, rot=(0, -0.9, s * 0.4), verts=6)
        sphere(f"Eye{side}", 0.2, (4.7, s * 0.75, 4.2), eye, segs=8, rings=6)
        cone(f"Ear{side}", 0.45, 0.0, 0.9, (3.4, s * 0.9, 4.9), fur, rot=(s * 0.4, -0.3, 0), verts=4)
        for fx in (-2.2, 2.0):
            cyl(f"Leg{side}{'B' if fx < 0 else 'F'}", 0.45, 2.0, (fx, s * 1.3, 1.0), fur, verts=6)
    for k in range(5):
        cone(f"Bristle{k}", 0.3, 0.0, 1.0, (-1.8 + k * 0.9, 0, 5.4), fur, rot=(0, -0.3, 0), verts=4)
    root_box((7, 4, 6), (0, 0, 3))
    preview_and_export("Mob_DrumBoar")


def knife_firefly():
    """Vagalume-Faca: asas como lâminas finas, abdômen-lanterna. Ponto fraco: Lantern."""
    reset()
    shell = mat("ShellTeal", (0.1, 0.35, 0.38), rough=0.4)
    blade = mat("BladeSteel", (0.8, 0.85, 0.9), rough=0.2)
    glow = mat("LanternGlow", (1.0, 0.85, 0.3), emission=6)
    sphere("Body", 0.6, (0, 0, 3), shell, scale=(1.6, 1, 1), segs=10, rings=6, smooth=False)
    sphere("HeadPiece", 0.45, (1.1, 0, 3.15), shell, segs=8, rings=6, smooth=False)
    sphere("Lantern", 0.75, (-1.3, 0, 2.8), glow, scale=(1.3, 1, 1), segs=10, rings=8)
    for s in (-1, 1):
        side = "L" if s < 0 else "R"
        cone(f"WingBlade{side}1", 0.35, 0.0, 3.2, (0.2, s * 1.7, 3.4), blade, rot=(s * -1.35, 0, 0.25), verts=4)
        cone(f"WingBlade{side}2", 0.3, 0.0, 2.4, (-0.4, s * 1.3, 3.2), blade, rot=(s * -1.2, 0, -0.35), verts=4)
        cone(f"Antenna{side}", 0.06, 0.0, 1.0, (1.5, s * 0.25, 3.6), shell, rot=(s * -0.4, 0.8, 0), verts=4)
    root_box((2, 2, 2), (0, 0, 3))
    preview_and_export("Mob_KnifeFirefly")


def spore_cap():
    """Cogumelo-Esporo: explode; chapéu com pústulas brilhantes. Ponto fraco: Cap."""
    reset()
    stem = mat("StemPale", (0.88, 0.84, 0.72))
    cap = mat("CapViolet", (0.48, 0.18, 0.55), rough=0.55)
    pust = mat("SporeGlow", (0.7, 1.0, 0.3), emission=4)
    cyl("Stem", 0.9, 2.4, (0, 0, 1.2), stem, verts=10)
    sphere("Cap", 2.0, (0, 0, 2.6), cap, scale=(1, 1, 0.6), segs=14, rings=8, smooth=False)
    for k in range(7):
        a = k / 7 * math.pi * 2
        sphere(f"Pustule{k}", 0.3, (math.cos(a) * 1.3, math.sin(a) * 1.3, 3.25), pust, segs=8, rings=6)
    for s in (-1, 1):
        sphere(f"Eye{'L' if s < 0 else 'R'}", 0.18, (0.85, s * 0.35, 1.8), mat("EyeBlack", (0.02, 0.02, 0.02)), segs=8, rings=6)
    root_box((3, 3, 3.5), (0, 0, 1.75))
    preview_and_export("Mob_SporeCap")


def moss_golem():
    """Golem de Musgo (Guardião do andar 1, já no vault). Pontos fracos: Core, RootKnot."""
    reset()
    rock = mat("GolemRock", (0.36, 0.38, 0.34), rough=0.95)
    moss = mat("Moss", (0.22, 0.45, 0.18), rough=1.0)
    core = mat("CoreGlow", (0.3, 1.0, 0.75), emission=5)
    eye = mat("GolemEye", (0.3, 1.0, 0.75), emission=6)
    cube("Torso", (6, 4, 6), (0, 0, 9), rock, rot=(0, 0.05, 0))
    cube("MossMantle", (6.4, 4.4, 1.4), (0, 0, 12.2), moss)
    sphere("Core", 1.1, (0, -2.05, 9.3), core, segs=10, rings=8)
    cube("Head", (2.6, 2.4, 2.2), (0, 0, 13.6), rock)
    for s in (-1, 1):
        side = "L" if s < 0 else "R"
        cube(f"Eye{side}", (0.5, 0.2, 0.3), (s * 0.6, -1.22, 13.8), eye)
        cube(f"Shoulder{side}", (2.4, 2.8, 2.4), (s * 4.0, 0, 11.0), rock)
        cube(f"Arm{side}", (1.9, 2.0, 5.0), (s * 4.3, 0, 7.6), rock)
        cube(f"Fist{side}", (2.8, 2.8, 2.6), (s * 4.4, 0, 4.4), rock)
        cube(f"Leg{side}", (2.4, 2.6, 5.5), (s * 1.7, 0, 3.1), rock)
        cube(f"LegMoss{side}", (2.6, 2.8, 0.6), (s * 1.7, 0, 5.2), moss)
    sphere("RootKnot", 0.9, (0, 1.9, 7.0), mat("RootBark", (0.35, 0.22, 0.1)), segs=8, rings=6, smooth=False)
    for k in range(6):
        a = k / 6 * math.pi * 2
        cone(f"Sprout{k}", 0.35, 0.0, 1.4, (math.cos(a) * 2.2, math.sin(a) * 1.4, 13.2), moss, verts=4)
    root_box((7, 5, 14), (0, 0, 7))
    preview_and_export("Guardian_MossGolem")


def glimmer_fox():
    """Raposa Cintilante (companheiro). Corpo pequeno, cauda-lanterna, marcas brilhantes."""
    reset()
    fur = mat("FoxCream", (0.95, 0.85, 0.65))
    mark = mat("FoxMark", (0.35, 0.8, 1.0), emission=3)
    tail = mat("TailGlow", (1.0, 0.82, 0.45), emission=4)
    eye = mat("FoxEye", (0.05, 0.05, 0.1))
    sphere("Body", 0.8, (0, 0, 1.3), fur, scale=(1.4, 0.85, 0.9), segs=10, rings=7, smooth=False)
    sphere("Head", 0.62, (1.2, 0, 2.0), fur, segs=10, rings=7, smooth=False)
    cone("Muzzle", 0.3, 0.05, 0.7, (1.8, 0, 1.9), fur, rot=(0, math.pi / 2, 0), verts=6)
    for s in (-1, 1):
        side = "L" if s < 0 else "R"
        cone(f"Ear{side}", 0.3, 0.0, 0.8, (1.05, s * 0.35, 2.75), fur, rot=(s * 0.25, 0, 0), verts=4)
        sphere(f"Eye{side}", 0.1, (1.68, s * 0.25, 2.15), eye, segs=6, rings=4)
        cube(f"Mark{side}", (0.5, 0.05, 0.12), (0.1, s * 0.7, 1.45), mark)
        for fx in (-0.7, 0.6):
            cyl(f"Leg{side}{'B' if fx < 0 else 'F'}", 0.15, 0.9, (fx, s * 0.4, 0.45), fur, verts=6)
    sphere("TailLantern", 0.6, (-1.7, 0, 2.0), tail, scale=(1.3, 0.8, 0.8), segs=10, rings=8)
    cone("TailBase", 0.3, 0.45, 0.9, (-1.15, 0, 1.6), fur, rot=(0, -1.1, 0), verts=6)
    root_box((2, 1.5, 2), (0, 0, 1.2))
    preview_and_export("GlimmerFox")


def bramble_pup():
    """Filhote de Espinheiro: bolinha de galhos com espinhos. Sem ponto fraco."""
    reset()
    bark = mat("PupBark", (0.35, 0.45, 0.2), rough=0.95)
    thorn = mat("Thorn", (0.55, 0.4, 0.2))
    eye = mat("PupEye", (1, 0.9, 0.3), emission=3)
    sphere("Body", 1.0, (0, 0, 1.1), bark, scale=(1.2, 1, 0.9), segs=8, rings=6, smooth=False)
    for k in range(9):
        a = k / 9 * math.pi * 2
        cone(f"Thorn{k}", 0.15, 0.0, 0.7, (math.cos(a) * 0.9, math.sin(a) * 0.8, 1.5), thorn, rot=(math.sin(a) * -0.9, math.cos(a) * 0.9, 0), verts=4)
    for s in (-1, 1):
        sphere(f"Eye{'L' if s < 0 else 'R'}", 0.13, (1.1, s * 0.3, 1.3), eye, segs=6, rings=4)
        for fx in (-0.5, 0.5):
            cyl(f"Leg{'L' if s < 0 else 'R'}{fx}", 0.12, 0.6, (fx, s * 0.5, 0.3), bark, verts=5)
    root_box((2.5, 2, 2), (0, 0, 1))
    preview_and_export("Mob_BramblePup")


def hollow_antler_stag():
    """Cervo de Galhos Ocos (raro): chifres de madeira oca com luz dentro. Ponto fraco: Antlers."""
    reset()
    fur = mat("StagPale", (0.86, 0.84, 0.78))
    wood = mat("HollowWood", (0.4, 0.3, 0.2), rough=0.9)
    glow = mat("AntlerLight", (0.6, 0.9, 1.0), emission=4)
    sphere("Body", 1.5, (0, 0, 3.6), fur, scale=(1.6, 0.8, 0.85), segs=10, rings=6, smooth=False)
    cyl("Neck", 0.45, 1.8, (2.1, 0, 4.6), fur, rot=(0, 0.7, 0), verts=6)
    sphere("Head", 0.6, (2.8, 0, 5.4), fur, scale=(1.4, 0.8, 0.8), segs=8, rings=6, smooth=False)
    parts = []
    for s in (-1, 1):
        side = "L" if s < 0 else "R"
        parts.append(cyl(f"Ant{side}0", 0.14, 1.6, (2.6, s * 0.5, 6.4), wood, rot=(s * -0.4, -0.2, 0), verts=5))
        parts.append(cyl(f"Ant{side}1", 0.11, 1.1, (2.4, s * 0.95, 7.2), wood, rot=(s * -0.9, -0.4, 0), verts=5))
        parts.append(cyl(f"Ant{side}2", 0.11, 0.9, (2.9, s * 0.75, 7.3), wood, rot=(s * -0.2, 0.5, 0), verts=5))
        sphere(f"AntlerLight{side}", 0.22, (2.5, s * 0.7, 6.9), glow, segs=6, rings=4)
        for fx in (-1.6, 1.4):
            cyl(f"Leg{side}{'B' if fx < 0 else 'F'}", 0.2, 2.8, (fx, s * 0.55, 1.4), fur, verts=6)
    join(parts, "Antlers")
    root_box((6, 3, 6), (0, 0, 3))
    preview_and_export("Mob_HollowAntlerStag")


def moss_root():
    """Raiz do Golem (fase 3): tronco retorcido com nó brilhante."""
    reset()
    bark = mat("RootBark2", (0.33, 0.22, 0.12), rough=0.95)
    moss = mat("RootMoss", (0.25, 0.5, 0.2))
    glow = mat("RootGlow", (0.3, 1.0, 0.75), emission=4)
    for k in range(4):
        cyl(f"Trunk{k}", 0.9 - k * 0.15, 1.6, (math.sin(k) * 0.3, math.cos(k) * 0.3, 0.8 + k * 1.4), bark, rot=(0.15 * math.sin(k * 2), 0.15 * math.cos(k * 2), 0), verts=7)
    cube("MossCap", (1.6, 1.6, 0.4), (0, 0, 6.0), moss)
    sphere("Knot", 0.45, (0, -0.75, 3.0), glow, segs=8, rings=6)
    root_box((2.5, 2.5, 6), (0, 0, 3))
    preview_and_export("Mob_MossRoot")


if __name__ == "__main__":
    for fn in (bramble_pup, pebble_serpent, drum_boar, knife_firefly, spore_cap, hollow_antler_stag, moss_root, moss_golem, glimmer_fox):
        fn()
