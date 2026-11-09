#!/usr/bin/env python3
"""
Port CS2 music kit *definitions* to CS:GO:
  1. items_game.txt      -> new "music_definitions" entries (keeps CS2 IDs when free)
  2. csgo_english.txt    -> musickit_<name> / _desc tokens (UTF-16 LE preserved)
  3. items_en.json       -> eItems music_kits entries {def_index, item_name}

This handles the econ/definition side only. Each kit additionally needs its
soundevents ported (port_music_kit.py) plus the MP3s to actually play.

Usage:
    python port_music_defs.py \
        --cs2-items items_game_CS2.txt --cs2-loc csgo_english_CS2.txt \
        --items items_game.txt --loc csgo_english.txt --json items_en.json \
        [--outdir output]
"""

import argparse
import json
import os
import re

# CS2 name -> CS:GO name for kits that exist in both under different names
NAME_ALIASES = {
    "valve_01": "valve_csgo_01",
    "valve_02": "valve_csgo_02",
    "hlalyx_01": "halflife_alyx_01",
}

# Kits never ported as econ items (default game music)
SKIP_KITS = {"valve_01", "valve_02", "valve_cs2_01"}


# ============================================================
# items_game music_definitions parsing
# ============================================================

def parse_music_defs(path):
    """Return {id: {name, loc_name, loc_description, image_inventory, pedestal_display_model}}"""
    with open(path, encoding="utf-8", errors="replace") as f:
        lines = f.readlines()
    kits = {}
    i = 0
    while i < len(lines):
        if lines[i].strip().replace("\r", "") == '"music_definitions"':
            depth = 0
            cur = None
            i += 1
            while i < len(lines):
                s = lines[i].strip().replace("\r", "")
                if s == "{":
                    depth += 1
                elif s == "}":
                    depth -= 1
                    if depth == 0:
                        break
                    cur = None
                elif depth == 1:
                    m = re.match(r'^"(\d+)"$', s)
                    if m:
                        cur = int(m.group(1))
                        kits[cur] = {}
                elif depth == 2 and cur is not None:
                    kv = re.match(r'^"(.+?)"\s+"(.*?)"$', s)
                    if kv:
                        kits[cur][kv.group(1)] = kv.group(2)
                i += 1
        i += 1
    return kits


def find_last_music_defs_end(lines):
    """Line index of the closing } of the LAST music_definitions section."""
    last = -1
    i = 0
    while i < len(lines):
        if lines[i].strip().replace("\r", "") == '"music_definitions"':
            depth = 0
            j = i + 1
            while j < len(lines):
                s = lines[j].strip().replace("\r", "")
                if s == "{":
                    depth += 1
                elif s == "}":
                    depth -= 1
                    if depth == 0:
                        last = j
                        break
                j += 1
            i = j
        i += 1
    return last


def build_music_def_block(kit_id, kit):
    pedestal = kit.get("pedestal_display_model", "").replace(".vmdl", ".mdl")
    lines = [f'\t\t"{kit_id}"', "\t\t{"]
    lines.append(f'\t\t\t"name"\t\t"{kit["name"]}"')
    for key in ("loc_name", "loc_description", "image_inventory"):
        if key in kit:
            lines.append(f'\t\t\t"{key}"\t\t"{kit[key]}"')
    if pedestal:
        lines.append(f'\t\t\t"pedestal_display_model"\t\t"{pedestal}"')
    lines.append("\t\t}")
    return "\r\n".join(lines)


# ============================================================
# Localization
# ============================================================

def read_loc(path):
    """Returns (text, encoding). Handles UTF-16 LE and UTF-8 (BOM optional)."""
    raw = open(path, "rb").read()
    if raw[:2] == b"\xff\xfe":
        text = raw.decode("utf-16-le")[1:]  # strip BOM char
        return text, "utf-16-le"
    text = raw.decode("utf-8-sig", errors="replace")
    return text, "utf-8"


def write_loc(path, text, encoding):
    if encoding == "utf-16-le":
        with open(path, "wb") as f:
            f.write(b"\xff\xfe")
            f.write(text.encode("utf-16-le"))
    else:
        with open(path, "w", encoding="utf-8-sig", newline="") as f:
            f.write(text)


def parse_loc_tokens(text, prefix="musickit_"):
    """{token: value} for all tokens starting with prefix."""
    tokens = {}
    for m in re.finditer(r'"((?:\[english\])?' + prefix + r'[^"]+)"\s+"((?:[^"\\]|\\.)*)"', text):
        key = m.group(1)
        if key.startswith("[english]"):
            key = key[len("[english]"):]
        tokens.setdefault(key, m.group(2))
    return tokens


def insert_loc_tokens(text, new_lines):
    """Insert lines after the last existing musickit_ token line."""
    lines = text.split("\r\n")
    last_idx = -1
    for i, line in enumerate(lines):
        if re.search(r'"musickit_[^"]+"', line):
            last_idx = i
    if last_idx == -1:
        # Fallback: after "Tokens" {
        for i, line in enumerate(lines):
            if line.strip() == "{" and i > 0 and lines[i - 1].strip().strip('"') == "Tokens":
                last_idx = i
                break
    lines[last_idx + 1:last_idx + 1] = new_lines
    return "\r\n".join(lines)


