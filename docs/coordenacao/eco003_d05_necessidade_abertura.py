import numpy as np
W=np.array([[2500,4250,6000,9000,12000],[2500,4250,6000,9000,12000],[5000,8500,12000,21000,30000],[2000,3000,4000,6000,8000],[3000,5000,7000,11000,15000],[4000,7000,10000,17500,25000]])
PILOT=[10000,25000,60000,150000,350000]
CAP=[25e6,75e6,200e6];MULT=[1,3,8];MINL=[1,3,5]
FAB=np.array([20,25,40,25,15,80,70,40,50,15,100,25,25,20,15])*1000
MAT=np.array([[2,2,4,3,2,6,0,0,4,1,8,2,2,2,1],[3,3,5,4,3,8,5,3,5,2,10,3,3,3,2],[4,4,6,5,4,10,6,4,6,3,12,4,4,4,3]])
MAINT=[5000,12000,8000,3000]
LOG=[4.5,5.75,6.5];FUEL=[2,2.625,3];MKT1=[5,7.5,10]
cumpct=np.cumsum([1,1.125,1.5,1.875,2.25,3,3.75,4.5,6,7.5])
for t,n in enumerate("BSG"):
  for size in range(3):
    L=MINL[t];band=0;drv=PILOT[0 if size==0 else 1]
    wages=(2+size)*W[5,band]+(12+4*t+4)*W[1,band]+(2+size)*W[2,band]+(2+L)*W[0,band]+(2+size+L//2)*W[3,band]+(1+size)*W[4,band]+min(1+size,3)*3000+drv*2.4
    maint=sum(MAINT)*L
    act=MAT[t]>0
    fabcar=((FAB*MULT[t]+MAT[t]*15000)*act).sum()   # fabricação, material médio
    extcar=((1.5*FAB*MULT[t]+MAT[t]*15000)*act).sum()
    miss=0.4*2  # 40% de dois carros
    gp=CAP[t]*(LOG[t]+FUEL[t]+MKT1[t])/100/24 + 10*2*2800*MULT[t]
    pre=5*40000*MULT[t]+5*2*5*2800*MULT[t]
    need_fab=2*(wages+maint)+miss*fabcar+pre+2*gp
    need_ext=2*(wages+maint)+miss*extcar+pre+2*gp
    print(n,size,f"folha/mês {wages/1e3:.0f}k manut {maint/1e3:.0f}k GP {gp/1e3:.0f}k pré {pre/1e3:.0f}k faltantes fab {miss*fabcar/1e6:.2f} ext {miss*extcar/1e6:.2f} | necessidade {need_fab/1e6:.2f}–{need_ext/1e6:.2f} mi | 25%teto {CAP[t]*.25/1e6:.2f}")
