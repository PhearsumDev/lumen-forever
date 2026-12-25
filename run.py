"""Runs every test:  pip install lupa pillow  then  python3 test/run.py

The addon's real code runs against mock.lua, a small stand-in for the game.
"""
import glob, os, subprocess, sys
from lupa import lua51

os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
failed = []

def run(name, fn):
    try:
        fn()
        print("ok    ", name)
    except Exception as e:
        print("FAILED", name, "\n", str(e)[:800])
        failed.append(name)

def lua(path, lang=None):
    rt = lua51.LuaRuntime()
    if lang:
        rt.globals().LANG = lang
    rt.execute("print = function() end")
    rt.execute(open(path, encoding="utf-8").read())
    return rt

for path in sorted(glob.glob("test/test_*.lua")):
    run(path, lambda: lua(path))
for lang in ("deDE", "esES", "frFR"):
    def translated():
        left = lua("test/check_lang.lua", lang).eval("UNTRANSLATED")
        assert left == 0, "%d pieces of text aren't translated" % left
    run("translations " + lang, translated)
run("test/editor.py", lambda: subprocess.run([sys.executable, "test/editor.py"], check=True, capture_output=True))
sys.exit(1 if failed else 0)
