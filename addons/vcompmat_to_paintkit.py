#!/usr/bin/env python3
"""
Convert CS2 composite material files (.vcompmat exported as KV3 text) into
CS:GO items_game.txt paint_kit blocks.

Works for CS2 finishes built on the legacy-style templates (gunsmith, custom
paint, hydrographic, spray, anodized multi, antiqued). Composite-only features
(per-paint material masks, roughness textures, pearlescence masks) have no
CS:GO slot and are reported as notes.

Usage:
    python vcompmat_to_paintkit.py ak_porcelain.txt [more.txt ...]
        [--name gs_ak47_porcelain] [--style 9]
"""

import argparse
import re
import sys

# Template vmat -> CS:GO paint kit style
TEMPLATE_STYLES = {
    "gs_template": 9,       # gunsmith
    "cu_template": 5,       # custom paint job
    "hy_template": 2,       # hydrographic
    "sp_template": 3,       # spray paint
    "am_template": 4,       # anodized multicolored
    "aq_template": 8,       # antiqued (patina)
    "an_template": 1,       # anodized (solid)
    "ao_template": 6,       # anodized airbrushed
}

# style -> pattern folder under customization/paints/
STYLE_FOLDERS = {
    2: "hydrographic", 3: "spray", 4: "anodized_multi",
    5: "custom", 6: "anodized_air", 8: "antiqued", 9: "gunsmith",
}

# Name prefix convention per style for the paint kit name
STYLE_PREFIX = {2: "hy", 3: "sp", 4: "am", 5: "cu", 6: "ao", 8: "aq", 9: "gs"}


def find_blocks_with_name(text):
    """Yield (name, block_text) for every m_strName variable block."""
    for m in re.finditer(r'm_strName = "([^"]+)"', text):
        start = text.rfind("{", 0, m.start())
        depth = 0
        end = start
        for i in range(start, min(len(text), start + 4000)):
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
                if depth == 0:
                    end = i
                    break
        yield m.group(1), text[start:end + 1]


def parse_vcompmat(path):
    text = open(path, encoding="utf-8", errors="replace").read()

    data = {"vars": {}, "textures": {}, "template": None}

    tm = re.search(r'resource_name:"workshop/paintkits/templates/(\w+)\.vmat"', text)
    if tm:
        data["template"] = tm.group(1)

    for name, block in find_blocks_with_name(text):
        v = {}
        fx = re.search(r'm_flValueFloatX = ([\d.-]+)', block)
        fy = re.search(r'm_flValueFloatY = ([\d.-]+)', block)
        xmin = re.search(r'm_flValueFloatX_Min = ([\d.-]+)', block)
        xmax = re.search(r'm_flValueFloatX_Max = ([\d.-]+)', block)
        ymin = re.search(r'm_flValueFloatY_Min = ([\d.-]+)', block)
        ymax = re.search(r'm_flValueFloatY_Max = ([\d.-]+)', block)
        ival = re.search(r'm_nValueIntX = ([\d-]+)', block)
        bval = re.search(r'm_bValueBoolean = (true|false)', block)
        col = re.search(r'm_cValueColor4 = \s*\[\s*(\d+),\s*(\d+),\s*(\d+),', block)
        tex = re.search(r'm_strTextureRuntimeResourcePath = resource_name:"([^"]+)"', block)
        if fx: v["x"] = float(fx.group(1))
        if fy: v["y"] = float(fy.group(1))
        if xmin: v["xmin"] = float(xmin.group(1))
        if xmax: v["xmax"] = float(xmax.group(1))
        if ymin: v["ymin"] = float(ymin.group(1))
        if ymax: v["ymax"] = float(ymax.group(1))
        if ival: v["i"] = int(ival.group(1))
        if bval: v["b"] = (bval.group(1) == "true")
        if col: v["color"] = (col.group(1), col.group(2), col.group(3))
        # Keep first occurrence (assembly section), later counter-parts repeat
        if name not in data["vars"]:
            data["vars"][name] = v
        if tex and name not in data["textures"]:
            data["textures"][name] = tex.group(1)

    return data


def art_base_name(vtex_path):
    """items/.../ak_porcelain_albedo_texture_tga_a86d8420.vtex -> ak_porcelain"""
    base = vtex_path.rsplit("/", 1)[-1]
    base = re.sub(r'\.vtex$', '', base)
    base = re.sub(r'_tga_[0-9a-f]{6,10}$', '', base)
    for suffix in ("_albedo_texture", "_normal_map_texture", "_material_mask",
                   "_roughness_texture", "_pearlescence_mask", "_texture"):
        if base.endswith(suffix):
            return base[: -len(suffix)], suffix
    return base, ""


def fnum(x):
    return f"{x:.6f}"


