#!/usr/bin/env python3
"""
Sync CS:GO items_game.txt weapon attributes with CS2 weapon vdata values.
Only touches gameplay attributes; models/sounds/assets are ignored.
Only updates attributes that already exist in each weapon prefab (conservative).
"""

import re
import sys

VDATA_PATH = "/mnt/user-data/uploads/weapons_vdata.txt"
ITEMS_PATH = "/mnt/user-data/uploads/items_game.txt"
OUT_PATH = "/home/claude/items_game_updated.txt"
REPORT_PATH = "/home/claude/vdata_sync_report.txt"

# ============================================================
# CS:GO attribute -> CS2 vdata field mapping
# (field, index, scale)  index: None = scalar (or [0] if array), 0/1 = array slot
# ============================================================
M = {
    # Direct scalars
    "damage":                          ("m_nDamage", None, 1),
    "kill award":                      ("m_nKillAward", None, 1),
    "primary clip size":               ("m_iMaxClip1", None, 1),
    "secondary clip size":             ("m_iMaxClip2", None, 1),
    "primary default clip size":       ("m_iDefaultClip1", None, 1),
    "secondary default clip size":     ("m_iDefaultClip2", None, 1),
    "bullets":                         ("m_nNumBullets", None, 1),
    "weapon weight":                   ("m_iWeight", None, 1),
    "rumble effect":                   ("m_iRumbleEffect", None, 1),
    "in game price":                   ("m_nPrice", None, 1),
    "recoil seed":                     ("m_nRecoilSeed", None, 1),
    "spread seed":                     ("m_nSpreadSeed", None, 1),
    "headshot multiplier":             ("m_flHeadshotMultiplier", None, 1),
    "armor ratio":                     ("m_flArmorRatio", None, 1),
    "penetration":                     ("m_flPenetration", None, 1),
    "range":                           ("m_flRange", None, 1),
    "range modifier":                  ("m_flRangeModifier", None, 1),
    "flinch velocity modifier large":  ("m_flFlinchVelocityModifierLarge", None, 1),
    "flinch velocity modifier small":  ("m_flFlinchVelocityModifierSmall", None, 1),
    "crosshair min distance":          ("m_nCrosshairMinDistance", None, 1),
    "crosshair delta distance":        ("m_nCrosshairDeltaDistance", None, 1),
    "attack movespeed factor":         ("m_flAttackMovespeedFactor", None, 1),
    "zoom levels":                     ("m_nZoomLevels", None, 1),
    "zoom fov 1":                      ("m_nZoomFOV1", None, 1),
    "zoom fov 2":                      ("m_nZoomFOV2", None, 1),
    "zoom time 0":                     ("m_flZoomTime0", None, 1),
    "zoom time 1":                     ("m_flZoomTime1", None, 1),
    "zoom time 2":                     ("m_flZoomTime2", None, 1),
    "cycletime when in burst mode":    ("m_flCycleTimeWhenInBurstMode", None, 1),
    "time between burst shots":        ("m_flTimeBetweenBurstShots", None, 1),
    "recovery time crouch":            ("m_flRecoveryTimeCrouch", None, 1),
    "recovery time stand":             ("m_flRecoveryTimeStand", None, 1),
    "recovery time crouch final":      ("m_flRecoveryTimeCrouchFinal", None, 1),
    "recovery time stand final":       ("m_flRecoveryTimeStandFinal", None, 1),
    "recovery transition start bullet":("m_nRecoveryTransitionStartBullet", None, 1),
    "recovery transition end bullet":  ("m_nRecoveryTransitionEndBullet", None, 1),
    "tracer frequency":                ("m_nTracerFrequency", None, 1),

    # Booleans
    "is full auto":                    ("m_bIsFullAuto", None, "bool"),
    "is melee weapon":                 ("m_bMeleeWeapon", None, "bool"),
    "has burst mode":                  ("m_bHasBurstMode", None, "bool"),
    "is revolver":                     ("m_bIsRevolver", None, "bool"),
    "cannot shoot underwater":         ("m_bCannotShootUnderwater", None, "bool"),
    "unzoom after shot":               ("m_bUnzoomsAfterShot", None, "bool"),
    "hide view model zoomed":          ("m_bHideViewModelWhenZoomed", None, "bool"),
    "allow hand flipping":             ("m_bAllowFlipping", None, "bool"),
    "model right handed":              ("m_bBuiltRightHanded", None, "bool"),

    # x1000 scaled scalars
    "inaccuracy jump initial":         ("m_flInaccuracyJumpInitial", None, 1000),
    "inaccuracy jump apex":            ("m_flInaccuracyJumpApex", None, 1000),
    "inaccuracy reload":               ("m_flInaccuracyReload", None, 1000),
    "inaccuracy pitch shift":          ("m_flInaccuracyPitchShift", None, 1),
    "inaccuracy alt sound threshold":  ("m_flInaccuracyAltSoundThreshold", None, 1),

    # Array pairs [primary, alt] - direct
    "max player speed":                ("m_flMaxSpeed", 0, 1),
    "max player speed alt":            ("m_flMaxSpeed", 1, 1),
    "recoil angle":                    ("m_flRecoilAngle", 0, 1),
    "recoil angle alt":                ("m_flRecoilAngle", 1, 1),
    "recoil angle variance":           ("m_flRecoilAngleVariance", 0, 1),
    "recoil angle variance alt":       ("m_flRecoilAngleVariance", 1, 1),
    "recoil magnitude":                ("m_flRecoilMagnitude", 0, 1),
    "recoil magnitude alt":            ("m_flRecoilMagnitude", 1, 1),
    "recoil magnitude variance":       ("m_flRecoilMagnitudeVariance", 0, 1),
    "recoil magnitude variance alt":   ("m_flRecoilMagnitudeVariance", 1, 1),
    "cycletime":                       ("m_flCycleTime", 0, 1),
    "cycletime alt":                   ("m_flCycleTime", 1, 1),

    # Array pairs [primary, alt] - x1000
    "spread":                          ("m_flSpread", 0, 1000),
    "spread alt":                      ("m_flSpread", 1, 1000),
    "inaccuracy crouch":               ("m_flInaccuracyCrouch", 0, 1000),
    "inaccuracy crouch alt":           ("m_flInaccuracyCrouch", 1, 1000),
    "inaccuracy stand":                ("m_flInaccuracyStand", 0, 1000),
    "inaccuracy stand alt":            ("m_flInaccuracyStand", 1, 1000),
    "inaccuracy jump":                 ("m_flInaccuracyJump", 0, 1000),
    "inaccuracy jump alt":             ("m_flInaccuracyJump", 1, 1000),
    "inaccuracy land":                 ("m_flInaccuracyLand", 0, 1000),
    "inaccuracy land alt":             ("m_flInaccuracyLand", 1, 1000),
    "inaccuracy ladder":               ("m_flInaccuracyLadder", 0, 1000),
    "inaccuracy ladder alt":           ("m_flInaccuracyLadder", 1, 1000),
    "inaccuracy fire":                 ("m_flInaccuracyFire", 0, 1000),
    "inaccuracy fire alt":             ("m_flInaccuracyFire", 1, 1000),
    "inaccuracy move":                 ("m_flInaccuracyMove", 0, 1000),
    "inaccuracy move alt":             ("m_flInaccuracyMove", 1, 1000),
}

