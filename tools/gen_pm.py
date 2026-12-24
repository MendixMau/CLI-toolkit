import json,sys; sys.path.insert(0,'tools'); from spec_data import *
W=len(sys.argv)>1
lanes=[('contact','Business contact','role'),('inspector','Inspector','role'),('lead','Team lead','role'),('legal','Legal officer','role'),('admin','Administrator','role'),('auditor','Auditor','role'),('system','SafePlate','system'),('lab','Laboratory','external')]
MOD={p:b['module'] for b in BRDS for u in b['uc'] for p in u[3]}
def s(id,lane,title,page=None,uc=(),nx=(),kind=None,does=None,status=None):
    d=dict(id=id,lane=lane,title=title,useCases=[f'{x[:4]}:{x[5:]}' for x in uc],next=[n if isinstance(n,str) else dict(to=n[0],label=n[1]) for n in nx])
    if page: d['page']=MOD[page]+'.'+page
    for k,v in(('kind',kind),('does',does),('status',status)):
        if v: d[k]=v
    return d
P=[
('P1','Plan an inspection','A lead, or the app, plans who goes where and when.',[
 s('P1-01','lead','Sign in and see what waits','Home',['F001:UC-00','F006:UC-26'],['P1-02']),
 s('P1-02','lead','Look after the establishment','Establishment_Overview',['F001:UC-02'],['P1-03']),
 s('P1-03','lead','Plan and assign','Inspection_Plan',['F002:UC-04'],['P1-04']),
 s('P1-04','system','Check and store',does='Checks one open inspection, date, district, conflict, rotation and workload.',nx=['P1-05'],status='Planned'),
 s('P1-05','lead','Reschedule, reassign or cancel','Inspection_View',['F002:UC-05'],['P2-01'])]),
('P2','Inspect and submit','The inspector answers the checklist on a tablet and hands in samples.',[
 s('P2-01','inspector','Start and answer the checklist','Inspection_View',['F002:UC-08'],['P2-02'],status='In progress'),
 s('P2-02','inspector','Take a sample and hand it in','Sample_Edit',['F003:UC-09'],['P2-03']),
 s('P2-03','lab','Receive the sample, test it',kind='system',does='Answers 200 or 202, an error, or nothing.',nx=['P2-04']),
 s('P2-04','inspector','Synchronise and repair samples','LabLog_Overview',['F003:UC-10'],['P2-05']),
 s('P2-05','inspector','Submit','Inspection_View',['F002:UC-11'],['P2-06'],status='Submitted'),
 s('P2-06','lead','Approve or return?','Inspection_View',['F002:UC-12'],[('P3-01','Approve'),('P2-01','Return')],kind='decision')]),
('P3','Put it right','The business carries out its actions; the inspector verifies them.',[
 s('P3-01','system','Set rating, actions, next due date, follow-up',does='BR-21 to BR-23.',nx=['P3-02'],status='Approved'),
 s('P3-02','contact','See the result','MyEstablishments',['F004:UC-13'],['P3-03']),
 s('P3-03','contact','Ask for an extension','Extension_Ask',['F004:UC-16'],['P3-04']),
 s('P3-04','lead','Grant or refuse?','Action_View',['F004:UC-17'],[('P3-05','Grant'),('P3-05','Refuse')],kind='decision'),
 s('P3-05','contact','Report done','Action_View',['F004:UC-14'],['P3-06'],status='Reported'),
 s('P3-06','inspector','Verify or reject?','Action_View',['F004:UC-15'],[('P3-07','Verify'),('P3-05','Reject')],kind='decision'),
 s('P3-07','system','Close the inspection',does='BR-24.',kind='end',status='Closed')]),
('P4','Penalty','A legal officer proposes, others approve, the business settles.',[
 s('P4-01','legal','Create and propose','Penalty_Edit',['F005:UC-18'],['P4-02'],status='Proposed'),
 s('P4-02','legal','First approval?','Penalty_View',['F005:UC-19'],[('P4-04','Below threshold'),('P4-03','At or above'),('P4-01','Return')],kind='decision'),
 s('P4-03','lead','Second approval?','Penalty_View',['F005:UC-19'],[('P4-04','Approve'),('P4-01','Return')],kind='decision'),
 s('P4-04','legal','Settle','Penalty_Settle',['F005:UC-20'],['P4-05'],status='Settled'),
 s('P4-05','system','Close the inspection if nothing is left',does='BR-24.',kind='end')]),
('P5','Keep the service running','Administration, daily processing and oversight.',[
 s('P5-01','admin','Prepare and activate a checklist','Checklist_View',['F002:UC-21'],['P5-02']),
 s('P5-02','admin','Holidays and settings','Admin_Settings',['F001:UC-22'],['P5-03']),
 s('P5-03','admin','Link contacts','ContactLink_Edit',['F001:UC-03'],['P5-04']),
 s('P5-04','admin','Run daily processing','DailyProcessing',['F006:UC-23'],['P5-05']),
 s('P5-05','system','Overdue, late, planned',does='BR-41 to BR-43, also at 02:00 UTC.',nx=['P5-06']),
 s('P5-06','lead','Read the dashboard','Dashboard',['F006:UC-01'],['P5-07']),
 s('P5-07','auditor','Export as CSV','Inspection_Overview',['F006:UC-25'],['P5-08']),
 s('P5-08','auditor','Read the audit trail','Audit_Overview',['F001:UC-24'])]),
('P6','Conflicts of interest','A user steps back from an establishment.',[
 s('P6-01','inspector','Declare a conflict','Conflict_Declare',['F001:UC-06'],['P6-02']),
 s('P6-02','system','Hide everything of the establishment',does='BR-05, BR-06.',nx=['P6-03']),
 s('P6-03','admin','End a conflict','Conflict_End',['F001:UC-07'])])]
used={p for _,_,_,st in P for x in st for p in [x.get('page')] if p}
m=dict(schema='process-model/1',app='SafePlate',anchors='design/question-anchors.json',lanes=[dict(id=a,label=b,kind=c) for a,b,c in lanes],
 processes=[dict(id=a,title=b,summary=c,steps=d) for a,b,c,d in P],standalone=[dict(useCase='F006:UC-27',reason='Scripts for the operator, no screen.')])
json.dump(m,open('design/process-model.json','w'),indent=1)
