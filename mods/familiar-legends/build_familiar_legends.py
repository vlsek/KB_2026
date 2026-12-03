#!/usr/bin/env python3
"""Port of 'FAMILIAR The Legends' improvements into our Master submod 101 (v1.3.2 -> v1.4.0).

Inputs (from repo root):
  kbmaster/mod_17_master_101_familiar.kfs      - our base (Master submod 101)
  FAMILIAR_The_Legends (1).kfs                 - donor
Output:
  mods/familiar-legends/out/mod_17_master_101_familiar_v14.kfs

Nothing from the donor's Replace/ (arena.lua, logic_hero.lua, hero.txt, items.txt, ignorecp.txt) is used.
Only familiar scripts/config/dialog/loc are merged; the two arena hooks are re-expressed as Master inserts.
"""
import io, os, re, sys, zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BASE = os.path.join(ROOT, "kbmaster", "mod_17_master_101_familiar.kfs")
DONOR = os.path.join(ROOT, "FAMILIAR_The_Legends (1).kfs")
OUT = os.path.join(os.path.dirname(__file__), "out", "mod_17_master_101_familiar_v14.kfs")
TOP = "mod_17_master_101_familiar/"
LEG = "FAMILIAR The Legends/familiar-lor/"

zb = zipfile.ZipFile(BASE)
zd = zipfile.ZipFile(DONOR)
files = {n: zb.read(n) for n in zb.namelist() if not n.endswith("/")}
donor = lambda n: zd.read(LEG + n)
log = []

def sub(text, old, new, count=1, tag=""):
    c = text.count(old)
    assert c == count, "%s: expected %d match(es) of %r, found %d" % (tag, count, old[:60], c)
    log.append("patched %s (%d)" % (tag or old[:40], c))
    return text.replace(old, new)

lf = lambda x: x.replace("\r\n", "\n")
crlf = lambda x: lf(x).replace("\n", "\r\n")

def u8(b):
    # byte-preserving: donor scripts are cp1251, we only insert ASCII
    return b.decode("latin-1")

# ---------------------------------------------------------------- scripts
# 1. logic_familiar.lua: donor version, adapted to the Legend (EE) base game
t = lf(u8(donor("logic_familiar.lua")))
# effect atoms that exist only in Crossworlds/Dark Side, not in Legend data.kfs
t = sub(t, '"effect_demonfury"', '"effect_rampage"', 1, "anger atom -> effect_rampage")
t = sub(t, '"effect_lycanthropy"', '"effect_bloodthirst"', 1, "bloodlust atom -> effect_bloodthirst")
# Legend has no 'glacial' resist: keep our 4 resists
t = sub(t, '  {name="glacial",  res=0},\n', '', 1, "resist table: no glacial")
t = sub(t, 'for i=2,5 do\n      table.remove(fam_resists,i)', 'for i=2,4 do\n      table.remove(fam_resists,i)', 1, "elements loop 2..4")
t = sub(t, '{"physical","magic","poison","glacial","fire"}', '{"physical","magic","poison","fire"}', 1, "handler_i_resist 4 types")
files[TOP + "scripts/logic_familiar.lua"] = crlf(t).encode("latin-1")

# 2. talents / dialog / Pokemon: donor versions as-is
for n in ("familiar_talents.lua", "familiar_dialog.lua", "Pokemon.lua"):
    files[TOP + "scripts/" + n] = donor(n)
# textgen: donor adds the glacial resist column -> NOT taken (stays ours)

# 3. familiar_beh.atom: donor (arenaonly, mind_immunitet, megaray/teleassault types, hint script, evilgenius class)
files[TOP + "familiar_beh.atom"] = donor("familiar_beh.atom")
# 4. dialog tree: donor (3 more skill-point answers, tied to cmd_dlg_condition13/14)
files[TOP + "220105196.chat"] = donor("220105196.chat")
# dialog actor: donor version (name key unchanged, no fixed portrait "face_hero_axa.png" = the Legends look; cpn_familiar_beh = "Jimadeo" below)
files[TOP + "871838971.act"] = donor("871838971.act")

# ---------------------------------------------------------------- Master_inc config
cfg_donor = lf(donor("hero_familiar.txt").decode("cp1251"))
cfg_ours = lf(files[TOP + "Master_inc/master_cfg_101.txt"].decode("cp1251"))
# keep our balance factor (donor halves it: 5e2) and our 'gathering' stub
cfg = sub(cfg_donor, "nonlinear_factor=5e2", "nonlinear_factor=1e3", 1, "keep nonlinear_factor 1e3")
m = re.search(r"\n(\tgathering \{.*?\n\t\})\n", cfg_ours, re.S)
assert m, "gathering block not found in our config"
cfg = sub(cfg, "      param2=1,1,1 // штраф\n    }\n  } \n}", "      param2=1,1,1 // штраф\n    }\n" + m.group(1).replace("\n\t", "\n    ").replace("\tgathering", "    gathering") + "\n  } \n}", 1, "re-add gathering stub")
files[TOP + "Master_inc/master_cfg_101.txt"] = crlf(cfg).encode("cp1251")

