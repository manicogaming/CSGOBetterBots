#!/usr/bin/env python3
"""
Port a CS2 music kit soundevents file (KV3) to CS:GO game_sounds format.

Uses an existing, working CS:GO music kit file as the structural template and
patches it with the CS2 kit's name, per-event volumes, and track lists.
Multi-track events (StartRound, StartAction, StartRound_GG, MVPAnthem) get
their router entries adjusted (random_variation_picker / import_stack /
play_variation blocks) and sub-entries cloned to match the CS2 track count.

Usage:
    python port_music_kit.py <cs2_file.txt> [-t template.txt] [-o output.txt]

Example:
    python port_music_kit.py game_sounds_music_CS2.txt -t game_sounds_music.txt
"""

import argparse
import re
import sys

# CS:GO event -> CS2 event. Fallbacks used when the CS2 kit lacks the event.
EVENT_MAP = {
    "HalfTime":          ("Background",        None),
    "Selection":         ("Selection",         None),
    "StartRound":        ("StartRound",        None),
    "StartAction":       ("StartAction",       None),
    "StartRound_GG":     ("StartRound_GG",     "StartRound"),
    "BombPlanted":       ("BombPlanted",       None),
    "BombTenSecCount":   ("BombTenSecCount",   None),
    "GotHostage":        ("GotHostage",        "BombPlanted"),
    "HostageNearRescue": ("HostageNearRescue", "BombTenSecCount"),
    "TenSecCount":       ("TenSecCount",       None),
    "WonRound":          ("WonRound",          None),
    "LostRound":         ("LostRound",         None),
    "DeathCam":          ("DeathCam",          None),
    "MVPAnthem":         ("MVPAnthem",         None),
}

# Events whose template entry is a router with numbered sub-entries
ROUTER_EVENTS = {"StartRound", "StartAction", "StartRound_GG", "MVPAnthem"}


# ============================================================
# CS2 KV3 parsing (music soundevents)
# ============================================================

def parse_cs2(path):
    """Return (kit_name, {event: {"volume": float, "tracks": [basename...]}})"""
    lines = [l.rstrip("\r\n") for l in read_text_any_encoding(path).split("\n")]

    kit = None
    events = {}
    i, n = 0, len(lines)

    while i < n:
        m = re.match(r'^\s*Music\.(\w+)\.(\w+)\s*=\s*$', lines[i])
        if m and i + 1 < n and lines[i + 1].strip() == "{":
            event, kit = m.group(1), m.group(2)
            data = {"volume": None, "tracks": [], "duration": None,
                    "startpoints": {}, "endpoints": {}, "syncpoints": {}}
            depth = 1
            i += 2
            while i < n and depth > 0:
                s = lines[i].strip()
                if s == "{":
                    depth += 1
                elif s == "}":
                    depth -= 1
                elif depth == 1:
                    vm = re.match(r'^volume\s*=\s*([\d.]+)', s)
                    if vm:
                        data["volume"] = float(vm.group(1))
                    dm = re.match(r'^vsnd_duration\s*=\s*([\d.]+)', s)
                    if dm:
                        data["duration"] = float(dm.group(1))
                    spm = re.match(r'^startpoint_(\d+)\s*=\s*([\d.]+)', s)
                    if spm:
                        data["startpoints"][int(spm.group(1))] = float(spm.group(2))
                    epm = re.match(r'^endpoint_(\d+)\s*=\s*([\d.]+)', s)
                    if epm:
                        data["endpoints"][int(epm.group(1))] = float(epm.group(2))
                    fm = re.match(r'^vsnd_files\s*=\s*"(.+?)"', s)
                    if fm:
                        data["tracks"].append(vsnd_base(fm.group(1)))
                    elif re.match(r'^vsnd_files\s*=\s*$', s) and i + 1 < n and lines[i + 1].strip() == "[":
                        i += 2
                        while i < n:
                            t = lines[i].strip()
                            if t == "]":
                                break
                            tm = re.match(r'^"(.+?)"', t)
                            if tm:
                                data["tracks"].append(vsnd_base(tm.group(1)))
                            i += 1
                    elif re.match(r'^syncpoints_(\d+)\s*=\s*$', s) and i + 1 < n and lines[i + 1].strip() == "[":
                        idx = int(re.match(r'^syncpoints_(\d+)', s).group(1))
                        pts = []
                        i += 2
                        while i < n:
                            t = lines[i].strip()
                            if t == "]":
                                break
                            pm = re.match(r'^([\d.]+),?$', t)
                            if pm:
                                pts.append(float(pm.group(1)))
                            i += 1
                        data["syncpoints"][idx] = pts
                i += 1
            events[event] = data
        else:
            i += 1

    return kit, events


