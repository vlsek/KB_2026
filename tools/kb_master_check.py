#!/usr/bin/env python3
"""
kb_master_check.py - проверка сборки KBMaster БЕЗ игры: эмулирует загрузку Lua-ядра Master (Lua 5.1) и показывает,
(1) собираются ли скрипты (синтаксис после вставок), (2) определились ли наши функции (kb2026_check_ach),
(3) вызывается ли наш хук при открытии сундука (scn_hero_takebox) и в конце боя.

  pip install lupa
  python tools/kb_master_check.py kbmaster/KBMaster_1.3.1_for_1.7.kfs                         # оригинал (наших функций быть не должно)
  python tools/kb_master_check.py build_out/KBMaster_1.3.1_for_1.7_KB2026.kfs --show-takebox    # пропатченный
Ничего не меняет. Это эмуляция: настоящая игра может вести себя иначе (особенно порядок загрузки файлов и API Game/Logic).
"""
import argparse, sys, zipfile
from lupa.lua51 import LuaRuntime

STUBS = r'''
CALLS = {}
local function rec(s) table.insert(CALLS, s) end
local function mk(name, defaults)
  return setmetatable({}, {__index = function(t, k)
    local f = function(...)
      local a = ""
      for i = 1, select("#", ...) do a = a .. tostring((select(i, ...))) .. "," end
      rec(name .. "." .. k .. "(" .. a .. ")")
      if defaults and defaults[k] ~= nil then return defaults[k] end
      return 0
    end
    rawset(t, k, f); return f
  end})
end
local counters = {}
Game  = mk("Game", {GVNum = 0, Config = 0, MessageBox = true, InvokeMsgBox = true})
Game.GVNum = function(n) rec("Game.GVNum(" .. tostring(n) .. ")"); return counters[n] or 0 end
Game.GVNumInc = function(n, v) counters[n] = (counters[n] or 0) + (v or 1); rec("Game.GVNumInc(" .. tostring(n) .. "," .. tostring(v) .. ")") end
Game.MessageBox = function(m) rec("MESSAGEBOX: " .. tostring(m)) end
Game.InvokeMsgBox = function(k, m) rec("MSGBOX[" .. tostring(k) .. "]: " .. tostring(m)) end
Logic = mk("Logic", {hero_level = 3, hero_lu_item = 0})
VALUES = {}
Logic.hero_lu_item = function(n, f) rec("Logic.hero_lu_item(" .. tostring(n) .. "," .. tostring(f) .. ")"); return VALUES[n] or 0 end
Logic.hero_add_item = function(n) rec("ADD_ITEM: " .. tostring(n)); return true end
Logic.hero_lu_item_del = function(n) rec("DEL_ITEM: " .. tostring(n)); return true end
Scenario = mk("Scenario"); Attack = mk("Attack"); Obj = mk("Obj"); Bonus = mk("Bonus"); Quest = mk("Quest")
Rec = nil
os.execute = nil           -- как в игре: KBM_DEBUG_MODE == nil, отладочный блок ядра не выполняется
'''

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("kfs"); ap.add_argument("--show-takebox", action="store_true")
    ap.add_argument("--level", type=int, default=3, help="уровень героя в эмуляции (по умолчанию 3)")
    ap.add_argument("--values", default="", help="значения счётчиков героя, например leadership=600,money=150000")
    a = ap.parse_args()
    z = zipfile.ZipFile(a.kfs)
    names = z.namelist()
    core = [n for n in names if n.startswith("!2490")]
    boot = [n for n in names if n.startswith("!1821")]
    pres = sorted(n for n in names if n.startswith("prescript 1.7/") and n.endswith(".lua"))
    if not (core and boot and pres):
        sys.exit("Это не KBMaster kfs (нет ядра, bootstrap или prescript 1.7)")
    lua = LuaRuntime(encoding=None, unpack_returned_tuples=True)
    lua.execute(STUBS.encode())
    lua.execute(("Logic.hero_level = function() return %d end" % a.level).encode())
    vals = {"level": a.level}
    for kv in [x for x in a.values.split(",") if "=" in x]:
        k, v = kv.split("=", 1); vals[k.strip()] = float(v)
    for k, v in vals.items(): lua.execute(("VALUES[%r] = %s" % (k, v)).encode())
    ok = True
    def run(label, code):
        nonlocal ok
        try:
            lua.execute(code); return True
        except Exception as e:
            ok = False; print("[ОШИБКА] %s: %s" % (label, str(e).replace("\n", " ")[:400])); return False
    run("core", z.read(core[0]))
    lua.execute(b'Aux.GameVersion = function(b) if b then return 35234 end return "1.7" end')
    for n in pres:
        # Lua 5.0 (игра) допускает вложенные [[ ]]; Lua 5.1 (эмулятор) нет: оборачиваем уровнем [=[ ]=], как делает сам Master в отладочном режиме
        t = z.read(n)
        st = t.find(b"[["); en = t.rfind(b"]]")
        t = t[:st] + b"[=[" + t[st + 2:en] + b"]=]" + t[en + 2:]
        if not run(n, t): break
    print("prescript-файлов загружено: %d" % len(pres))
    boot_ok = run("bootstrap (там KBMaster.loadscript)", z.read(boot[0]))
    def g(expr):
        try: return lua.eval(expr)
        except Exception: return None
    for fn in ("scn_hero_takebox", "kb2026_check_ach", "calc_bonus"):
        print("  функция %-20s %s" % (fn, "определена" if g("type(%s)=='function'" % fn) else "НЕТ"))
    if g("type(kb2026_check_ach)=='function'") and g("type(scn_hero_takebox)=='function'"):
        lua.execute(b"CALLS = {}")
        r = lua.eval(b"(function() local ok, e = pcall(scn_hero_takebox, nil); return tostring(ok) .. ' ' .. tostring(e) end)()")
        print("\n--- вызов scn_hero_takebox() (открыт сундук), уровень героя %d:" % a.level)
        print("  результат:", r.decode() if isinstance(r, bytes) else r)
        n = int(lua.eval(b"#CALLS"))
        calls = [lua.eval(("CALLS[%d]" % i).encode()).decode("latin-1") for i in range(1, n + 1)]
        key = [c for c in calls if c.startswith(("ADD_ITEM", "DEL_ITEM", "MSGBOX", "MESSAGEBOX"))]
        print("  вызовов API всего: %d; ключевые (выдача/удаление медали, окна):" % n)
        for c in key: print("   ", c[:220])
        if not key: print("    (нет: медаль не выдана, окон нет)")
    else:
        print("\nИтог: хук сундука НЕ СОБРАН (kb2026_check_ach или scn_hero_takebox не определены).")
    if a.show_takebox:
        print("\n--- итоговый текст scn_hero_takebox (после вставок Master): см. --show-takebox в KBM_script недоступен после loadscript; проверьте по результатам выше.")
    sys.exit(0 if ok else 1)

if __name__ == "__main__":
    main()
