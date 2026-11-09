#!/usr/bin/env python3
"""
Sync eItems items_en.json weapon attributes with CS2 weapon vdata values.
Uses the same mapping as sync_vdata.py (attribute names use underscores here).
"""

import json
import sys

sys.path.insert(0, "/home/claude")
from sync_vdata import M, SPECIAL, parse_vdata, get_vdata_value

VDATA_PATH = "/mnt/user-data/uploads/weapons_vdata.txt"
ITEMS_EN_PATH = "/mnt/user-data/uploads/items_en.json"
OUT_PATH = "/home/claude/items_en_updated.json"
REPORT_PATH = "/home/claude/items_en_sync_report.txt"


def to_json_number(val, old_val):
    """Keep ints as ints when the value is integral and old was int."""
    if isinstance(val, bool):
        return 1 if val else 0
    f = float(val)
    if f == int(f) and isinstance(old_val, int):
        return int(f)
    if f == int(f) and not isinstance(old_val, float):
        return int(f)
    return round(f, 6)


def main():
    vdata = parse_vdata(VDATA_PATH)

    with open(ITEMS_EN_PATH, "r", encoding="utf-8-sig") as f:
        data = json.load(f)

    report = []
    changes = 0
    weapons_touched = set()

    for w in data.get("weapons", []):
        class_name = w.get("class_name", "")
        prefab_name = class_name + "_prefab"
        if prefab_name not in vdata:
            continue
        attrs = w.get("attributes")
        if not attrs:
            continue

        fields = vdata[prefab_name]

        for attr_key in list(attrs.keys()):
            # items_en.json uses underscores; mapping table uses spaces
            attr_spaced = attr_key.replace("_", " ")
            old_val = attrs[attr_key]
            new_val = None

            if attr_spaced in M:
                field, index, scale = M[attr_spaced]
                raw_val = get_vdata_value(fields, field, index)
                if raw_val is None:
                    continue
                if scale == "bool":
                    new_val = raw_val
                else:
                    new_val = raw_val * scale if not isinstance(raw_val, bool) else raw_val
            elif attr_spaced in SPECIAL:
                if attr_spaced == "primary reserve ammo max":
                    reserve = fields.get("m_nPrimaryReserveAmmoMax")
                    clip = fields.get("m_iMaxClip1", 0)
                else:
                    reserve = fields.get("m_nSecondaryReserveAmmoMax")
                    clip = fields.get("m_iMaxClip2", 0)
                if reserve is None:
                    continue
                new_val = reserve * clip if (fields.get("m_bReserveAmmoAsClips") and clip) else reserve
            else:
                continue

            new_json = to_json_number(new_val, old_val)

            try:
                if abs(float(old_val) - float(new_json)) < 1e-4:
                    continue
            except (TypeError, ValueError):
                continue

            attrs[attr_key] = new_json
            changes += 1
            weapons_touched.add(class_name)
            report.append(f'{class_name}: "{attr_key}" {old_val} -> {new_json}')

    with open(OUT_PATH, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)

    with open(REPORT_PATH, "w", encoding="utf-8") as f:
        f.write(f"Total changes: {changes} across {len(weapons_touched)} weapons\n\n")
        f.write("\n".join(report))

    print(f"Applied {changes} changes across {len(weapons_touched)} weapons")


if __name__ == "__main__":
    main()
