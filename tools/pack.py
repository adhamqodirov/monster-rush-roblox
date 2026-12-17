#!/usr/bin/env python3
"""Print a compact Luau chunk that (re)creates the given src files inside Studio (for execute_luau). Usage: pack.py file..."""
import sys, os, re
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAP = {"src/shared": "ReplicatedStorage/Shared", "src/tests": "ReplicatedStorage/Tests",
       "src/server": "ServerScriptService/Server", "src/client": "StarterPlayer/StarterPlayerScripts/Client"}
out = ['local function put(path, name, class, src)\n local parent = game\n for i, p in string.split(path, "/") do\n  if i == 1 then parent = game:GetService(p) else\n   local c = parent:FindFirstChild(p) or (p == "StarterPlayerScripts" and parent:FindFirstChildOfClass("StarterPlayerScripts"))\n   if not c then c = Instance.new(p == "StarterPlayerScripts" and "StarterPlayerScripts" or "Folder"); c.Name = p; c.Parent = parent end\n   parent = c\n  end\n end\n local s = parent:FindFirstChild(name)\n if s and s.ClassName ~= class then s:Destroy(); s = nil end\n if not s then s = Instance.new(class); s.Name = name; s.Parent = parent end\n s.Source = src\nend']
for f in sys.argv[1:]:
    d = os.path.dirname(f); fn = os.path.basename(f)
    base = fn[:-5]; cls = "ModuleScript"
    if base.endswith(".server"): cls, base = "Script", base[:-7]
    elif base.endswith(".client"): cls, base = "LocalScript", base[:-7]
    src = open(os.path.join(ROOT, f), encoding="utf-8").read()
    src = "\n".join(l.strip() for l in src.split("\n") if l.strip() and (not l.strip().startswith("--") or l.strip().startswith("--!")))
    if fn == "Types.luau": src = "--!nonstrict\nreturn {}"
    n = 0
    while ("]" + "=" * n + "]") in src: n += 1
    eq = "=" * n
    out.append(f'put("{MAP[d]}", "{base}", "{cls}", [{eq}[\n{src}]{eq}])')
print("\n".join(out))
