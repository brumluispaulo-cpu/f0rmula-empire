from fem_cdx import *
import unittest
class Checks(unittest.TestCase):
    def world(self,s=1):
        return World([530001,530002],s)
    def test_equity(self):
        for s in range(1,5):
            w=self.world(s)
            assert (w.book.cash==ratio(CAP[w.tier],20+5*w.size)*(s>=3)).all()
            a,b=w.simulate(2)
            assert (b.open_cash==a.cash).all() and (b.opening_equity==0).all()
            assert (a.income+a.open_cash+a.loan_in-a.paid==a.cash).all()
            assert (a.expense_in<=a.cap).all()
    def test_person(self):
        w=self.world()
        w.initialize_season(1)
        w.recruit(0,w.month_random[0].reshape(w.n,16),*w.reserves(24,12))
        w.driver_age[:]=32
        a=w.attr.copy()
        ids=w.ids.copy()
        w.age_people()
        assert (w.driver_age==33).all()
        diff=a[:,:2]-w.attr[:,:2]
        assert ((diff[:,:,[6,11]]>=1)&(diff[:,:,[6,11]]<=3)).all()
        assert (diff[:,:,0]==0).all()
        assert (ids==w.ids).all()
        w.replace_person(np.array([0]),0,np.zeros((1,34)),123456)
        assert w.attr[0,0,0]==30 and w.driver_age[0,0]==18 and w.ids[0,0]==123456
    def test_engineering(self):
        w=self.world()
        w.initialize_season(1)
        w.material[:]=0
        w.progress(True,2,.5)
        assert not w.gain.any()
        w.material[:]=1
        w.staff_skill[:]=50
        w.tech[:]=10
        w.progress(True,2,.5)
        assert np.unique(w.gain).size==1 and w.gain.min()>0
    def test_symmetry(self):
        a,b=self.world(),self.world()
        b.player=~b.player
        for x,y in zip(a.simulate(3),b.simulate(3)):
            cols=['player_proxy','game_over_proxy']
            pd.testing.assert_frame_equal(x.drop(columns=cols),y.drop(columns=cols))
    def test_isolation(self):
        a,b,c,d=[self.world(i) for i in range(1,5)]
        for w in (a,b,c,d):
            w.initialize_season(1)
        assert (a.investor_value==b.investor_value).all()
        assert (b.gp_market==c.gp_market).all()
        assert (c.applied_reducer==d.applied_reducer).all()
        assert (d.investor_value[d.tier==2]==c.investor_value[c.tier==2]).all()
        assert (d.investor_value[d.tier<2]>c.investor_value[c.tier<2]).all()
        assert (b.sign.ravel()==np.choose(b.tier,[45,35,25])).all()
        assert list(b.tv)==[350000000,810000000,1600000000]
    def test_partial_academy(self):
        w=self.world()
        b=w.book
        b.open(CAP[w.tier])
        b.cash[:]=60
        b.obligation("marketing",np.full(w.n,40))
        b.obligation("academy",np.full(w.n,50))
        b.settle()
        assert (w.youth_total==20).all()
        b.cash[:]=30
        b.settle()
        assert (w.youth_total==50).all()
    def test_support(self):
        w=self.world()
        next(w.simulate(1))
        assert (w.support_age>=22).all()
        assert (w.support_skill<=w.support_limit).all()
        assert (w.support_rates>0).all()
        assert (w.support_until>=1).all()
    def test_trade(self):
        w=self.world()
        w.initialize_season(1)
        b=w.book
        total=b.cash.sum()
        w.trade(0,1,100,"sport_hiring","staff_transfer_in")
        assert b.cash.sum()==total and b.flows['staff_transfer_in'][0]==100
        assert ratio(2,25)==1
