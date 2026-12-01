#!/usr/bin/env python3
"""Probe mod 196: does Master include (master_itm / master_cfg) let a DUPLICATE id override or merge with the original?
Run: python mods/mega-economy/build_probe196.py  -> mods/mega-economy/out/mod_17_master_196_override_probe.kfs
Shows ONE message box after the first battle with Game.Config readings."""
import os, re, sys, zipfile, tempfile
repo = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
base = os.path.join(repo, 'Mods_ModdingExperiment_kingsbounty')
modd = [x for x in os.listdir(base) if x.startswith('\u041c\u041e\u0414')][0]
tmp = tempfile.mkdtemp(prefix='kb196_')
with zipfile.ZipFile(os.path.join(base, modd, 'reserve', 'ses.kfs')) as z: z.extractall(tmp)
def txt(p):
    return _txt(p).replace('\r\n', '\n').replace('\r', '\n')
def _txt(p):
    b = open(p, 'rb').read()
    try: return b.decode('utf-8')
    except UnicodeDecodeError: return b.decode('cp1251', 'replace')
def block(t, name):
    m = re.search(r'(?m)^[ \t]*%s[ \t]*\{' % re.escape(name), t); d = 1; j = m.end()
    while d: d += (t[j] == '{') - (t[j] == '}'); j += 1
    return t[m.start():j]
items = txt(tmp + '/items.txt'); spells = txt(tmp + '/spells.txt')
belt = re.sub(r'\bprice\s*=\s*\d+', 'price=777777', block(items, 'simple_belt'), count=1)
itm = ('// KB196 probe\n' + belt + '\n'
       'spell_fire_arrow {\n  price=1\n}\n'
       'kb196_probe_item {\n  category=o\n  image=heroitem_belt_simple.png\n  hint_config=object_item\n  label=itm_simple_belt_name\n  hint=itm_simple_belt_hint\n  information_label=itm_simple_belt_info\n  maphint=\n  mapinfo=\n  price=123\n  maxcount=1\n  level=1\n  race=neutral\n  use {}\n  propbits=quest\n  params {\n  }\n}\n')
cfg = 'kb196_probe_key=42\n'
lua = r'''if KBMaster then
local probe_fn = [[
function kb196_probe()
  if tonumber(Game.GVNum("kb196_done")) == 1 then return end
  Game.GVNum("kb196_done", 1)
  local function c(p)
    local ok, v = pcall(function() return Game.Config(p) end)
    if not ok then return "ERR" end
    if v == nil then return "nil" end
    return tostring(v)
  end
  Game.MessageBox("KB196 PROBE | belt price=" .. c("simple_belt/price") .. " (orig 3000, probe 777777) | belt image=" .. c("simple_belt/image") ..
    " | arrow price=" .. c("spell_fire_arrow/price") .. " (orig 700, probe 1) | arrow image=" .. c("spell_fire_arrow/image") ..
    " | new item price=" .. c("kb196_probe_item/price") .. " (123) | cfg key=" .. c("kb196_probe_key") .. " (42)")
end
]]
local Mod = KBMaster.newmod("override_probe", "0.1")
Mod:insert("logic_hero", probe_fn, 1)
Mod:insert("arena", "pcall(kb196_probe)", KBMaster.PREDEF.arena_on_combat_end)
Mod:load()
end
'''
out = os.path.join(repo, 'mods', 'mega-economy', 'out'); os.makedirs(out, exist_ok=True)
kfs = os.path.join(out, 'mod_17_master_196_override_probe.kfs'); r = 'mod_17_master_196_override_probe/'
with zipfile.ZipFile(kfs, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr(r + '196.mod', 'KB26: probe of overrides\r\nAuthor: KB_2026'.encode('cp1251'))
    z.writestr(r + 'Master_inc/master_itm_196.txt', itm.replace('\n', '\r\n').encode('cp1251', 'replace'))
    z.writestr(r + 'Master_inc/master_cfg_196.txt', cfg.encode('cp1251'))
    z.writestr(r + 'Master_inc/probe196_minc.lua', lua.replace('\n', '\r\n').encode('cp1251'))
print(kfs, os.path.getsize(kfs)); print(belt[:120].replace('\n', ' '))