# ---------------------------------------------------------------- Master_inc items
itm = lf(files[TOP + "Master_inc/master_itm_101.txt"].decode("cp1251"))
itm = sub(itm, "    dlg12=1\n  }", "    dlg12=1\n    dlg13=1\n    dlg14=1\n  }", 1, "item params dlg13/dlg14")
itm = itm.rstrip("\n") + """
//лучевая болезнь от прострела (из The Legends; иконка заменена на штатную, чтобы не править атлас)
familiar_xray {
  category=s
  hide=1
  icon=s_overtime_weakness.png
  hint_config=object_spell
  school=3
  hint=familiar_xray_hint
  hint_header=familiar_xray_header
  params {
    type=penalty
    power=30 //%
    duration=1
  }
}
"""
files[TOP + "Master_inc/master_itm_101.txt"] = crlf(itm).encode("cp1251")

# ---------------------------------------------------------------- Master hooks
minc = u8(files[TOP + "Master_inc/Pokemon_minc.lua"])
new_evasion = ("""local arena_inc_evasion = [[
      --*******FAMILIAR EVASION (The Legends variant: dodge on the spot, no teleport)*********
      local fskills = handler_fam_unflatten_skills(Logic.hero_lu_var("fam_skills"))
      for ii,ti in ipairs(fskills) do
        local rnd = Game.Random(100)
        if Attack.act_is_spell(attacker,"drunken_condition") and Logic.obj_par("drunken_condition","multyplier") ~= nil then rnd = rnd * tonumber(Logic.obj_par("drunken_condition","multyplier")) end
        if ti.name == "evasion" and rnd <= tonumber(text_dec(Game.Config("familiar_beh/skills/evasion/param1"),ti.rank)) and Attack.act_name(receiver) == "familiar_beh" and (Attack.act_chesspiece(attacker) or Attack.act_pawn(attacker) and not Attack.act_name(attacker) == "poison_cloud") then
          local tshift = 0.1
          local angleto = Game.Dir2Ang(Attack.act_dir(receiver,attacker))
          aseq_spinleport(receiver,receiver,tshift,"void",angleto,true)
          Attack.log("add_blog_fam_evasion","name",blog_side_unit(receiver,0))
          Attack.val_store(receiver, "missed", 1)
          return MISS,0,"evade",""
        end
      end
      --********************************
]]
""")
a = minc.index("local arena_inc_evasion = [[")
b = minc.index("local arena_inc_summon = [[")
minc = minc[:a] + new_evasion.replace("\n", "\r\n") + "\r\n" + minc[b:]
minc = sub(minc, "local loghero_inc = [[", """local arena_inc_roundreset = [[
    for i=1, Attack.act_count()-1 do
        if Attack.act_name(i) == "familiar_beh" then
            Attack.val_store(i,"hb_made",0)
            Attack.val_store(i,"missed",0)
            Attack.val_store(i,"fam_beh_slave_bonus_turn",0)
            Attack.val_store(i,"fam_beh_master_bonus_turn",0)
        end
    end
]]

local loghero_inc = [[""".replace("\n", "\r\n"), 1, "add round-reset insert")
minc = sub(minc, 'KBMaster.newmod ("familiar","1.3.2")', 'KBMaster.newmod ("familiar","1.4.0")', 1, "mod version")
minc = sub(minc, '  Pokemon:insert ("arena",arena_inc_evasion,187)\r\n', '  Pokemon:insert ("arena",arena_inc_evasion,187)\r\n  Pokemon:insert ("arena",arena_inc_roundreset,356)\r\n', 1, "register round-reset at arena:356")
files[TOP + "Master_inc/Pokemon_minc.lua"] = minc.encode("latin-1")

# ---------------------------------------------------------------- localization (UTF-16LE + BOM, key=value, CRLF)
def lng_read(b):
    return b.decode("utf-16").replace("\r\n", "\n").split("\n")

def lng_kv(lines):
    d = {}
    for ln in lines:
        if "=" in ln and not ln.startswith("//"):
            k, v = ln.split("=", 1); d[k.strip()] = v
    return d

def lng_write(lines):
    return ("\ufeff" + "\r\n".join(lines)).encode("utf-16-le")

