"""Recreate the synthetic data in a separate regenerated folder. Seed 201."""
import random as r, datetime as dt, csv,math,json,os
from pathlib import Path
out = Path(__file__).resolve().parents[1]/'regenerated'
out.mkdir(exist_ok=True)
os.chdir(out)
r.seed(201)
users=[]; events=[]; rows=[]
for i in range(1,30001):
 d=r.choices(['Mobile','Desktop'],[7,3])[0]; c=r.choice(['Search','Social','Direct','Email'])
 t=dt.datetime(2026,9,1)+dt.timedelta(seconds=r.randrange(30*86400-1800))
 v='-'; steps=[]
 for e,p in zip(['view','cart','checkout','purchase'],[1,dict(Search=.39,Social=.25,Direct=.44,Email=.5)[c],.68,.73 if d=='Desktop' else .52]):
  if e=='purchase' and v=='B':p+=.055
  if r.random()>=p:break
  if e=='checkout' and d=='Mobile':v=r.choice('AB')
  steps.append(e);events.append((len(events)+1,i,str(t),e));t+=dt.timedelta(seconds=r.randint(15,420))
 users.append((i,d,c,v));rows.append((*users[-1],int('cart'in steps),int('checkout'in steps),int('purchase'in steps)))
events+=r.sample(events,120);r.shuffle(events)

for filename,header,values in [
    ('events_raw','event_id visit_id event_ts stage',events),
    ('visits','visit_id device channel variant',users),
    ('visit_funnel','visit_id device channel variant cart checkout purchase',rows)
]:
    with open(filename+'.csv','w',newline='') as handle:
        writer=csv.writer(handle)
        writer.writerow(header.split())
        writer.writerows(values)
