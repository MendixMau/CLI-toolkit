// The field copy's journeys file, reduced: the ids in file order and the TAGS block VERBATIM from the tagged
// tests/journeys.js of the field run (EssentialsBank 2db486e on 11.18, CAPTURE.md). Each journey is a stub that signs in
// as a role through tests/lib.js, records one step and signs out, so the runner and the lib run with no app.
const L = require('./lib');
const IDS = ["SKEL", "T-01", "T-02", "T-03", "T-04", "T-05", "T-06", "T-07", "T-08", "T-09", "T-10", "T-14", "T-11", "T-12", "T-13", "T-15", "T-16", "T-17", "T-18", "T-19", "T-20"];
const T = {};
IDS.forEach((id, i) => { T[id] = async () => {
  if (process.env.CRASH_ID === id) throw new Error('stub crash');
  const s = await L.login(['admin', 'staff', 'partner'][i % 3]);
  await L.step(id, 'stub', 'ran-' + L.lane().name, s.page, async () => { await new Promise(r => setTimeout(r, 20)); return true; });
  await L.logout(s);
}; });
const TAGS = {
  'SKEL': { touches: [] }, 'T-09': { touches: [] },
  'T-12': { touches: [] }, 'T-18': { touches: [] },
  'T-01': { touches: ['item:blank-name'] },   // asserts "Enter a name." for a blank item; an open New kit (T-03) commits a blank-named item
  'T-02': { touches: ['item:Diaper cream'] },
  'T-03': { touches: ['item:blank-name', 'stock:Newborn diapers@Main', 'stock:Baby wipes@Main'] },
  'T-05': { touches: ['stock:Baby wipes@Main', 'stock:Baby wipes@Westside'] },
  'T-11': { touches: ['request:Second Street', 'stock:Newborn diapers@Main', 'stock:Size 4 diapers@Main'] },
  'T-17': { touches: ['audit:Main', 'stock:Size 4 diapers@Main'] },
  'T-04': { touches: ['stock:Tampons'] }, 'T-07': { touches: ['stock:Tampons'] },
  'T-06': { touches: ['audit:Westside', 'stock:Adult briefs@Westside'] }, 'T-20': { touches: ['audit:Westside'] },
  'T-08': { touches: ['stock:Size 6 diapers@Main'] },
  'T-10': { touches: ['request:Pawnee Homeless Shelter'] }, 'T-14': { touches: ['request:Pawnee Homeless Shelter'] },
  'T-13': { serial: true, touches: ['requests'] }, 'T-15': { serial: true, touches: ['requests'] }, 'T-16': { serial: true, touches: ['requests'] },
  'T-19': { serial: true, touches: ['first-draft-row'] },
};
module.exports = { T, TAGS };
if (require.main === module) console.log('run me through bin/journeys-run.js');
