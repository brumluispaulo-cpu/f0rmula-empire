import pair,finance,sys
from pair import sim,root,Path,tempfile
finance.install()
pair.interest_tracker()
r=sim.engine
r.model.ARM='F123'
r.model.COMPLETE=r.model.OPENING86=True
r.model.EXCLUDED=sim.market.EXCLUDED
sim.market.reset(530001)
sim.market.record,sim.market.close=sim.record,sim.close
sim.presence=bytearray([255])*100800
sim.inputs,sim.missing,pair.events=[],[],[]
sim.qualities,sim.failures,pair.interest_paid=pair.Counter(),pair.Counter(),pair.Counter()
with tempfile.TemporaryDirectory() as path:
    path=Path(path)
    r.metrics.start(path)
    with r.z.open(path/'ev.zst','wb') as stream:
        obs=pair.Audit(stream)
        rows=list(r.world(530001,0,int(sys.argv[1]),obs,'V2','C3'))
    r.metrics.finish()
    print(pair.pd.DataFrame(obs.rows)[['gps','crisis','failure','D_juros88','bloqueios88','atingiu88']].sum())