def vsnd_base(path):
    """sounds/music/kit/startround_01.vsnd -> startround_01"""
    base = path.replace("\\", "/").rsplit("/", 1)[-1]
    return re.sub(r'\.vsnd$', '', base)


# ============================================================
# CS:GO template parsing
# ============================================================

def read_text_any_encoding(path):
    """Read a text file, auto-detecting UTF-16 LE/BE and UTF-8 BOMs."""
    raw = open(path, "rb").read()
    if raw[:2] == b"\xff\xfe":
        return raw.decode("utf-16-le").lstrip("\ufeff")
    if raw[:2] == b"\xfe\xff":
        return raw.decode("utf-16-be").lstrip("\ufeff")
    if raw[:3] == b"\xef\xbb\xbf":
        return raw.decode("utf-8-sig")
    # Heuristic: many NUL bytes -> BOM-less UTF-16 LE
    if raw[:2000].count(b"\x00") > len(raw[:2000]) // 4:
        return raw.decode("utf-16-le", errors="replace")
    return raw.decode("utf-8", errors="replace")


def parse_template(path):
    """Split into ordered list of (entry_name, entry_text_with_crlf)."""
    text = read_text_any_encoding(path)

    if text.lstrip().startswith("<!--") or re.search(r'^\s*\w[\w.]*\s*=\s*$', text[:500], re.M):
        raise SystemExit(
            f"ERROR: '{path}' looks like a CS2 KV3 file, not a CS:GO game_sounds file.\n"
            "The -t/--template argument must be a WORKING CS:GO music kit file\n"
            "(quoted \"Music.Event.kit\" entries with brace blocks).")

    entries = []
    # Entries: "Name" (possibly indented) followed by a { block
    for m in re.finditer(r'^[ \t]*"((?:Music|Musix)\.[^"]+)"[ \t]*\r?\n[ \t]*\{', text, re.M):
        start = m.start()
        brace_start = text.index("{", m.end() - 1)
        depth = 0
        pos = brace_start
        while pos < len(text):
            c = text[pos]
            if c == "{":
                depth += 1
            elif c == "}":
                depth -= 1
                if depth == 0:
                    break
            pos += 1
        end = pos + 1
        while end < len(text) and text[end] in "\r\n":
            end += 1
        entries.append((m.group(1), text[start:end]))

    if not entries:
        preview = text[:120].replace("\r", "\\r").replace("\n", "\\n")
        raise SystemExit(
            f"ERROR: no \"Music.*\" entries found in template '{path}'.\n"
            f"File starts with: {preview}\n"
            "Check that this is a CS:GO game_sounds music file (e.g. your working\n"
            "blitzkids/dryden file), not an empty file or a different script.")

    return entries


def template_kit_name(entries):
    """Kit suffix from the first entry name."""
    return entries[0][0].rsplit(".", 1)[-1]


# ============================================================
# Entry patching
# ============================================================

def patch_volume(entry_text, volume):
    """Replace the entry's own top-level volume line (first occurrence)."""
    return re.sub(r'("volume"\s+")[\d.]+(")', lambda m: f'{m.group(1)}{volume:.2f}{m.group(2)}',
                  entry_text, count=1)


def patch_wave(entry_text, kit, track):
    """Replace the wave file (skips common/null.wav router waves)."""
    def repl(m):
        return f'{m.group(1)}*music/{kit}/{track}.mp3{m.group(2)}'
    return re.sub(r'("wave"\s+")\*music/[^"]+(")', repl, entry_text, count=1)


