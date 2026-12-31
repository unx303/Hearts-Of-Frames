"""Checks Hearts of Frames against the real game files. Run it after every HOI4 patch.

    pip install lupa
    python tests/validate_defines.py --game "E:/SteamLibrary/steamapps/common/Hearts of Iron IV" \
                                     --workshop "E:/SteamLibrary/steamapps/workshop/content/394360"

For vanilla and for every workshop mod that has defines, it checks that:
  * every define the mod touches exists in this game version
  * nothing outside the mod's own list changes
  * no value ever becomes more expensive than before
  * level 0 changes nothing at all
  * related values stay consistent (tree fade near < far, and so on)
  * the file loads after every other mod's defines
  * AI values that a mod made sharper than vanilla are kept
  * every pair of mods, and all of them together, still pass
  * missing or corrupted defines never crash the file
"""
import argparse, glob, importlib, itertools, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
OURS = glob.glob(os.path.join(HERE, "..", "hearts_of_frames", "common", "defines", "*.lua"))[0]
CALL = re.compile(r'^\s*(ai_|combat_)?(at_least|at_most)\(\s*(?:\w+,\s*)?"(\w+)",\s*"(\w+)",\s*([\d.]+)', re.M)
CONFIG = r"(local {}\s*=\s*)[\w.]+"


def read(path):
    with open(path, encoding="utf-8-sig", errors="replace") as f:
        return f.read()


def plain(v):
    return tuple(plain(x) for _, x in sorted(v.items())) if hasattr(v, "items") else v


