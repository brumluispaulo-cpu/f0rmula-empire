from pathlib import Path
from fractions import Fraction
import pandas as pd
def check(amount,n):
    payment=round(amount*.01/(1-1.01**(-n)))
    for j in range(n-1):
        amount+=round(Fraction(amount,100))-payment
        if amount<0:return False
    return True
if __name__=='__main__':
    for f in sorted(Path('dados/0').glob('53000[1-7]/dividas.csv.zst')):
        a=pd.read_csv(f)
        values=a[a.evento=='credito'].principal.unique()
        assert all(check(int(v),n) for v in values for n in (12,24,36))
        print(f,len(values),'OK para 12, 24 e 36 meses')