# Attributes needing special handling
SPECIAL = {"primary reserve ammo max", "secondary reserve ammo max"}


# ============================================================
# CS2 KV3 vdata parser (only what we need)
# ============================================================
def parse_vdata(path):
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        lines = [l.rstrip("\r\n") for l in f]

    weapons = {}
    i = 0
    n = len(lines)

    while i < n:
        m = re.match(r'^\s{4}(weapon_\w+)\s*=\s*$', lines[i])
        if m and i + 1 < n and lines[i + 1].strip() == "{":
            name = m.group(1)
            fields = {}
            depth = 1
            i += 2
            while i < n and depth > 0:
                s = lines[i].strip()
                if s == "{":
                    depth += 1
                elif s == "}":
                    depth -= 1
                elif depth == 1:
                    # key = [   (array start)
                    am = re.match(r'^(\w+)\s*=\s*$', s)
                    if am and i + 1 < n and lines[i + 1].strip() == "[":
                        key = am.group(1)
                        arr = []
                        i += 2
                        while i < n:
                            t = lines[i].strip()
                            if t == "]":
                                break
                            t = t.rstrip(",")
                            try:
                                arr.append(float(t))
                            except ValueError:
                                pass
                            i += 1
                        fields[key] = arr
                    else:
                        # key = value
                        kv = re.match(r'^(\w+)\s*=\s*(.+?)\s*$', s)
                        if kv:
                            key, val = kv.group(1), kv.group(2)
                            if val in ("true", "false"):
                                fields[key] = (val == "true")
                            elif re.match(r'^-?\d+$', val):
                                fields[key] = int(val)
                            elif re.match(r'^-?\d*\.\d+$', val):
                                fields[key] = float(val)
                            elif val.startswith('"') and val.endswith('"'):
                                fields[key] = val.strip('"')
                            # else: resource_name:, soundevent:, etc - skip
                i += 1
            weapons[name] = fields
        else:
            i += 1

    return weapons


