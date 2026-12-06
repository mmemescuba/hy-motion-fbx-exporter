"""Validate FBX container and animation curves using installed Autodesk SDK."""
import math
import sys
from pathlib import Path

def check(path):
    import fbx
    path = Path(path)
    if not path.is_file() or path.stat().st_size == 0:
        raise ValueError("Missing or empty FBX")
    manager = fbx.FbxManager.Create()
    try:
        settings = fbx.FbxIOSettings.Create(manager, fbx.IOSROOT)
        manager.SetIOSettings(settings)
        importer = fbx.FbxImporter.Create(manager, "")
        if not importer.Initialize(str(path), -1, settings):
            raise ValueError(importer.GetStatus().GetErrorString())
        scene = fbx.FbxScene.Create(manager, "smoke")
        if not importer.Import(scene):
            raise ValueError(importer.GetStatus().GetErrorString())
        stacks = scene.GetSrcObjectCount(fbx.FbxCriteria.ObjectType(fbx.FbxAnimStack.ClassId))
        if stacks < 1:
            raise ValueError("No animation stack")
        count = 0
        def visit(node, layer):
            nonlocal count
            for prop in (node.LclTranslation, node.LclRotation, node.LclScaling):
                for axis in ("X", "Y", "Z"):
                    curve = prop.GetCurve(layer, axis)
                    if curve:
                        values = [curve.KeyGetValue(i) for i in range(curve.KeyGetCount())]
                        if not all(math.isfinite(v) for v in values):
                            raise ValueError("Nonfinite animation key")
                        if len(values) > 1 and max(values) - min(values) > 1e-5:
                            count += 1
            for i in range(node.GetChildCount()):
                visit(node.GetChild(i), layer)
        for i in range(stacks):
            stack = scene.GetSrcObject(fbx.FbxCriteria.ObjectType(fbx.FbxAnimStack.ClassId), i)
            for j in range(stack.GetMemberCount(fbx.FbxCriteria.ObjectType(fbx.FbxAnimLayer.ClassId))):
                layer = stack.GetMember(fbx.FbxCriteria.ObjectType(fbx.FbxAnimLayer.ClassId), j)
                visit(scene.GetRootNode(), layer)
        if not count:
            raise ValueError("No varying transform curves")
        print(f"PASS: {stacks} stacks, {count} varying finite curves, {path.stat().st_size} bytes")
    finally:
        manager.Destroy()

if __name__ == "__main__":
    check(sys.argv[1])