# ============================================================
# Main
# ============================================================

def main():
    ap = argparse.ArgumentParser(description="Port CS2 music kit definitions to CS:GO.")
    ap.add_argument("--cs2-items", required=True)
    ap.add_argument("--cs2-loc", required=True)
    ap.add_argument("--items", required=True, help="CS:GO items_game.txt")
    ap.add_argument("--loc", required=True, help="CS:GO csgo_english.txt")
    ap.add_argument("--json", required=True, help="eItems items_en.json")
    ap.add_argument("--outdir", default="ported")
    args = ap.parse_args()

    os.makedirs(args.outdir, exist_ok=True)

    cs2_kits = parse_music_defs(args.cs2_items)
    csgo_kits = parse_music_defs(args.items)
    csgo_names = {k["name"] for k in csgo_kits.values()}
    used_ids = set(csgo_kits.keys())

    # Determine kits to port
    new_kits = []
    for kid in sorted(cs2_kits):
        kit = cs2_kits[kid]
        name = kit.get("name", "")
        if not name or name in SKIP_KITS:
            continue
        effective = NAME_ALIASES.get(name, name)
        if effective in csgo_names:
            continue
        # Keep CS2 ID when free
        target_id = kid if kid not in used_ids else max(used_ids) + 1
        used_ids.add(target_id)
        new_kits.append((target_id, kit))

    if not new_kits:
        print("Nothing to port - CS:GO already has all CS2 kits.")
        return

    print(f"Porting {len(new_kits)} kits: " + ", ".join(k["name"] for _, k in new_kits))

    # ---- 1. items_game.txt ----
    with open(args.items, encoding="utf-8", errors="replace", newline="") as f:
        ig_lines = f.readlines()

    end = find_last_music_defs_end(ig_lines)
    if end == -1:
        raise SystemExit("ERROR: no music_definitions section found in CS:GO items_game.")
    blocks = [build_music_def_block(kid, kit) + "\r\n" for kid, kit in new_kits]
    ig_lines[end:end] = blocks

    out_items = os.path.join(args.outdir, "items_game.txt")
    with open(out_items, "w", encoding="utf-8", newline="") as f:
        f.writelines(ig_lines)
    print(f"[items_game] {len(new_kits)} music_definitions added -> {out_items}")

    # ---- 2. csgo_english.txt ----
    cs2_loc_text, _ = read_loc(args.cs2_loc)
    cs2_tokens = parse_loc_tokens(cs2_loc_text)

    csgo_loc_text, csgo_loc_enc = read_loc(args.loc)
    csgo_tokens = parse_loc_tokens(csgo_loc_text)

    new_lines = []
    missing_tokens = []
    kit_display_names = {}
    for kid, kit in new_kits:
        name = kit["name"]
        for suffix in ("", "_desc"):
            token = f"musickit_{name}{suffix}"
            if token in csgo_tokens:
                if suffix == "":
                    kit_display_names[kid] = csgo_tokens[token]
                continue
            if token in cs2_tokens:
                val = cs2_tokens[token]
                new_lines.append(f'\t\t"{token}"\t\t\t\t"{val}"')
                if suffix == "":
                    kit_display_names[kid] = val
            else:
                missing_tokens.append(token)

    if new_lines:
        csgo_loc_text = insert_loc_tokens(csgo_loc_text, new_lines)
    out_loc = os.path.join(args.outdir, "csgo_english.txt")
    write_loc(out_loc, csgo_loc_text, csgo_loc_enc)
    print(f"[csgo_english] {len(new_lines)} tokens added -> {out_loc}")
    for t in missing_tokens:
        print(f"  WARNING: token {t} not found in CS2 loc")

    # ---- 3. items_en.json ----
    with open(args.json, encoding="utf-8-sig") as f:
        data = json.load(f)

    existing_ids = {m["def_index"] for m in data.get("music_kits", [])}
    added_json = 0

    # Include any CS:GO kit absent from eItems (e.g. dryden), not just the new ports
    all_defs = parse_music_defs(out_items)
    all_tokens = parse_loc_tokens(csgo_loc_text)
    for kid in sorted(all_defs):
        if kid in existing_ids:
            continue
        name = all_defs[kid]["name"]
        if name.startswith("valve_"):
            continue
        display = all_tokens.get(f"musickit_{name}")
        if not display:
            print(f"  WARNING: no display name for {name} (id {kid}), skipped in items_en.json")
            continue
        data["music_kits"].append({"def_index": kid, "item_name": display})
        added_json += 1

    data["music_kits"].sort(key=lambda m: m["def_index"])

    out_json = os.path.join(args.outdir, "items_en.json")
    with open(out_json, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
    print(f"[items_en] {added_json} music kits added -> {out_json}")

    print("\nReminder per kit: port soundevents with port_music_kit.py and add the MP3s")
    print("under sound/music/<kit>/ or the kit will be selectable but silent.")


if __name__ == "__main__":
    main()
