import unittest
import industria30 as i
class Rules(unittest.TestCase):
    def test_time(self):
        for l in range(1,11):
            for k in ('motor','chassi','cambio'):
                self.assertEqual(i.development(100,k,l,i.Rules()),100)
                self.assertAlmostEqual(i.development(100,k,l,i.Rules(d114=True,d115=True)),(100 if k=='cambio' else 85)*(1-i.SPEED[l]/100))
    def test_centers(self):
        keys=['centro_hibrido',*['centro_'+str(k) for k in range(6)]]
        d=dict.fromkeys(keys,0);d[keys[-1]]=5
        for cat in 'BSG':
            z=i.centers(d,cat,keys)
            self.assertEqual(sum(x>0 for x in z.values()),6 if cat=='B' else 7)
            self.assertEqual(z[keys[-1]],5)
        self.assertEqual(d[keys[1]],0)
    def test_capacity(self):
        self.assertEqual(i.free_places(1,[]),1)
        self.assertEqual(i.free_places(4,[(1,2,3,4,5)]),3)
        self.assertEqual(i.free_places(4,[(1,),(2,),(3,)]),0)
        with self.assertRaises(ValueError):i.free_places(10,[(1,2),(1,3)])
    def test_leader(self):
        for n in range(1,6):
            e,l=i.contributions([1]*n,0)
            self.assertEqual(e,i.TEAM[n])
            self.assertEqual(l,1)
        for leader in (0,1):
            e,l=i.contributions([1,0,0,0,0],leader)
            self.assertAlmostEqual(.4*e+.25*l,.33 if leader==0 else .08)
        with self.assertRaises(ValueError):i.contributions([1],1)
    def test_mix(self):
        self.assertEqual(i.intervals((2,0,0,0,2)),((-3,5.5),(-3.5,8.5),(-2,4),(-3.5,7.5)))
        for k in range(5):
            self.assertEqual(i.intervals(tuple(int(j==k) for j in range(5))),i.INTERVALS[k])
    def test_target(self):
        for x,y in zip(range(0,101,25),(.3,.4,.5,.6,.7)):
            self.assertAlmostEqual(i.target(x),y)
            self.assertAlmostEqual(i.target(x,True),1-y)
    def test_bounds_all_cycles(self):
        import weekly,engineering
        for cat in 'BSG':
            for cycle in range(20):
                for attrs in engineering.regulation(cat,cycle)['componentes'].values():
                    for a,d in attrs.items():
                        f=dict(d['faixas'][cat],sentido=d['sentido'])
                        for x in (-200,200):
                            v=i.performance(f['min'],x,f,False)
                            self.assertTrue(f['min']<=v<=f['max'])
    def test_direction(self):
        for sign,start,clipped,improved in [('+',10,18,21),('-',30,22,19)]:
            limits=dict(min=10,max=30,sentido=sign)
            self.assertEqual(i.performance(start,-5,limits,True),clipped)
            self.assertEqual(i.performance(start,-5,limits,False),start)
            self.assertEqual(i.performance(20,5,limits,True),improved)
if __name__=='__main__':unittest.main()
