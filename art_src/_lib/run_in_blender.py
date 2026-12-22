"""Runs inside Blender (started by build.py): executes one build script and writes everything it prints to a log."""
import sys, os, runpy, traceback
script, log = sys.argv[sys.argv.index("--") + 1:][:2]
with open(log, "w", encoding="utf-8", buffering=1) as f:
    sys.stdout = f
    try:
        runpy.run_path(script, run_name="__main__")
        print("BUILD OK")
    except BaseException:
        traceback.print_exc(file=f)
        print("BUILD FAILED")
    sys.stdout = sys.__stdout__