def merge_lng(base_path, donor_name, take_changed, rename=None):
    base_lines = lng_read(files[base_path])
    if base_lines and base_lines[0].startswith("\ufeff"): base_lines[0] = base_lines[0][1:]
    dd = lng_kv(lng_read(donor(donor_name)))
    if rename:
        dd = {rename.get(k, k): v for k, v in dd.items()}
    bd = lng_kv(base_lines)
    out = []
    for ln in base_lines:
        if "=" in ln and not ln.startswith("//"):
            k = ln.split("=", 1)[0].strip()
            if k in take_changed and k in dd:
                ln = k + "=" + dd[k]
        out.append(ln)
    new = [k for k in dd if k not in bd]
    return out, dd, new

RENAME = {"fam_skill_x_ray_rank_2_hint": "fam_skill_x-ray_rank_2_hint"}  # donor typo
CHANGED_RU = {"cpn_familiar_beh", "special_familiar_deadraiser_descript", "fam_skill_commander_rank_1_hint", "fam_skill_commander_rank_2_hint", "fam_skill_commander_rank_3_hint"}
lines, dd, new_ru = merge_lng(TOP + "loc/rus_familiar.lng", "rus_familiar.lng", CHANGED_RU, RENAME)
lines += ["", "//======== The Legends port (v1.4) ========"] + [k + "=" + dd[k] for k in new_ru]
files[TOP + "loc/rus_familiar.lng"] = lng_write(lines)

CHAT_CHANGED = {"chat_system_220105196_snap_2_answer_4", "fam_unlock_text_answer_2"}
lines, ddc, new_chat = merge_lng(TOP + "loc/rus_chat_familiar.lng", "rus_chat_familiar.lng", CHAT_CHANGED)
lines += [k + "=" + ddc[k] for k in new_chat]
files[TOP + "loc/rus_chat_familiar.lng"] = lng_write(lines)

# English: donor has no English; translations below are by Claude (please review)
EN = {
 "add_blog_familiar_slave_giveap_1": "^blog_td0^[name] is enraged and gets another turn.",
 "add_blog_familiar_slave_giveap_2": "^blog_td0^[name] are enraged and get another turn.",
 "add_blog_familiar_bloodlust_1": "^blog_td0^[name] revels in the enemy's pain and deals extra damage to [target].",
 "add_blog_familiar_bloodlust_2": "^blog_td0^[name] revels in the enemy's pain and deals extra damage to [targeta].",
 "familiar_xray_name": "Radiation Sickness",
 "SN_familiar_xray": "^spells_tN^",
 "familiar_xray_header": "^spells_tC^",
 "familiar_xray_small": "The unit is stricken with Radiation Sickness: its Attack, Defense and Health are reduced by 30%.",
 "familiar_xray_hint": "^spells_tEnew^ //^spells_tEcomplex0^",
 "add_blog_familiar_xray_1": "^blog_td0^[space][target] is stricken with Radiation Sickness.",
 "add_blog_familiar_xray_2": "^blog_td0^[space][targets] are stricken with Radiation Sickness.",
 "fam_skill_titan_rank_6_hint": "+750 health.",
 "fam_skill_regen_rank_5_hint": "Regenerates 30% health at the beginning of each round, capped at 500.",
 "fam_skill_vampire_rank_6_hint": "Heals by 35% of damage done in close combat, capped at 500.",
 "fam_skill_anger_header": "Evil Eye's Fury",
 "fam_skill_tireless_header": "Frenzy",
 "fam_skill_shock_header": "Shock",
 "fam_skill_x-ray_header": "Radiation Sickness",
 "fam_skill_bloodlust_header": "Bloodlust",
 "fam_skill_dominating_header": "Domination",
 "fam_skill_sleeping_ray_header": "Sleeping Ray",
 "fam_skill_dreadful_header": "Dreadful",
}
for i, p in enumerate((6, 13, 19, 25), 1):
    EN["fam_skill_anger_rank_%d_hint" % i] = "When damaged after finishing its turn, has a %d%% chance to gain 1 AP and an extra turn." % p
EN["fam_skill_tireless_rank_1_hint"] = "Retaliates against melee attacks twice. The second strike deals 75% damage."
EN["fam_skill_tireless_rank_2_hint"] = "Retaliates against melee attacks three times. The second strike deals 75% damage, the third 50%."
for i, p in enumerate((10, 20, 30), 1):
    EN["fam_skill_shock_rank_%d_hint" % i] = 'When using "<label=special_familiar_teleassault_name>" has a %d%% chance to shock the target.' % p
for i, p in enumerate((15, 25, 35), 1):
    EN["fam_skill_x-ray_rank_%d_hint" % i] = 'When using "<label=special_familiar_megaray_name>" has a %d%% chance to reduce the target\'s combat stats.' % p
