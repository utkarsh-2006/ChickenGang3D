"""Rebuild art assets:  python art_src/build.py sheep [barn ...]
Finds art_src/*/build_<name>.py, runs it in background Blender, saves the .blend next to it and the .glb in assets/models/."""
import glob, os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
# The Microsoft Store edition can only be started through its launcher, which prints nothing. Hence the log file.
BLENDER = os.environ.get("BLENDER") or os.path.join(os.environ["LOCALAPPDATA"], "Microsoft", "WindowsApps", "blender-launcher.exe")
bad = 0
for name in sys.argv[1:]:
    script = glob.glob(os.path.join(HERE, "*", f"build_{name}.py"))[0]
    log = os.path.join(HERE, "..", ".tmp", f"build_{name}.log"); os.makedirs(os.path.dirname(log), exist_ok=True)
    if os.path.exists(log): os.remove(log)
    subprocess.run([BLENDER, "-b", "--factory-startup", "--python", os.path.join(HERE, "_lib", "run_in_blender.py"), "--", script, log], timeout=600,
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    text = open(log, encoding="utf-8").read() if os.path.exists(log) else "no log: Blender did not start"
    print(f"== {name}\n{text}"); bad += "BUILD OK" not in text
sys.exit(bad)
