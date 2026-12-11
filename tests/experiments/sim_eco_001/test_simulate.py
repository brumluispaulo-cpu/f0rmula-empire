from decimal import Decimal, ROUND_HALF_UP
import unittest

import numpy as np
import pandas as pd

from simulate import (
    BASE, CAP, ECON, FIELDS, GRID, INCOME, IN_CAP, LAB, MAIN, M, OLD, OUT_CAP,
    SP_END, SP_GP, TYRE, USED, Book, World, category_ranks, condition_loss, reducer,
)

class EconomyTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.seed = 530001
        cls.main = pd.concat(World([cls.seed],MAIN).simulate(7),ignore_index=True)
        cls.old = next(World([cls.seed],OLD).simulate(1))

    def test_investor_table_and_exact_thresholds(self):
        np.testing.assert_array_equal(BASE*6//10//M,
            [[6,18,48],[9,27,72],[12,36,96],[15,45,120],[18,54,144]])
        sample=np.array([-1,0,25,26,50,51,100,101,150,151,200,201])
        np.testing.assert_array_equal(reducer(sample,100),[100,100,100,90,90,75,75,50,50,25,25,10])

    def test_fixed_nominal_investor_contract_and_exclusion_from_reducer(self):
        from dataclasses import replace
        world=World([self.seed],replace(MAIN,existing=True))
        first,second=list(world.simulate(2))
        mask=first.investor_reducer_pct==-1
        self.assertGreater(mask.sum(),0)
        np.testing.assert_array_equal(first.loc[mask,"investor"],second.loc[mask,"investor"])
        self.assertTrue((second.loc[mask,"investor_reducer_pct"]==0).all())

    def test_deliberately_asymmetric_sponsor_schedule(self):
        np.testing.assert_array_equal(SP_GP,[100,70,65,60,50,30,20])
        np.testing.assert_array_equal(SP_END,[125,120,115,110,105,100,70,65,60,50,30,10])
        frame=self.main
        self.assertTrue((frame.sponsor_gp<=2.4*frame.sponsor_sign+8).all())
        self.assertTrue((frame.sponsor_end<=.75*frame.sponsor_sign+7).all())
        self.assertEqual(self.old.sponsor_gp.sum()+self.old.sponsor_end.sum(),0)

    def test_legacy_no_double_operation(self):
        self.assertEqual(self.main.legacy_gp.sum(),0)
        self.assertEqual(self.old[["logistics","fuel","tyres","marketing"]].to_numpy().sum(),0)
        np.testing.assert_array_equal(self.old.legacy_gp,24*ECON["gp"][self.old.tier-1])
        self.assertEqual(len(FIELDS),len(set(FIELDS)))
        self.assertFalse(set(IN_CAP)&set(OUT_CAP))
        self.assertFalse(set(INCOME)&set(IN_CAP+OUT_CAP))

    def test_ledger_conserves_cash_and_debt_no_rescue_pool(self):
        frame=self.main
        np.testing.assert_array_equal(frame.cash,frame.open_cash+frame[list(INCOME)].sum(axis=1)+frame.loan_in-frame.paid)
        debt_before=frame.groupby("team").debt.shift().fillna(0).astype(int)
        np.testing.assert_array_equal(frame.debt,debt_before+frame.loan_in-frame.principal_paid)
        np.testing.assert_array_equal(frame.profit,frame[list(INCOME)].sum(axis=1)-frame[list(IN_CAP+OUT_CAP)].sum(axis=1))
        # Unfunded obligations remain in arrears, then settle using only financed cash.
        book=Book(1)
        book.open(np.array([1000]))
        book.obligation("maintenance",np.array([300]))
        book.settle()
        np.testing.assert_array_equal(book.arrears,[300])
        book.credit("tv",np.array([200]))
        book.settle()
        np.testing.assert_array_equal(book.cash,[0])
        np.testing.assert_array_equal(book.arrears,[100])

    def test_cap_reservation_and_no_optional_negative_cash(self):
        frame=self.main
        np.testing.assert_array_equal(frame.expense_in,frame[list(IN_CAP)].sum(axis=1))
        self.assertTrue((frame.expense_in<=frame.cap).all())
        book=Book(1)
        book.open(np.array([100]))
        book.credit("tv",np.array([100]))
        self.assertFalse(book.optional("testing",np.array([61]),0,40)[0])
        self.assertTrue(book.optional("testing",np.array([60]),0,40)[0])
        self.assertFalse(book.optional("marketing",np.array([41]),0)[0])
        np.testing.assert_array_equal(book.spent,[60])

    def test_reused_tyres_only_replenish_and_discard_used_sets(self):
        world=World([self.seed],MAIN)
        world.initialize_season(1)
        world.book.cash[:]=M*100  # Isolated fixture, outside simulation runs.
        world.tier[:]=0
        world.policy[:]=0
        wet=np.zeros((42,2),dtype=bool)
        ready,wear=world.tyre_order(wet,0,0)
        self.assertTrue(ready.all())
        np.testing.assert_array_equal(world.tyres[0,0],[3,2,2,4,4])
        opening=(np.array([3,2,2,4,4])*TYRE).sum()*2
        self.assertEqual(world.book.flows["tyres"][0],opening)
        world.tyres-=wear
        world.tyre_order(wet,1,0)
        self.assertEqual(world.book.flows["tyres"][0],opening+2*np.dot([2,2,1,0,0],TYRE))
        self.assertGreater(world.stats["tyres_reused"][0],0)

    def test_schedule_champions_and_transfers(self):
        frame=self.main
        np.testing.assert_array_equal(frame.groupby(["season","tier"]).size().unstack().values,
                                      np.tile(GRID,(7,1)))
        self.assertTrue((frame.groupby(["season","tier"]).wins.sum()<=24).all())
        self.assertTrue((frame[frame.position==1].groupby(["season","tier"]).size()==1).all())
        for col in ("promoted","demoted"):
            self.assertTrue((frame[col]<=1).all())
        self.assertEqual(frame.promoted.sum(),frame.demoted.sum())
        self.assertEqual(frame.used_bought.sum(),frame.used_sold.sum())
        self.assertEqual(frame.academy_transfer_out.sum(),frame.academy_transfer_in.sum())
        self.assertEqual(frame[(frame.tier<3)&(frame.season==6)].rule_changes.min(),1)
        self.assertFalse(USED[5] or USED[8])

    def test_interp_and_marketing_preserves_loss_sign(self):
        np.testing.assert_allclose(condition_loss([100,95,90,75,55,50,45,35,25,15,5.5,1]),
                                   [0,.125,.25,.75,3.25,5,6,7.75,9.25,17.5,37.5,50])
        world=World([self.seed],MAIN)
        world.initialize_season(1)
        world.rep[:]=50
        world.reputation(-3)
        self.assertTrue((world.rep<50).all())

    def test_recovery_does_not_sell_core_facility(self):
        world=World([self.seed],MAIN)
        world.initialize_season(1)
        initial=world.level.copy()
        world.book.cash[:]=0
        world.book.arrears[:]=M
        world.late_since[:]=0
        world.credit_and_recovery(np.zeros(world.n,dtype=np.int64),31)
        self.assertEqual(world.book.flows["facility_sale"].sum(),0)
        np.testing.assert_array_equal(world.level,initial)
        world.level[0,4]=world.level_purchased[0,4]=1
        world.credit_and_recovery(np.zeros(world.n,dtype=np.int64),31)
        self.assertGreater(world.book.flows["facility_sale"][0],0)
        self.assertEqual(world.level[0,4],0)

    def test_inflation_in_cents_over_a_century(self):
        world=World([self.seed],MAIN)
        world.index=1.03**99
        nominal=world.money(CAP)
        independent = (Decimal(2500000000)*Decimal("1.03")**99).quantize(Decimal(1), rounding=ROUND_HALF_UP)
        self.assertEqual(nominal[0],int(independent))
        np.testing.assert_allclose(nominal/world.index,CAP,atol=.1)

    def test_replay_unaffected_by_batching(self):
        a=list(World([self.seed],MAIN).simulate(3))
        b=list(World([self.seed+1,self.seed],MAIN).simulate(3))
        for original,extended in zip(a,b):
            pd.testing.assert_frame_equal(original,extended.query("seed == @self.seed").reset_index(drop=True))

    def test_player_ai_same_rules_for_matching_inputs(self):
        a=World([self.seed],MAIN)
        b=World([self.seed],MAIN)
        b.player[:]=False
        for player,ai in zip(a.simulate(4),b.simulate(4)):
            pd.testing.assert_frame_equal(player.drop(columns=["player_proxy","game_over_proxy"]),
                                          ai.drop(columns=["player_proxy","game_over_proxy"]))

    def test_stable_category_ranking(self):
        np.testing.assert_array_equal(category_ranks(np.array([[20,20,120,9,40,10]]),
                                                      np.array([[0,0,1,1,2,2]])),[[1,2,1,2,1,2]])

if __name__=="__main__":
    unittest.main(verbosity=2)
