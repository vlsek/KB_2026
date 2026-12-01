#!/usr/bin/env python3
"""Probe mod 197 (replaces 196, which crashed the game: duplicate records in master_itm/master_cfg).
Question: does a PLAIN EDIT of the loose game file sessions\\base\\ses\\items.txt (done by Install-Probe197.ps1, no duplicates) take effect
while KBMaster is active? The Master submod only adds ONE new item and shows a message box after the first battle with Game.Config readings.
Run: python mods/mega-economy/build_probe197.py -> mods/mega-economy/out/mod_17_master_197_edit_probe.kfs"""
import os
repo = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
import zipfile
itm = ('// KB197 probe: ONE new record, no duplicates\n'
       'kb197_probe_item {\n  category=o\n  image=heroitem_belt_simple.png\n  hint_config=object_item\n  label=itm_simple_belt_name\n'
       '  hint=itm_simple_belt_hint\n  information_label=itm_simple_belt_info\n  maphint=\n  mapinfo=\n  price=123\n}\n')
lua = r'''if KBMaster then
local probe_fn = [[
function kb197_probe()
  if tonumber(Game.GVNum("kb197_done")) == 1 then return end
  Game.GVNum("kb197_done", 1)
  local function c(p)
    local ok, v = pcall(function() return Game.Config(p) end)
    if not ok then return "ERR" end
    if v == nil then return "nil" end
    return tostring(v)
  end
  pcall(function() Logic.hero_add_item("simple_belt") end)
  Game.MessageBox("KB197 PROBE | belt price=" .. c("simple_belt/price") .. " (orig 3000, edited file 777777) | new item price=" .. c("kb197_probe_item/price") .. " (123)")
end
]]
local Mod = KBMaster.newmod("edit_probe", "0.1")
Mod:insert("logic_hero", probe_fn, 1)
Mod:insert("arena", "pcall(kb197_probe)", KBMaster.PREDEF.arena_on_combat_end)
Mod:load()
end
'''
out = os.path.join(repo, 'mods', 'mega-economy', 'out'); os.makedirs(out, exist_ok=True)
kfs = os.path.join(out, 'mod_17_master_197_edit_probe.kfs'); r = 'mod_17_master_197_edit_probe/'
with zipfile.ZipFile(kfs, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr(r + '197.mod', 'KB26: probe of loose-file edits\r\nAuthor: KB_2026'.encode('cp1251'))
    z.writestr(r + 'Master_inc/master_itm_197.txt', itm.replace('\n', '\r\n').encode('cp1251'))
    z.writestr(r + 'Master_inc/probe197_minc.lua', lua.replace('\n', '\r\n').encode('cp1251'))
print(kfs, os.path.getsize(kfs))