for i, (p, q) in enumerate(((10, 10), (15, 17), (20, 25)), 1):
    EN["fam_skill_bloodlust_rank_%d_hint" % i] = "%d%% chance to deal %d%% extra damage when attacking." % (p, q)
for i, lv in enumerate(("level 1", "levels 1-2", "levels 1-3"), 1):
    EN["fam_skill_dominating_rank_%d_hint" % i] = "Attacks creatures of %s without a strong mind without being retaliated against." % lv
    EN["fam_skill_dreadful_rank_%d_hint" % i] = "Reduces initiative by 1 for creatures of %s without a strong mind." % lv
for i, lv in enumerate(("level 1", "up to level 2", "up to level 3", "up to level 4"), 1):
    EN["fam_skill_sleeping_ray_rank_%d_hint" % i] = "The basic ranged attack can put to sleep creatures %s without a strong mind." % lv if i > 1 else "The basic ranged attack puts to sleep level 1 creatures without a strong mind."
assert set(EN) == set(new_ru), "English key set != Russian new keys: %s" % (set(new_ru) ^ set(EN))
EN_CHANGED = {
 "special_familiar_deadraiser_descript": 'Familiar calls upon the dark powers, receiving the ability to raise allied undead from the corpses of fallen enemies. Health of raised undead depends on mastery and hero\'s intelligence. Number of charges depends on the familiar skill "<label=fam_skill_ritual_header>".',
 "cpn_familiar_beh": "Jimadeo",
 "fam_skill_commander_rank_1_hint": "Allied Beholders and Evil Eyes get +3 attack.",
 "fam_skill_commander_rank_2_hint": "Allied Beholders and Evil Eyes get +6 attack.",
 "fam_skill_commander_rank_3_hint": "Allied Beholders and Evil Eyes get +10 attack and +1 initiative.",
}
lines = lng_read(files[TOP + "loc/eng_familiar.lng"])
if lines[0].startswith("\ufeff"): lines[0] = lines[0][1:]
lines = [(k + "=" + EN_CHANGED[k]) if ("=" in ln and not ln.startswith("//") and (k := ln.split("=", 1)[0].strip()) in EN_CHANGED) else ln for ln in lines]
lines += ["", "//======== The Legends port (v1.4) ========", ] + [k + "=" + EN[k] for k in new_ru]
files[TOP + "loc/eng_familiar.lng"] = lng_write(lines)

EN_CHAT = {
 "chat_system_220105196_snap_2_answer_4": "^?^<gen=text_spend_skillpoint,5>",
 "chat_system_220105196_snap_2_answer_5": "^?^<gen=text_spend_skillpoint,6>",
 "chat_system_220105196_snap_2_answer_6": "^?^<gen=text_spend_skillpoint,7>",
 "chat_system_220105196_snap_2_answer_7": "^?^<color=80,80,80>Choose later.</color>",
}
lines = lng_read(files[TOP + "loc/eng_chat_familiar.lng"])
if lines[0].startswith("\ufeff"): lines[0] = lines[0][1:]
lines = [(k + "=" + EN_CHAT[k]) if ("=" in ln and not ln.startswith("//") and (k := ln.split("=", 1)[0].strip()) in EN_CHAT) else ln for ln in lines]
lines += [k + "=" + v for k, v in EN_CHAT.items() if k.endswith(("answer_5", "answer_6", "answer_7"))]
files[TOP + "loc/eng_chat_familiar.lng"] = lng_write(lines)
# (fam_unlock_text_answer_2: English keeps its own text; the story paragraph is unchanged in meaning)

# ---------------------------------------------------------------- 101.txt: version note
# shown in the Master mod list: it said "version 1.3" and the owner took v1.4 for the old mod (2026-12-03)
files[TOP + "101.txt"] = "\u0423\u0437\u043d\u0438\u043a, \u0432\u0435\u0440\u0441\u0438\u044f 1.4 \u0434\u043b\u044f \u041c\u0430\u0441\u0442\u0435\u0440-\u041c\u043e\u0434\u0430 (KB2026, \u0443\u043b\u0443\u0447\u0448\u0435\u043d\u0438\u044f The Legends)\r\n\u0410\u0432\u0442\u043e\u0440: NyRe".encode("cp1251")

os.makedirs(os.path.dirname(OUT), exist_ok=True)
with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as zo:
    for n in sorted(files):
        zo.writestr(n, files[n])
print("OK ->", OUT, "files:", len(files))
print("new RU keys:", len(new_ru), "| new chat keys:", len(new_chat))
print("\n".join(log))
