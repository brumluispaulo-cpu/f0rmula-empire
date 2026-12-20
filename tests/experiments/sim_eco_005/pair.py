import os,sys
from pathlib import Path
root=Path(__file__).resolve().parent
os.chdir(root.parent/'sim_eco_004')
sys.path.insert(0,str(root/'src' if sys.argv[1]!='Base' else Path.cwd()/'fase17/src'))
import run17
run17.BASE=root
arm,stage,i=sys.argv[1:]
with run17.ProcessPoolExecutor(2) as pool:
    list(pool.map(run17.run,[(stage,'F123' if arm=='Base' else arm,n) for n in (int(i),int(i)+1)]))
