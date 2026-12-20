import bpy
import os
import sys
from pathlib import Path

def args_after_separator():
    values = sys.argv
    if "--" not in values:
        raise RuntimeError("Expected -- followed by --input and --output arguments")
    values = values[values.index("--") + 1:]
    result = {}
    i = 0
    while i < len(values):
        if values[i].startswith("--") and i + 1 < len(values):
            result[values[i][2:]] = values[i + 1]
            i += 2
        else:
            i += 1
    return result

args = args_after_separator()
source = Path(args["input"]).resolve()
output = Path(args["output"]).resolve()
scale = float(args.get("scale", "39.3701"))
output.mkdir(parents=True, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
mesh_objects = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
if not mesh_objects:
    raise RuntimeError("The GLB did not contain any mesh objects.")

triangles = []
all_positions = []
for obj in mesh_objects:
    depsgraph = bpy.context.evaluated_depsgraph_get()
    evaluated = obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    try:
        mesh.calc_loop_triangles()
        uv_layer = mesh.uv_layers.active.data if mesh.uv_layers.active else None
        normal_matrix = obj.matrix_world.to_3x3().inverted().transposed()
        for tri in mesh.loop_triangles:
            verts = []
            for loop_index in tri.loops:
                loop = mesh.loops[loop_index]
                vertex = mesh.vertices[loop.vertex_index]
                world = obj.matrix_world @ vertex.co
                normal = normal_matrix @ loop.normal
                normal.normalize()
                sx, sy, sz = (-world.y * scale, world.x * scale, world.z * scale)
                snx, sny, snz = (-normal.y, normal.x, normal.z)
                uv = uv_layer[loop_index].uv if uv_layer else (0.0, 0.0)
                verts.append((sx, sy, sz, snx, sny, snz, float(uv.x), 1.0 - float(uv.y)))
                all_positions.append((sx, sy, sz))
            triangles.append(verts)
    finally:
        evaluated.to_mesh_clear()

if not triangles:
    raise RuntimeError("The GLB meshes contained no exportable triangles.")

mins = [min(p[i] for p in all_positions) for i in range(3)]
maxs = [max(p[i] for p in all_positions) for i in range(3)]
center = [(mins[i] + maxs[i]) * 0.5 for i in range(3)]

smd_path = output / "handcuffs.smd"
with smd_path.open("w", encoding="ascii", newline="\n") as f:
    f.write("version 1\nnodes\n0 \"root\" -1\nend\n")
    f.write("skeleton\ntime 0\n0 0 0 0 0 0 0\nend\n")
    f.write("triangles\n")
    for tri in triangles:
        f.write("handcuffs\n")
        for v in tri:
            x, y, z, nx, ny, nz, u, vv = v
            x -= center[0]
            y -= center[1]
            z -= center[2]
            f.write("0 %.6f %.6f %.6f %.6f %.6f %.6f %.6f %.6f 1 0 1.0\n" %
                    (x, y, z, nx, ny, nz, u, vv))
    f.write("end\n")

qc = output / "handcuffs.qc"
qc.write_text(
    '$modelname "weapons/w_advanced_handcuffs.mdl"\n'
    '$body "Body" "handcuffs.smd"\n'
    '$staticprop\n'
    '$surfaceprop "metal"\n'
    '$cdmaterials "models/weapons/advanced_handcuffs"\n'
    '$sequence "idle" "handcuffs.smd" fps 1\n',
    encoding="ascii"
)

print("Exported %d triangles from %d mesh objects." % (len(triangles), len(mesh_objects)))
print("Source-space bounds: %.2f x %.2f x %.2f units" %
      (maxs[0]-mins[0], maxs[1]-mins[1], maxs[2]-mins[2]))
print("SMD:", smd_path)
print("QC:", qc)