def get_vdata_value(fields, field, index):
    if field not in fields:
        return None
    v = fields[field]
    if isinstance(v, list):
        idx = index if index is not None else 0
        if idx < len(v):
            return v[idx]
        return None
    else:
        # scalar - only valid for index None or 0
        if index in (None, 0):
            return v
        return None


def fmt_value(new_val, old_str):
    """Format the new value in the same style as the old string."""
    if isinstance(new_val, bool):
        return "1" if new_val else "0"
    if "." in old_str:
        return f"{float(new_val):.6f}"
    # Old was integer-styled
    if float(new_val) == int(float(new_val)):
        return str(int(float(new_val)))
    return f"{float(new_val):.6f}"


def values_equal(old_str, new_str):
    try:
        return abs(float(old_str) - float(new_str)) < 1e-4
    except ValueError:
        return old_str == new_str


# ============================================================
# Main
# ============================================================
def main():
    vdata = parse_vdata(VDATA_PATH)
    print(f"Parsed {len(vdata)} vdata entries")

    with open(ITEMS_PATH, "r", encoding="utf-8", errors="replace", newline="") as f:
        lines = f.readlines()

    report = []
    changes = 0
    weapons_touched = set()

    # Walk items_game, track current weapon prefab and whether inside its attributes block
    depth = 0
    current_prefab = None
    prefab_depth = 0
    in_attributes = False
    attr_depth = 0

    for li in range(len(lines)):
        raw = lines[li]
        s = raw.strip().replace("\r", "")

        if s == "{":
            depth += 1
            continue
        if s == "}":
            depth -= 1
            if current_prefab and depth < prefab_depth:
                current_prefab = None
            if in_attributes and depth < attr_depth:
                in_attributes = False
            continue

        # Detect weapon prefab header that exists in vdata
        m = re.match(r'^"(weapon_\w+_prefab)"$', s)
        if m and m.group(1) in vdata:
            current_prefab = m.group(1)
            prefab_depth = depth + 1
            continue

        if current_prefab and s == '"attributes"':
            in_attributes = True
            attr_depth = depth + 1
            continue

        if not (current_prefab and in_attributes):
            continue

        kv = re.match(r'^"(.+?)"\s+"(.*?)"$', s)
        if not kv:
            continue

        attr, old_val = kv.group(1), kv.group(2)
        fields = vdata[current_prefab]
        new_val = None

        if attr in M:
            field, index, scale = M[attr]
            raw_val = get_vdata_value(fields, field, index)
            if raw_val is None:
                continue
            if scale == "bool":
                new_val = raw_val
            else:
                new_val = raw_val * scale if not isinstance(raw_val, bool) else raw_val
        elif attr in SPECIAL:
            if attr == "primary reserve ammo max":
                reserve = fields.get("m_nPrimaryReserveAmmoMax")
                clip = fields.get("m_iMaxClip1", 0)
            else:
                reserve = fields.get("m_nSecondaryReserveAmmoMax")
                clip = fields.get("m_iMaxClip2", 0)
            if reserve is None:
                continue
            if fields.get("m_bReserveAmmoAsClips") and clip:
                new_val = reserve * clip
            else:
                new_val = reserve
        else:
            continue

        new_str = fmt_value(new_val, old_val)
        if values_equal(old_val, new_str):
            continue

        # Replace only the value portion, preserving the rest of the line
        new_line = raw.replace(f'"{old_val}"', f'"{new_str}"', 1)
        # Safety: ensure attribute name still intact
        if f'"{attr}"' in new_line:
            lines[li] = new_line
            changes += 1
            weapons_touched.add(current_prefab)
            report.append(f'{current_prefab}: "{attr}" {old_val} -> {new_str}')

    with open(OUT_PATH, "w", encoding="utf-8", newline="") as f:
        f.writelines(lines)

    with open(REPORT_PATH, "w", encoding="utf-8") as f:
        f.write(f"Total changes: {changes} across {len(weapons_touched)} weapons\n\n")
        f.write("\n".join(report))

    print(f"Applied {changes} changes across {len(weapons_touched)} weapon prefabs")
    print(f"Output: {OUT_PATH}")
    print(f"Report: {REPORT_PATH}")


if __name__ == "__main__":
    main()