def convert(path, override_name=None, override_style=None):
    d = parse_vcompmat(path)
    V = d["vars"]
    notes = []

    # Style
    style = override_style
    if style is None:
        style = TEMPLATE_STYLES.get(d["template"] or "")
        if style is None:
            notes.append(f"UNKNOWN template '{d['template']}' - pass --style manually. "
                         "Composite-only finishes cannot be ported directly.")
            style = 9
    folder = STYLE_FOLDERS.get(style, "custom")

    # Pattern / normal names from textures
    pattern = None
    normal = None
    dropped_tex = []
    for var, tex in d["textures"].items():
        if "/default/" in tex:
            continue
        base, suffix = art_base_name(tex)
        if var == "g_tPattern":
            pattern = base
        elif var == "g_tNormal":
            normal = base + "_normal"
        else:
            dropped_tex.append((var, tex))

    kit_name = override_name
    if not kit_name and pattern:
        prefix = STYLE_PREFIX.get(style, "cu")
        kit_name = f"{prefix}_{pattern}"
    if not kit_name:
        kit_name = "PASTE_NAME_HERE"

    # Field assembly
    fields = []
    fields.append(("name", kit_name))
    fields.append(("description_string", f"#PaintKit_{kit_name}"))
    fields.append(("description_tag", f"#PaintKit_{kit_name}_Tag"))
    fields.append(("style", str(style)))
    if pattern:
        fields.append(("pattern", pattern))

    use_normal = V.get("g_bUseNormalMap", {}).get("b", False)
    if use_normal and normal:
        fields.append(("use_normal", "1"))
        fields.append(("normal", normal))

    for i in range(4):
        c = V.get(f"g_vColor{i}", {}).get("color")
        if c:
            fields.append((f"color{i}", f"{c[0]} {c[1]} {c[2]}"))

    ps = V.get("g_flPatternTexCoordScale", {})
    if "x" in ps:
        fields.append(("pattern_scale", fnum(ps["x"])))

    # Phong: no roughness equivalent in CS:GO - seed known-good gunsmith values
    fields.append(("phongexponent", "125"))
    fields.append(("phongintensity", "125"))
    fields.append(("phongalbedoboost", "8"))
    rough = V.get("g_flPaintRoughness", {}).get("x")
    if rough is not None:
        notes.append(f"g_flPaintRoughness = {rough}: no CS:GO equivalent; "
                     "phong values above are seeded defaults (Inheritance) - tune to taste.")

    if V.get("g_bIgnoreWeaponSizeScale", {}).get("b"):
        fields.append(("ignore_weapon_size_scale", "1"))

    fields.append(("only_first_material", "0"))

    # Offsets / rotation: bounds = per-seed randomization range
    off = V.get("g_vPatternTexCoordOffset", {})
    fields.append(("pattern_offset_x_start", fnum(off.get("xmin", off.get("x", 0.0)))))
    fields.append(("pattern_offset_x_end", fnum(off.get("xmax", off.get("x", 0.0)))))
    fields.append(("pattern_offset_y_start", fnum(off.get("ymin", off.get("y", 0.0)))))
    fields.append(("pattern_offset_y_end", fnum(off.get("ymax", off.get("y", 0.0)))))

    rot = V.get("g_flPatternTexCoordRotation", {})
    fields.append(("pattern_rotate_start", fnum(rot.get("xmin", rot.get("x", 0.0)))))
    fields.append(("pattern_rotate_end", fnum(rot.get("xmax", rot.get("x", 0.0)))))

    wear = V.get("g_flWearAmount", {})
    fields.append(("wear_remap_min", fnum(wear.get("xmin", 0.0))))
    fields.append(("wear_remap_max", fnum(wear.get("xmax", 1.0))))

    pearl = V.get("g_flPearlescentScale", {}).get("x", 0.0)
    if pearl:
        fields.append(("pearlescent", fnum(pearl)))

    # Notes on dropped composite-only features
    for var, tex in dropped_tex:
        if var == "g_tPaintByNumberMasks":
            notes.append(f"Per-paint material mask ({tex.rsplit('/',1)[-1]}) has no CS:GO slot - "
                         "color zones come from the weapon-level _masks.vtf. Verify zones visually; "
                         "for CS2-def weapons you own that masks file and can bake CS2 zones into it.")
        elif var == "g_tPaintRoughness":
            notes.append(f"Roughness texture dropped ({tex.rsplit('/',1)[-1]}) - no CS:GO slot.")
        elif var == "g_tPearlescenceMask":
            notes.append(f"Pearlescence mask dropped ({tex.rsplit('/',1)[-1]}).")
        else:
            notes.append(f"Texture not mapped: {var} = {tex}")

    # Emit
    print(f"// ==== {path} -> {kit_name} (style {style}) ====")
    print('\t\t"KIT_ID"')
    print('\t\t{')
    for k, v in fields:
        print(f'\t\t\t"{k}"\t\t"{v}"')
    print('\t\t}')
    print()
    print("// Texture exports (Source2Viewer vtex -> VTF):")
    if pattern:
        print(f"//   albedo  -> materials/models/weapons/customization/paints/{folder}/{pattern}.vtf (DXT5)")
    if use_normal and normal:
        print(f"//   normal  -> materials/models/weapons/customization/paints/{folder}/{normal}.vtf (normal map format)")
    for n in notes:
        print(f"// NOTE: {n}")
    print()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="+")
    ap.add_argument("--name", help="paint kit internal name (default: derived from pattern)")
    ap.add_argument("--style", type=int, help="force CS:GO style id")
    args = ap.parse_args()

    for f in args.files:
        convert(f, args.name if len(args.files) == 1 else None, args.style)


if __name__ == "__main__":
    main()
