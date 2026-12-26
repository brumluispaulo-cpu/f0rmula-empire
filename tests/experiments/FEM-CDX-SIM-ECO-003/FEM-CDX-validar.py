import pandas as pd, hashlib,sys
p=sys.argv[1]
assert hashlib.file_digest(open(p,'rb'),'sha256').hexdigest()=='63cac89da098b629053c9b96a21f18b3985edee856efb171d919a519e95c1b0f'
d=pd.read_csv(p,usecols=['seed','season','team','tier','position','next_tier','open_cash','cash','income','paid','loan_in','profit','expense_in','expense_out','cap','assets','wealth','nonprincipal_arrears','debt'])
assert len(d)==537600 and not d.isna().any().any()
assert d.set_index(['seed','season','team']).index.sort_values().equals(pd.MultiIndex.from_product([range(530001,530129),range(1,101),range(42)]))
for k in ['tier','next_tier']:
 g=d.groupby(['seed','season',k]).size().unstack()
 print(g.min(),g.max())
 assert (g.values==[16,14,12]).all()
assert (d.open_cash+d.income+d.loan_in-d.paid==d.cash).all()
assert (d.income-d.expense_in-d.expense_out==d.profit).all()
assert (d.cash+d.assets-d.debt-d.nonprincipal_arrears==d.wealth).all()
assert (d.expense_in<=d.cap).all()
print('OK',len(d))
