"""Kit de cenário estilizado do Andar 1, seguindo o método do vídeo 1
(docs/RPG-Vault/06 Arte e Pipeline/Tutorial - Folhagem e Pedras no Blender.md).

- Folhagem: textura de folhas brancas em fundo transparente + muitos planos +
  Data Transfer (normais da esfera) para sombra macia de "nuvem de folhas".
- Pedras: Subdivision + Displace (Voronoi) + Decimate, faces chapadas e
  textura assada (cor base com variação, quinas claras, musgo no topo).
Saída: FBX + PNG de textura por asset, .blend do kit e um render de cena.
Uso: python build_environment.py <pasta_saida>
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector

OUT = sys.argv[-1]
os.makedirs(OUT, exist_ok=True)
random.seed(7)


# --------------------------------------------------------------------------- textura da folha
def make_leaf_texture(path, size=512, count=26):
    img = bpy.data.images.new("LeafTex", size, size, alpha=True)
    px = [0.0] * (size * size * 4)
    rnd = random.Random(3)
    leaves = []
    for _ in range(count):
        cx, cy = rnd.uniform(0.1, 0.9) * size, rnd.uniform(0.1, 0.9) * size
        a = rnd.uniform(-0.5, 0.5) + math.pi / 2
        rx, ry = rnd.uniform(0.09, 0.13) * size, rnd.uniform(0.04, 0.06) * size
        leaves.append((cx, cy, a, rx, ry))
    for y in range(size):
        for x in range(size):
            best = 0.0
            for cx, cy, a, rx, ry in leaves:
                dx, dy = x - cx, y - cy
                u = dx * math.cos(a) + dy * math.sin(a)
                v = -dx * math.sin(a) + dy * math.cos(a)
                d = (u / rx) ** 2 + (v / ry) ** 2
                if d < 1.0:
                    # borda macia (efeito "desfoque gaussiano" do tutorial)
                    best = max(best, min(1.0, (1.0 - d) * 4.0))
            i = (y * size + x) * 4
            # branco puro: a cor vem do material/SurfaceAppearance (tingível)
            px[i : i + 4] = (1.0, 1.0, 1.0, best)
    img.pixels = px
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img


# --------------------------------------------------------------------------- materiais
def leaf_material(img, tint):
    m = bpy.data.materials.new(f"Leaves_{tint}")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    mix.inputs["B"].default_value = (*tint, 1)
    nt.links.new(tex.outputs["Color"], mix.inputs["A"])
    nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 1.0
    bsdf.inputs["Specular IOR Level"].default_value = 0.0
    m.surface_render_method = "DITHERED"
    return m


def flat_material(name, rgb):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = 1.0
    bsdf.inputs["Specular IOR Level"].default_value = 0.0
    return m


def apply_all(obj):
    bpy.context.view_layer.objects.active = obj
    for mod in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)


# --------------------------------------------------------------------------- folhagem
def foliage_cluster(name, center, radius, leaf_mat, cards=70):
    """Nuvem de folhas: planos espalhados numa esfera + normais da esfera."""
    rnd = random.Random(hash(name) & 0xFFFF)
    verts, faces = [], []
    for _ in range(cards):
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 0.8))).normalized()
        p = d * radius * rnd.uniform(0.45, 1.0)
        s = radius * rnd.uniform(0.45, 0.7)
        # plano orientado aleatoriamente, levemente voltado para fora
        n = (d + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * 0.8).normalized()
        t = n.orthogonal().normalized()
        b = n.cross(t)
        base = len(verts)
        for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            verts.append(p + (t * su + b * sv) * s)
        faces.append((base, base + 1, base + 2, base + 3))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in verts], [], faces)
    uv = mesh.uv_layers.new()
    for poly in mesh.polygons:
        for k, li in enumerate(poly.loop_indices):
            uv.data[li].uv = ((0, 0), (1, 0), (1, 1), (0, 1))[k]
    obj = bpy.data.objects.new(name, mesh)
    obj.location = center
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(leaf_mat)

    # esfera "proxy" + Data Transfer de normais (o truque do vídeo)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=radius * 0.9, location=Vector(center) + Vector((0, 0, -radius * 0.15)))
    proxy = bpy.context.active_object
    bpy.ops.object.shade_smooth()
    mod = obj.modifiers.new("Normals", "DATA_TRANSFER")
    mod.object = proxy
    mod.use_loop_data = True
    mod.data_types_loops = {"CUSTOM_NORMAL"}
    mod.loop_mapping = "POLYINTERP_NEAREST"
    apply_all(obj)
    bpy.data.objects.remove(proxy, do_unlink=True)
    return obj


def trunk(name, height, bark_mat, lean=0.25, branches=3, seed=1):
    """Tronco + galhos com Skin modifier (forma orgânica afinando)."""
    rnd = random.Random(seed)
    verts = [(0, 0, 0)]
    edges = []
    radii = [0.55]
    pts = 6
    for i in range(1, pts + 1):
        t = i / pts
        verts.append((math.sin(t * 2.0) * lean * height * 0.15, 0, t * height))
        edges.append((i - 1, i))
        radii.append(0.55 * (1 - t * 0.7))
    tips = []
    for k in range(branches):
        start = rnd.randint(3, pts - 1)
        a = k / branches * math.pi * 2 + rnd.uniform(-0.4, 0.4)
        sx, sy, sz = verts[start]
        end = (sx + math.cos(a) * height * 0.35, sy + math.sin(a) * height * 0.35, sz + height * 0.25)
        verts.append(end)
        edges.append((start, len(verts) - 1))
        radii.append(0.12)
        tips.append(Vector(end))
    tips.append(Vector(verts[pts]))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, edges, [])
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    skin = obj.modifiers.new("Skin", "SKIN")
    for i, r in enumerate(radii):
        obj.data.skin_vertices[0].data[i].radius = (r, r)
    obj.data.skin_vertices[0].data[0].use_root = True
    sub = obj.modifiers.new("Sub", "SUBSURF")
    sub.levels = 1
    sub.render_levels = 1
    _ = skin
    apply_all(obj)
    obj.data.materials.append(bark_mat)
    for p in obj.data.polygons:
        p.use_smooth = False
    return obj, tips


def make_tree(name, loc, leaf_mat, bark_mat, height=9.0, seed=1):
    t, tips = trunk(name + "_Trunk", height, bark_mat, seed=seed)
    t.location = loc
    parts = [t]
    for i, tip in enumerate(tips):
        r = 2.4 if i == len(tips) - 1 else 1.9
        parts.append(foliage_cluster(f"{name}_Leaves{i}", Vector(loc) + tip + Vector((0, 0, r * 0.5)), r, leaf_mat, cards=60))
    return parts


# --------------------------------------------------------------------------- pedras
def make_rock(name, loc, size, seed):
    bpy.ops.mesh.primitive_cube_add(size=2, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = (size * random.uniform(0.9, 1.3), size * random.uniform(0.8, 1.05), size * random.uniform(0.8, 1.1))
    bpy.ops.object.transform_apply(scale=True)
    sub = o.modifiers.new("Sub", "SUBSURF")
    sub.levels = 4
    sub.render_levels = 4
    tex = bpy.data.textures.new(name + "_Vor", "VORONOI")
    tex.noise_scale = 1.0 * size
    disp = o.modifiers.new("Disp", "DISPLACE")
    disp.texture = tex
    disp.strength = 0.35 * size
    disp.texture_coords = "OBJECT"
    dec = o.modifiers.new("Dec", "DECIMATE")
    dec.ratio = 0.035
    o.location.z += size * random.uniform(0.35, 0.55)
    o.rotation_euler.z = seed * 1.7
    apply_all(o)
    bpy.ops.object.shade_flat()
    paint_rock(o)
    return o


def paint_rock(o):
    """Cor por face via atributo: variação de pedra, quinas claras, musgo no topo.
    (é a "textura pintada" do tutorial; para o Roblox é assada numa PNG no export)"""
    me = o.data
    col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    rnd = random.Random(len(me.polygons))
    stone = Vector((0.30, 0.29, 0.28))
    moss = Vector((0.16, 0.36, 0.10))
    for p in me.polygons:
        n = p.normal
        c = stone * rnd.uniform(0.85, 1.12)
        if n.z > 0.72:
            c = moss * rnd.uniform(0.9, 1.1)
        elif n.z > 0.45:
            c = c.lerp(moss, 0.45)
        elif n.z < -0.3:
            c = c * 0.75
        for li in p.loop_indices:
            col.data[li].color = (c.x, c.y, c.z, 1)
    m = bpy.data.materials.new(o.name + "_Mat")
    m.use_nodes = True
    nt = m.node_tree
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    bsdf = nt.nodes["Principled BSDF"]
    nt.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 1.0
    bsdf.inputs["Specular IOR Level"].default_value = 0.0
    o.data.materials.append(m)


def bake_to_png(o, path, res=512):
    """Assa a cor (atributo) numa textura PNG + UV, para o Roblox (SurfaceAppearance/Import 3D)."""
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    img = bpy.data.images.new(o.name + "_Tex", res, res)
    nt = o.active_material.node_tree
    node = nt.nodes.new("ShaderNodeTexImage")
    node.image = img
    nt.nodes.active = node
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 4
    scene.render.bake.use_pass_direct = False
    scene.render.bake.use_pass_indirect = False
    scene.render.bake.margin = 4
    bpy.ops.object.bake(type="DIFFUSE")
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    # material final usa a textura assada (é o que o FBX leva para o Roblox)
    bsdf = nt.nodes["Principled BSDF"]
    nt.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])


def export_fbx(objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"}, axis_forward="-Z", axis_up="Y", path_mode="COPY", embed_textures=False)


# --------------------------------------------------------------------------- cena
def scene_setup():
    scene = bpy.context.scene
    # chão de grama + trilha
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, 0))
    ground = bpy.context.active_object
    ground.data.materials.append(flat_material("Grass", (0.13, 0.30, 0.07)))
    bpy.ops.mesh.primitive_plane_add(size=1, location=(4, -6, 0.02))
    path = bpy.context.active_object
    path.scale = (3, 30, 1)
    path.rotation_euler.z = 0.35
    path.data.materials.append(flat_material("Dirt", (0.32, 0.2, 0.1)))

    # mundo: céu azul, luz ambiente azulada (sombras azuis do tutorial)
    world = bpy.data.worlds.new("Sky")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes["Background"]
    sky = nt.nodes.new("ShaderNodeTexGradient")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Rotation"].default_value = (0, math.pi / 2, 0)
    nt.links.new(coord.outputs["Generated"], mapping.inputs["Vector"])
    nt.links.new(mapping.outputs["Vector"], sky.inputs["Vector"])
    nt.links.new(sky.outputs["Fac"], ramp.inputs["Fac"])
    ramp.color_ramp.elements[0].color = (0.18, 0.4, 0.95, 1)
    ramp.color_ramp.elements[1].color = (0.6, 0.78, 1.0, 1)
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.7
    scene.world = world

    # sol amarelado
    bpy.ops.object.light_add(type="SUN", location=(10, -10, 20))
    sun = bpy.context.active_object
    sun.data.energy = 3.0
    sun.data.color = (1.0, 0.92, 0.75)
    sun.data.angle = math.radians(3)
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(35))

    # câmera do ponto de vista do jogador
    bpy.ops.object.camera_add(location=(16, -26, 7.5))
    cam = bpy.context.active_object
    cam.data.lens = 32
    cam.rotation_euler = (Vector((0, 2, 3.0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Punchy"


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    leaf_img = make_leaf_texture(os.path.join(OUT, "Leaf_White.png"))
    green = leaf_material(leaf_img, (0.12, 0.42, 0.08))
    lime = leaf_material(leaf_img, (0.25, 0.55, 0.1))
    bark = flat_material("Bark", (0.2, 0.11, 0.06))

    # assets isolados para export
    tree = make_tree("Env_Tree_A", (0, 0, 0), green, bark, height=9, seed=2)
    export_fbx(tree, os.path.join(OUT, "Env_Tree_A.fbx"))
    bush = [foliage_cluster("Env_Bush_A", (0, 0, 1.2), 1.6, lime, cards=45)]
    export_fbx(bush, os.path.join(OUT, "Env_Bush_A.fbx"))
    rocks = []
    for i in range(3):
        r = make_rock(f"Env_Rock_{chr(65 + i)}", (0, 0, 0), 1.5 + i * 0.8, i + 1)
        bake_to_png(r, os.path.join(OUT, f"{r.name}_Tex.png"))
        export_fbx([r], os.path.join(OUT, f"{r.name}.fbx"))
        rocks.append(r)

    # cena de demonstração montada com os mesmos assets
    for o in tree + bush + rocks:
        o.hide_render = True
        o.hide_set(True)
    scene_setup()
    rnd = random.Random(11)
    placements = [((-6, 6, 0), 10, 3), ((5, 12, 0), 8, 4), ((-14, 16, 0), 11, 5), ((14, 4, 0), 7.5, 6), ((-2, 22, 0), 12, 7)]
    for i, (loc, h, s) in enumerate(placements):
        make_tree(f"Scene_Tree{i}", loc, green if i % 2 else lime, bark, height=h, seed=s)
    for i in range(9):
        a = rnd.uniform(0, math.pi * 2)
        d = rnd.uniform(3, 15)
        foliage_cluster(f"Scene_Bush{i}", (math.cos(a) * d, math.sin(a) * d + 6, 0.9), rnd.uniform(1.0, 1.7), lime if i % 2 else green, cards=40)
    for i in range(6):
        make_rock(f"Scene_Rock{i}", (rnd.uniform(-10, 10), rnd.uniform(-2, 14), 0), rnd.uniform(0.8, 2.4), i + 5)
    bpy.context.scene.render.filepath = os.path.join(OUT, "_scene_preview.png")
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "Env_Kit_Andar1.blend"))
    print("[OK] kit de cenário gerado")


main()