def snapshot(lua):
    return {f"{c}.{k}": plain(v)
            for c, t in lua.globals().NDefines.items() if hasattr(t, "items")
            for k, v in t.items()}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--game", required=True)
    ap.add_argument("--workshop")
    ap.add_argument("--table", action="store_true", help="print before/after for each stack")
    a = ap.parse_args()

    src = read(OURS)
    calls = CALL.findall(src)
    rules = {f"{g}.{k}": kind for _, kind, g, k, _ in calls}
    ai_vanilla = {f"{g}.{k}": float(v) for ai, _, g, k, v in calls if ai}
    special = {"NGame.GAME_SPEED_SECONDS", "NMilitary.GENERATE_AI_DIV_COMMAND_HISTORY_ENTRIES",
               "NAI.WANTED_UNITS_MAX_WANTED_CAP", "NSupply.SUPPLY_FLOW_REDUCTION_THRESHOLD", "NAI.PEACE_AI_EVALUATE_FOR_NON_ALLIES", "NAI.PEACE_AI_EVALUATE_OTHER_ALWAYS"}
    stacks = {"vanilla": []}
    if a.workshop:
        for d in sorted(glob.glob(os.path.join(a.workshop, "*", "common", "defines"))):
            stacks[os.path.basename(os.path.dirname(os.path.dirname(d)))] = sorted(
                glob.glob(os.path.join(d, "*.lua")), key=os.path.basename)

        # Every pair of mods, plus all of them at once. The game loads by file name across mods.
        singles = {k: v for k, v in stacks.items() if v}
        for x, y in itertools.combinations(singles, 2):
            stacks[f"{x}+{y}"] = sorted(singles[x] + singles[y], key=lambda p: os.path.basename(p).lower())
        stacks["all at once"] = sorted(sum(singles.values(), []), key=lambda p: os.path.basename(p).lower())

    fails, results, notes = [], {}, set()
    def check(ok, msg):
        if not ok:
            fails.append(msg)

    for ver in ("lua51", "luajit21", "lua53", "lua54"):
        try:
            Runtime = importlib.import_module(f"lupa.{ver}").LuaRuntime
        except ImportError:
            continue
        for name, files in stacks.items():
            for level in (0, 1, 2, 3):
                lua = Runtime()
                base = os.path.join(a.game, "common", "defines")
                for f in sorted(glob.glob(os.path.join(base, "*.lua"))):
                    lua.execute(read(f))
                vanilla = snapshot(lua)
                for f in files:
                    try:
                        lua.execute(read(f))
                    except Exception as e:      # that mod's own bug, not ours
                        notes.add(f"note: {os.path.basename(f)} fails on {ver}: {str(e).splitlines()[0]}")
                    check(os.path.basename(f).lower() < os.path.basename(OURS).lower(),
                          f"{name}: {os.path.basename(f)} loads after us")
                before = snapshot(lua)
                code = re.sub(r"(local (?:AI|COMBAT_AI|MAP|LOG)_LEVEL\s*=\s*)\d", rf"\g<1>{level}", src)
                if level == 0:
                    code = re.sub(CONFIG.format("(?:AI_DIVISION_CAP|SUPPLY_CUTOFF|SPEED_[2345]_SECONDS)"), r"\g<1>0", code)
                if level == 3:      # maximum is also tested with every option at its strongest
                    code = re.sub(CONFIG.format("RESPECT_AI_MODS"), r"\g<1>false", code)
                    code = re.sub(CONFIG.format("FAST_PEACE"), r"\g<1>true", code)
                lua.execute(code)
                after = snapshot(lua)
                tag = f"{ver}/{name}/L{level}"

                for key in set(rules) | special:
                    check(key in vanilla, f"{tag}: {key} is not a real define")
                changed = {k for k in after if after[k] != before.get(k)}
                check(set(after) == set(before), f"{tag}: defines were added or removed")
                check(changed <= set(rules) | special, f"{tag}: unexpected change {changed - set(rules) - special}")
                if level == 0:
                    check(not changed, f"{tag}: level 0 changed {changed}")
                for k, v in ai_vanilla.items():
                    check(abs(vanilla.get(k, -1) - v) < 1e-9, f"{k}: vanilla is now {vanilla.get(k)}, the mod says {v:g}")
                    sharper = before[k] < v if rules[k] == "at_least" else before[k] > v
                    if sharper and level in (1, 2):
                        check(after[k] == before[k], f"{tag}: {k} was tuned by a mod but got changed")
                for k in changed & set(rules):
                    cheaper = after[k] > before[k] if rules[k] == "at_least" else after[k] < before[k]
                    check(cheaper, f"{tag}: {k} got more expensive: {before[k]} -> {after[k]}")
                    if float(before[k]).is_integer() and "." not in str(vanilla.get(k)):
                        check(float(after[k]).is_integer(), f"{tag}: {k} whole number became {after[k]}")
                check(after["NGraphics.TREE_FADE_NEAR"] < after["NGraphics.TREE_FADE_FAR"], f"{tag}: tree fade")
                check(after["NGraphics.SUPPLY_ICON_UNUSED_CUTOFF"] <= after["NGraphics.SUPPLY_ICON_OK_CUTOFF"], f"{tag}: supply icons")
                check(after["NGraphics.MIN_TRAIN_WAGON_COUNT"] <= after["NGraphics.MAX_TRAIN_WAGON_COUNT"], f"{tag}: wagons")
                g = [after[f"NGraphics.MAP_ICONS_{x}GROUP_CAM_DISTANCE"] for x in ("", "STATE_", "STRATEGIC_")]
                check(g == sorted(g), f"{tag}: icon grouping order {g}")
                s = after["NGame.GAME_SPEED_SECONDS"]
                check(len(s) == 5 and 0 <= s[4] <= 0.02 and list(s) == sorted(s, reverse=True), f"{tag}: speeds {s}")
                results[(ver, name, level)] = (before, after, changed)

    # Broken or outdated mods: remove or corrupt every group and every setting we use.
    from lupa.lua51 import LuaRuntime
    base = [read(f) for f in sorted(glob.glob(os.path.join(a.game, "common", "defines", "*.lua")))]
    for bad in ("nil", "'text'", "{}", "true"):
        for target in sorted({k.split(".")[0] for k in set(rules) | special}) + sorted(set(rules) | special):
            lua = LuaRuntime()
            for code in base:
                lua.execute(code)
            lua.execute(f"NDefines.{target} = {bad}")
            try:
                lua.execute(src)
            except Exception as e:
                check(False, f"crashes when {target} = {bad}: {str(e).splitlines()[0]}")
    print("\n".join(sorted(notes)))

    for name in stacks:
        got = [(v, r) for (v, n, l), r in results.items() if n == name and l == 2]
        if "+" in name:
            continue
        print(f"{name:12} balanced changes {len(got[0][1][2]):3} of {len(set(rules) | special)} defines"
              f"  ({', '.join(v for v, _ in got)})")
        if a.table:
            before, after, changed = got[0][1]
            for k in sorted(changed):
                print(f"    {k:62} {before[k]} -> {after[k]}")
    if fails:
        print(f"\nFAILED: {len(fails)}")
        print("\n".join(sorted(set(fails))[:40]))
        sys.exit(1)
    print(f"\nAll checks passed: {len(stacks)} mod combinations, {len(results)} runs.")


if __name__ == "__main__":
    main()
