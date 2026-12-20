"""Rebuild the ShopLab results from two immutable CSVs. Run with Python 3.10+."""
from pathlib import Path
from math import sqrt
import pandas as pd
from scipy.stats import norm, binomtest
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'results'
OUT.mkdir(exist_ok=True)
visits = pd.read_csv(ROOT/'data/visits.csv')
raw = pd.read_csv(ROOT/'data/events_raw.csv', parse_dates=['event_ts'])
stages = ['view','cart','checkout','purchase']
assert not raw.isna().any().any() and not visits.isna().any().any()
assert visits.visit_id.is_unique and raw.stage.isin(stages).all()
clean = raw.drop_duplicates().sort_values(['visit_id','event_ts'])
assert clean.event_id.is_unique, 'Repeated IDs have conflicting details'
assert not clean.duplicated(['visit_id','stage']).any()
assert set(clean.visit_id)==set(visits.visit_id)
assert not clean.duplicated(['visit_id','event_ts']).any()
assert (clean.stage.map(dict(zip(stages,range(4)))) == clean.groupby('visit_id').cumcount()).all()
print('Raw, duplicates, clean, visits:',len(raw),len(raw)-len(clean),len(clean),len(visits))
times = clean.pivot(index='visit_id',columns='stage',values='event_ts')[stages]
df = visits.merge(times[stages[1:]].notna().astype(int),on='visit_id',validate='one_to_one')
assert (df.variant.isin(['A','B']) == (df.device.eq('Mobile') & df.checkout.eq(1))).all()
df.to_csv(OUT/'visit_funnel.csv',index=False)
def report(frame, key):
    t = frame.groupby(key).agg(views=('visit_id','size'),carts=('cart','sum'),
                              checkouts=('checkout','sum'),purchases=('purchase','sum'))
    t['conversion'] = t.purchases/t.views
    t['cart_rate'] = t.carts/t.views
    t['checkout_per_cart'] = t.checkouts/t.carts
    t['completion'] = t.purchases/t.checkouts
    t['cart_abandonment'] = 1-t.purchases/t.carts
    t['traffic_share'] = t.views/len(frame)
    t=t.sort_values('conversion',ascending=False)
    t.to_csv(OUT/(key+'.csv'))
    print(t.round(4).to_string())
    return t
report(df,'device')
report(df,'channel')
daily = df.join(times['view'].dt.date.rename('day'),on='visit_id')
report(daily,'day').sort_index().to_csv(OUT/'day.csv')
counts = times.count().rename('visits').to_frame()
counts['step_rate'] = counts.visits/counts.visits.shift()
counts['lost'] = -counts.visits.diff()
counts['share_of_views'] = counts.visits/len(df)
counts.to_csv(OUT/'funnel.csv')
print(counts)
# One independent simulated shopper per visit. Include all assigned checkouts.
ab = df[df.variant.isin(['A','B'])].groupby('variant').purchase.agg(['size','sum','mean'])
ab.to_csv(OUT/'variants.csv')
n,m = ab['size']
a,b = ab['mean']
pool = ab['sum'].sum()/(n+m)
delta = b-a
z = delta/sqrt(pool*(1-pool)*(1/n+1/m))
se = sqrt(a*(1-a)/n+b*(1-b)/m)
half = norm.ppf(.975)*se
stats = dict(difference_pp=100*delta,relative_lift=delta/a,z=z,p_two_sided=2*norm.sf(abs(z)),
             lower_pp=100*(delta-half),upper_pp=100*(delta+half),
             allocation_p=binomtest(int(n),int(n+m),.5).pvalue)
print(ab,stats)
pd.DataFrame([stats]).to_csv(OUT/'test.csv',index=False)
# One descriptive figure; stage counts use a common zero baseline.
import matplotlib
matplotlib.use('Agg')
from matplotlib import pyplot as plt
fig,ax=plt.subplots(figsize=(9,4))
bars=ax.barh(['Product view','Add to cart','Checkout','Purchase'],counts.visits,color=['#18354a','#156565','#16847a','#16847a'])
ax.invert_yaxis()
ax.set_xlim(0,34000)
ax.bar_label(bars,labels=[f'{i:,}' for i in counts.visits],padding=6)
ax.set_title('ShopLab    /    Visits reaching each stage',loc='left',pad=18)
ax.set_xlabel('Simulated visits in September 2026')
ax.spines[:].set_visible(False)
fig.tight_layout()
fig.savefig(OUT/'funnel.png',dpi=160)