def patch_router(entry_text, event, kit, track_count):
    """Adjust random picker, import stack, and play_variation blocks."""
    # import_stack CS_random_music_entry_start_N
    entry_text = re.sub(r'(CS_random_music_entry_start_)\d+',
                        lambda m: f'{m.group(1)}{track_count}', entry_text)
    # random_variation_picker input_max
    entry_text = re.sub(r'("random_variation_picker"\s*\{\s*"input_max"\s+")\d+(")',
                        lambda m: f'{m.group(1)}{track_count}{m.group(2)}',
                        entry_text, flags=re.S)

    # Rebuild play_variation blocks
    pv_pattern = re.compile(
        r'[ \t]*"play_variation_\d+"\s*\{[^}]*\}\r?\n', re.S)
    matches = list(pv_pattern.finditer(entry_text))
    if matches:
        first, last = matches[0], matches[-1]
        blocks = []
        for i in range(1, track_count + 1):
            blocks.append(
                f'\t\t\t"play_variation_{i}"\r\n'
                f'\t\t\t{{\r\n'
                f'\t\t\t\t"entry_name" "Music.{event}_{i:02d}.{kit}"\r\n'
                f'\t\t\t}}\r\n'
            )
        entry_text = entry_text[:first.start()] + "".join(blocks) + entry_text[last.end():]

    return entry_text


def patch_track_timing(sub_text, data, track_idx):
    """Patch end_point / syncpoints / time_mod input2 from CS2 per-track data.
    Only fields already present in the template sub are touched."""
    ep = data["endpoints"].get(track_idx, 0.0)
    if ep <= 0.0:
        ep = data.get("duration") or 0.0
    sp = data["startpoints"].get(track_idx, 0.0)
    sync = data["syncpoints"].get(track_idx)

    if '"end_point"' in sub_text and ep > 0:
        sub_text = re.sub(r'("end_point"\s+")[\d.]+(")',
                          lambda m: f'{m.group(1)}{ep:.6f}{m.group(2)}', sub_text, count=1)
        sub_text = re.sub(r'("time_mod"\s*\{[^}]*"input2"\s+")[\d.]+(")',
                          lambda m: f'{m.group(1)}{ep:.6f}{m.group(2)}', sub_text, flags=re.S)

    sub_text = re.sub(r'("start_point"\s+")[\d.]+(")',
                      lambda m: f'{m.group(1)}{sp:.6f}{m.group(2)}', sub_text, count=1)

    if sync and '"syncpoints_1"' in sub_text:
        rows = "".join(f'\t\t\t\t\t\t"{i}" "{v:.6f}"\r\n' for i, v in enumerate(sync))
        sub_text = re.sub(
            r'("syncpoints_1"\s*\{\r?\n)(?:[^{}]*?)(\r?\n?[ \t]*\})',
            lambda m: m.group(1) + rows + '\t\t\t\t\t}',
            sub_text, count=1, flags=re.S)

    return sub_text


def rename_kit(entry_text, old_kit, new_kit):
    return entry_text.replace(old_kit, new_kit)


# ============================================================
# Main port logic
# ============================================================

