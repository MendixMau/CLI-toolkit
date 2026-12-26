// One journey per use case (T-01 to T-25). Each starts at the role's home and taps through. Expected values come from
// sources/SPEC.md and the demo data in sources/README.md, computed here from the date, never read from the app first.
const H = require('./h.js');
const { U, login, logout, step, menu, pickCombo, day, show, toWork, addWork, W0 } = H;
const T = {}, TAGS = {};

T['T-02'] = async () => {
  const s = await login(U.lead), p = s.page, name = 'Lantern Noodle House';
  await step('T-02', 'add', 'empty form is refused with field marks, window stays', p, async () => {
    await menu(p, 'Establishments'); await H.click(p, 'btnAddEstablishment'); await H.click(p, 'btnSave');
    const f = await H.field(p); return (/Enter the name/.test(f) && /Choose the size/.test(f)) || f; });
  await step('T-02', 'add', 'saved with next code, own district, due date 30 days on a working day', p, async () => {
    await H.fill(p, 'fldName', name); await H.fill(p, 'fldAddress', '5 Lamp Street');
    await pickCombo(p, 'fldEstablishmentType', 'Restaurant'); await pickCombo(p, 'fldRiskClass', 'Normal'); await pickCombo(p, 'fldSizeClass', 'Small');
    await H.click(p, 'btnSave'); const t = await H.text(p, 'establishmentView');
    const want = ['E-008', name, 'North', show(toWork(day(30))), 'Not rated']; const miss = want.filter(x => !t.includes(x)); return miss.length ? 'missing ' + miss : true; });
  await step('T-02', 'change', 'change is saved', p, async () => {
    await H.click(p, 'btnChange'); await H.fill(p, 'fldAddress', '6 Lamp Street'); await H.click(p, 'btnSave');
    return (await H.text(p, 'establishmentView')).includes('6 Lamp Street'); });
  await step('T-02', 'search', 'search part of name, other case; a South establishment is not found', p, async () => {
    await menu(p, 'Establishments'); await H.fill(p, 'gridEstablishmentsFilter1', 'lANTern'); await H.settle(p, 900);
    const a = await H.rows(p, 'gridEstablishments').count(); await H.fill(p, 'gridEstablishmentsFilter1', 'E-005'); await H.settle(p, 900);
    const b = await H.rows(p, 'gridEstablishments').count(); return (a === 1 && b === 0) || `found ${a}, ${b}`; });
  await logout(s);
};
TAGS['T-02'] = { touches: ['est:new'] };

module.exports = { T, TAGS };
if (require.main === module) (async () => { await H.start(); for (const id of process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(T)) await T[id](); await H.stop(); })();
