"""Finds settings in scenes that the game drops without a word, because they are
written down before the script they belong to.
Run: python3 tools/check_scenes.py"""
import glob
import re
import sys

EXPORT = re.compile(r'^@export[^\n]*?\bvar (\w+)', re.M)


def exports(path, known={}):
    if path not in known:
        known[path] = set()
        text = open(path).read()
        known[path] |= set(EXPORT.findall(text))
        base = re.search(r'^extends ([\w"./:]+)', text, re.M)
        if base:
            name = base.group(1).strip('"').removeprefix('res://')
            parent = name if name.endswith('.gd') else CLASSES.get(name)
            if parent:
                known[path] |= exports(parent)
    return known[path]


CLASSES = {}
for path in glob.glob('**/*.gd', recursive=True):
    found = re.search(r'^class_name (\w+)', open(path).read(), re.M)
    if found:
        CLASSES[found.group(1)] = path
faults = 0
for path in sorted(glob.glob('**/*.tscn', recursive=True)):
    text = open(path).read()
    scripts = dict(re.findall(r'^\[ext_resource type="Script"[^\]]*?path="res://([^"]+)"[^\]]*? id="([^"]+)"', text, re.M))
    scripts = {number: file for file, number in scripts.items()}
    for block in re.split(r'\n(?=\[)', text):
        script = re.search(r'^script = ExtResource\("([^"]+)"\)', block, re.M)
        if script and block.startswith('[node') and script.group(1) in scripts:
            early = set(re.findall(r'^(\w+) = ', block[:script.start()], re.M)) & exports(scripts[script.group(1)])
            for name in sorted(early):
                faults += 1
                print('DROPPED %s %s: %s comes before its script' % (path, re.search(r'name="([^"]*)"', block).group(1), name))
print('%d setting(s) dropped' % faults)
sys.exit(1 if faults else 0)