def port(cs2_path, template_path, out_path):
    new_kit, cs2_events = parse_cs2(cs2_path)
    if not new_kit:
        sys.exit("ERROR: could not detect kit name in CS2 file.")

    entries = parse_template(template_path)
    old_kit = template_kit_name(entries)

    print(f"CS2 kit: {new_kit} ({len(cs2_events)} events)")
    print(f"Template kit: {old_kit} ({len(entries)} entries)")

    def cs2_event_for(csgo_event):
        primary, fallback = EVENT_MAP.get(csgo_event, (csgo_event, None))
        if primary in cs2_events and cs2_events[primary]["tracks"]:
            return cs2_events[primary], primary
        if fallback and fallback in cs2_events and cs2_events[fallback]["tracks"]:
            return cs2_events[fallback], f"{fallback} (fallback)"
        return None, None

    # Group template entries: routers keep their sub-entry templates
    output = []
    warnings = []
    i = 0
    while i < len(entries):
        name, text = entries[i]
        m = re.match(r'(Music|Musix)\.(\w+?)\.' + re.escape(old_kit) + r'$', name)
        if not m:
            warnings.append(f"Unrecognized entry name '{name}', copied with kit rename only.")
            output.append(rename_kit(text, old_kit, new_kit))
            i += 1
            continue

        event = m.group(2)
        base_event = re.sub(r'_\d+$', '', event)

        # Sub-entries are consumed when their router is processed; skip here
        if re.search(r'_\d+$', event):
            i += 1
            continue

        data, src = cs2_event_for(base_event)

        if base_event in ROUTER_EVENTS:
            # Gather this router's sub-entry templates
            subs = []
            j = i + 1
            while j < len(entries):
                sub_name = entries[j][0]
                if re.match(rf'Music\.{re.escape(base_event)}_\d+\.' + re.escape(old_kit) + r'$', sub_name):
                    subs.append(entries[j][1])
                    j += 1
                else:
                    break

            if not data:
                warnings.append(f"{base_event}: no CS2 data, kept template tracks with kit rename.")
                output.append(rename_kit(text, old_kit, new_kit))
                for s in subs:
                    output.append(rename_kit(s, old_kit, new_kit))
                i = j
                continue

            tracks = data["tracks"]
            router = rename_kit(text, old_kit, new_kit)
            if data["volume"] is not None:
                router = patch_volume(router, data["volume"])
            router = patch_router(router, base_event, new_kit, len(tracks))
            output.append(router)

            sub_template = subs[0] if subs else None
            if sub_template is None:
                warnings.append(f"{base_event}: template has no sub-entries!")
            else:
                for idx, track in enumerate(tracks, start=1):
                    sub = rename_kit(sub_template, old_kit, new_kit)
                    sub = re.sub(rf'(Music\.{re.escape(base_event)}_)\d+',
                                 lambda mm: f'{mm.group(1)}{idx:02d}', sub)
                    if data["volume"] is not None:
                        sub = patch_volume(sub, data["volume"])
                    sub = patch_wave(sub, new_kit, track)
                    sub = patch_track_timing(sub, data, idx)
                    output.append(sub)

            print(f"  {base_event}: {len(tracks)} track(s) from {src}")
            i = j
        else:
            entry = rename_kit(text, old_kit, new_kit)
            if data:
                if data["volume"] is not None:
                    entry = patch_volume(entry, data["volume"])
                entry = patch_wave(entry, new_kit, data["tracks"][0])
                entry = patch_track_timing(entry, data, 1)
                print(f"  {base_event}: {data['tracks'][0]}.mp3 from {src}")
            else:
                warnings.append(f"{base_event}: no CS2 data, kept template wave with kit rename.")
            output.append(entry)
            i += 1

    result = "".join(output)

    with open(out_path, "w", encoding="utf-8", newline="") as f:
        f.write(result)

    # Report required files
    waves = sorted(set(re.findall(rf'\*music/{re.escape(new_kit)}/(\S+?)\.mp3', result)))
    print(f"\nOutput: {out_path}")
    print(f"Required files in sound/music/{new_kit}/:")
    for w in waves:
        print(f"  {w}.mp3")

    for w in warnings:
        print(f"WARNING: {w}")


def main():
    ap = argparse.ArgumentParser(description="Port CS2 music kit soundevents to CS:GO format.")
    ap.add_argument("cs2_file", help="CS2 KV3 music soundevents file")
    ap.add_argument("-t", "--template", default="game_sounds_music.txt",
                    help="Working CS:GO music kit file to use as template")
    ap.add_argument("-o", "--output", default=None,
                    help="Output path (default: game_sounds_music_<kit>.txt)")
    args = ap.parse_args()

    # Peek kit name for default output name
    kit, _ = parse_cs2(args.cs2_file)
    out = args.output or f"game_sounds_music_{kit}.txt"
    port(args.cs2_file, args.template, out)


if __name__ == "__main__":
    main()