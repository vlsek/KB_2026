import csv, base64, html, os
O='medal_out/icons/'
FAM=[l.split() for l in []]
rows=list(csv.DictReader(open('ach4.csv',encoding='utf-8-sig')))
rows=[r for r in rows if r['id']!='champion']
B={'hero_level':('Сила',[1,2,3,4]),'leader':('Лидерство',[100,300,700,1500]),'treasury':('Защита',[1,2,3,4]),
'archmage':('Предел маны',[5,10,15,25]),'berserker':('Предел ярости',[5,10,15,25]),'quester':('Интеллект',[1,2,3,4]),
'family_man':('Лидерство',[50,100,200,400]),'swift':('Сила',[1,2,3,5]),'spirit_master':('Предел маны',[3,6,9,12]),
'heavy_hit':('Сила',[1,2,3,5]),'great_army':('Лидерство',[200,500,1000,2000]),'exterminator':('Сила',[1,2,3,4]),
'boss_hunter':('Защита',[1,2,3,4]),'veteran':('Защита',[1,2,3,4]),'enemy_of_all':('Сила',[1,2,3,4]),
'high_mage':('Интеллект',[1,2,3,5]),'no_book':('Предел ярости',[5,10,15,20]),'flawless':('Защита',[1,2,3,5])}
R=['I','II','III','IV']
def img(n,cls=''):
    d=base64.b64encode(open(O+n,'rb').read()).decode()
    return '<img class="ic %s" width="52" height="52" alt="" src="data:image/png;base64,%s">'%(cls,d)
def fmt(v): return '{:,}'.format(v).replace(',',' ')
out=[]
for i,r in enumerate(rows,1):
    fid=r['id']; st,vals=B[fid]
    trs=''
    for k in range(4):
        th=int(r['rank%d'%(k+1)])
        trs+='<tr><td class="c-ic">%s</td><td class="c-rk">%s</td><td>%s <b>%s</b></td><td>+%s %s</td></tr>'%(img('heroitem_kb26_%s_%d.png'%(fid,k+1)),R[k],html.escape(r['condition_ru']),fmt(th),fmt(vals[k]),st)
    out.append('<section><header>%s<div><h2>%s</h2><p>Слот %d. Пока не получена: серая иконка. Считается: <code>%s</code></p></div></header><table><thead><tr><th></th><th>Ранг</th><th>Что нужно сделать</th><th>Что даёт (черновик)</th></tr></thead><tbody>%s</tbody></table></section>'%(img('heroitem_kb26_%s_0.png'%fid,'lock'),html.escape(r['name_ru']),12+i,html.escape(r['counter']),trs))
page='''<title>Медали KB 2026</title>
<meta name="claude:viewport-fit-sides" content="cover">
<style>
:root{--bg:#f3f1ec;--fg:#23211d;--mut:#6b665c;--card:#fffdf8;--line:#d9d4c7;--acc:#8a5a14}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){--bg:#1b1a17;--fg:#ece7da;--mut:#a39d8e;--card:#252320;--line:#3a3731;--acc:#e0b565;color-scheme:dark}}
:root[data-theme="dark"]{--bg:#1b1a17;--fg:#ece7da;--mut:#a39d8e;--card:#252320;--line:#3a3731;--acc:#e0b565;color-scheme:dark}
body{background:var(--bg);color:var(--fg);font:15px/1.45 Inter,system-ui,sans-serif;padding-block:24px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
main{max-width:1100px;margin:0 auto}
h1{font:600 28px/1.2 "Space Grotesk",Inter,sans-serif;margin:0 0 6px;text-wrap:balance}
.lead{color:var(--mut);max-width:70ch;margin:0 0 20px}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(480px,1fr));gap:16px}
section{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:14px;min-width:0}
header{display:flex;gap:12px;align-items:center;margin-bottom:8px}
h2{font:600 18px/1.2 "Space Grotesk",Inter,sans-serif;margin:0}
header p{margin:2px 0 0;color:var(--mut);font-size:13px}
code{font-size:12px}
.ic{display:block;border-radius:4px}
.table-wrap{overflow-x:auto}
table{border-collapse:collapse;width:100%}
th{font-size:11px;letter-spacing:.06em;text-transform:uppercase;color:var(--mut);text-align:left;padding:4px 6px}
td{padding:6px;border-top:1px solid var(--line);vertical-align:middle}
.c-ic{width:60px}.c-rk{width:48px;font-weight:600;color:var(--acc)}
@media(max-width:520px){.grid{grid-template-columns:1fr}}
</style>
<main><h1>Медали KB 2026</h1>
<p class="lead">18 семейств, по одному на слот 13–30; у каждого четыре ранга. Новый ранг заменяет прежний в том же слоте, бонусы не складываются. Пороги взяты из <code>achievements_legend.csv</code> (часть предложена, нужна калибровка). Бонусы в последней колонке мой черновик на балансировку: технически проверен только +1 к интеллекту.</p>
<div class="grid">'''+''.join(out)+'</div></main>'
open('medal_table.html','w',encoding='utf-8').write(page)
print(len(page))
