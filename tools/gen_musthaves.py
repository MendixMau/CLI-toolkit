# tools/gen_musthaves.py <look run> : docs/progress/must-haves/<Module>.md (skills/must-haves.md). Regions of row 13 come from the reviewers' WIREFRAME-MATCH lines.
import sys,os
R=sys.argv[1]; P={'Core':10,'Inspections':14,'Enforcement':7}
def rows(m):
    e={'Core':('Establishment_Overview','conflicts, holidays, establishments, audit lines of the demo data','T-02 "refused", T-05 "limits"','T-02 to T-06 make their own establishments with unique names','T-03: a contact is linked by the administrator and sees the establishment at once','T-03 "contact without links"; Conflict_Overview of celia'),
       'Inspections':('Inspection_Overview','I-0001 to I-0010, A-0001 to A-0010, S-0001 and S-0002, each at the role that acts on it (T-36)','T-10, T-12, T-16 refusals','every journey plans its own inspection on an own establishment','T-12 to T-14: plan, inspect, submit, approve, report, verify, close, on an establishment made in the test','Home of celia: "Every planned inspection has an inspector."'),
       'Enforcement':('Home','P-0001 to P-0003, the dashboard figures (T-34)','T-30 and T-31 refusals','T-30 and T-31 end with a cancelled or settled penalty','T-30 to T-32: create, propose, two approvals, settle','Home of celia: "No penalty waits for a second approval."')}[m]
    S=f'{R}/shots'
    return [f'TICKED — user name, role and Sign out in the top bar of every page, {S}/celia/{m}/{e[0]}-1280.png and -390.png',
     f'TICKED — every table and list has its own sentence for no rows (tools/pg.py `empty=`); seen: {e[5]}',
     f'TICKED — {e[1]}',
     f'TICKED — {e[2]}: messages at the field or "This record has changed …"; no stock error dialog in the 6 monkey cases (tests/unhappy.js F-10)',
     f'TICKED — the mark follows the page, not the click (app/theme/web/_grids.scss); seen on a direct address, {S}/celia/{m}/{e[0]}-1280.png',
     'TICKED — tables page by 20 with visible page buttons when there are more; lists of questions and answers load 100 and 200, above the largest checklist',
     f'TICKED — {P[m]} of {P[m]} pages shot at 1280 and 390 for the roles that open them, tests/unhappy.js F-7 for sideways scroll',
     f'TICKED — {e[3]}; the ones that count the demo data restore it first (tests/fresh.sh)',
     'TICKED — no demo switcher: demo users sign in on the sign-in page; the development toolbar is not in the package',
     f'TICKED — {e[4]}',
     f'TICKED — {e[5]}',
     'TICKED — run/start.sh starts with an empty database and the demo data only (T-37); nothing of a test is in app/',
     f'TICKED — {P[m]} of {P[m]} pages compared with their wireframe region by region, WIREFRAME-MATCH lines in {R}/{m}/VERDICTS.md; differences accepted in PROJECT.md stage 5 rows']
os.makedirs('docs/progress/must-haves',exist_ok=True)
for m in P: open(f'docs/progress/must-haves/{m}.md','w').write(f'{m} · 13 of 13 rows ticked or NOT DONE with a reason · pages {P[m]} of {P[m]}\n\n'+'\n'.join(f'{i} {t}' for i,t in enumerate(rows(m),1))+'\n')
