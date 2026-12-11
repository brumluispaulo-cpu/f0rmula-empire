"""SIM-ECO-001, an isolated Monte Carlo experiment. Monetary state is int64 cents."""
from dataclasses import dataclass, replace
from pathlib import Path
import argparse
import json
import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parent
LAB = json.loads((ROOT / "lab_data.json").read_text())
CATEGORY = LAB["categories"]
GRID = np.array([row["gridSize"] for row in CATEGORY])
CAP = np.array([row["annualCostCapCents"] for row in CATEGORY])
M = 100_000_000
MULT = np.array([1, 3, 8])
EVENT_MONTH = [2,2,3,3,3,4,4,5,5,5,6,6,7,7,8,8,8,9,9,10,10,10,11,11]
POINT = np.array([25,18,15,12,10,8,6,4,2,1])
ECON = {k: np.array([row[k] for row in LAB["economy"]]) for k in LAB["economy"][0]}
BASE = np.array([[x["capitalCents"] for x in p["categoryReferences"]] for p in LAB["investor_profiles"]])
TARGET = np.array([[x["targetConstructorsPosition"] for x in p["categoryReferences"]] for p in LAB["investor_profiles"]])
WAGES = np.array(LAB["wages"])
FIXED = np.array([LAB["loan_payments"][x] for x in ("12","24","36")], dtype=np.int64)
FACILITIES = LAB["facilities"]
BUILD = np.array([f["baseBuildCents"] for f in FACILITIES])
MAINT = np.array([f["baseMonthlyMaintenanceCents"] for f in FACILITIES])
CORE = np.array([f["mandatoryCore"] for f in FACILITIES])
MAXLEVEL = np.array([f["maxLevel"] for f in FACILITIES])
MINLEVEL = np.array([1,3,5])
LEVEL_PCT = np.array([1000,1125,1500,1875,2250,3000,3750,4500,6000,7500])
LEVEL_DAYS = np.array([f["buildDays"] for f in LAB["facility_levels"]])
POLICIES = ["conservadora","equilibrada","agressiva","ineficiente"]
AI_POLICIES = [LAB["profiles"][key] for key in POLICIES[:3]] + [
    {"salary_pct":140,"years":3,"reserve_months":1,"actions":["fabrica","projeto","pesquisa","academia","jovem"]}]
LOGISTICS = np.array([45,55,65,75,85])
FUEL = np.array([15,22.5,30,40,50])
POWER_GAIN = np.array([0,.25,.75,1.25,1.75])/100
CONSUMPTION = np.array([0,.03,.02,.01,.04])
FUEL_WEAR = np.array([0,.00,.00,.03,.06])
POWER_LIMIT = np.array([500,800,1150])
MARK = np.array([10,15,20,25,30])
POS_REP = np.array([1,1.25,1.5,1.75,2])
NEG_REP = np.array([1.5,1.25,1,.75,.5])
TYRE = np.array([2950,2800,2385,2800,2950])*100
TYRE_SALE_OLD = np.array([2950,2800,2950,2800,2950])*100
SP_GP = np.array([100,70,65,60,50,30,20])
SP_END = np.array([125,120,115,110,105,100,70,65,60,50,30,10])
PILOT = np.array([10_000,25_000,60_000,150_000,350_000])*100
PIT_TRAIN = np.array([2500,7500,20000])*100
# Same order as GDD §5–6. Component identity spans both driver slots.
PART_NAMES = ("front_wing","rear_wing","floor","sidepods","cover","engine","ers","turbo",
              "gearbox","exhaust","chassis","front_susp","rear_susp","brake","radiator")
DEV = np.array([100,120,200,100,80,350,300,180,200,60,400,120,120,100,80])*100_000
FAB = np.array([20,25,40,25,15,80,70,40,50,15,100,25,25,20,15])*100_000
FAB_DAYS = np.array([2,2,3,2,2,5,4,3,4,1,6,2,2,1,1])
FIT_HOURS = np.array([.5,.75,2,.5,.5,4,3,2,3,1,8,2,2,1,1])
LIFE = np.array([2000,2500,2500,3000,3000,2500,3000,2500,3500,2000,6000,2500,2500,1500,3000])
MAT = np.array([[2,2,4,3,2,6,0,0,4,1,8,2,2,2,1],
                [3,3,5,4,3,8,5,3,5,2,10,3,3,3,2],
                [4,4,6,5,4,10,6,4,6,3,12,4,4,4,3]])
REPAIR = np.isin(PART_NAMES,["engine","gearbox","turbo","front_susp","rear_susp","radiator",
                              "floor","chassis","exhaust"])
OLD_REPAIR = REPAIR & ~np.isin(PART_NAMES,["floor","chassis","exhaust"])
USED = ~np.isin(PART_NAMES,["engine","gearbox"])
QUOTA = np.array([[99,99,99,99,99,5,0,0,6,8,4,99,99,99,99],
                  [99,99,99,99,99,5,5,5,5,8,4,99,99,99,99],
                  [99,99,99,99,99,4,4,4,4,8,4,99,99,99,99]])
INCOME = ("investor","sponsor_sign","sponsor_gp","sponsor_end","tv","race_prize","constructor",
          "investor_bonus","material_sale","part_sale","facility_sale","staff_transfer_in","academy_transfer_in")
IN_CAP = ("logistics","fuel","tyres","legacy_gp","engineering_wages","race_staff_wages","fabrication_wages",
          "development","fabrication","materials","repair","used_parts","emergency","external_parts","testing",
          "track_test_tyres","sport_hiring","sport_training")
OUT_CAP = ("marketing","driver_wages","driver_bonus","other_staff_wages","other_hiring","driver_release",
           "sport_release","other_release","academy","academy_transfer_out","construction","maintenance",
           "investor_fine","interest")
FINANCE = ("loan_in","principal_paid")
FIELDS = INCOME + IN_CAP + OUT_CAP + FINANCE

@dataclass(frozen=True)
class Config:
    cut: bool = True
    reducer: bool = True
    sponsor: bool = True
    logistics: bool = True
    marketing: bool = True
    fuel: bool = True
    tyres: bool = True
    engineering: bool = True
    legacy: bool = False
    mark_fixed: int = 0
    log_fixed: int = 0
    crisis: bool = False
    crash: float = 1.
    wear: float = 1.
    facilities: float = 1.
    credit: float = 1.
    indexed_public: bool = False
    inflation: float = .03
    low_renewal: bool = False
    weak_results: bool = False
    fine_65_gap: int = 8
    existing: bool = False
    tyre_carry: bool = True
    renewal: float = 1.
    return_on_development: float = 1.
    service_reserve_months: int = -1
    sporting_floor: bool = False

MAIN = Config()
OLD = Config(cut=False,reducer=False,sponsor=False,logistics=False,marketing=False,
             fuel=False,tyres=False,engineering=False,legacy=True,fine_65_gap=99)
SCENARIOS = {
    "principal":MAIN, "anterior":OLD,
    "sem_corte":replace(MAIN,cut=False), "sem_redutor":replace(MAIN,reducer=False),
    "sem_ambos":replace(MAIN,cut=False,reducer=False),
    "patrocinio_anterior":replace(MAIN,sponsor=False),
    "logistica_min":replace(MAIN,log_fixed=1), "logistica_max":replace(MAIN,log_fixed=5),
    "sem_logistica":replace(MAIN,logistics=False), "sem_combustivel":replace(MAIN,fuel=False),
    "sem_marketing":replace(MAIN,marketing=False), "marketing_min":replace(MAIN,mark_fixed=1),
    "marketing_max":replace(MAIN,mark_fixed=5), "sem_pneus":replace(MAIN,tyres=False),
    "pneus_sem_reuso":replace(MAIN,tyre_carry=False), "engenharia_anterior":replace(MAIN,engineering=False),
    "operacao_anterior":replace(MAIN,logistics=False,fuel=False,tyres=False,legacy=True),
    "crise":replace(MAIN,crisis=True), "acidentes":replace(MAIN,crash=3.),
    "desgaste":replace(MAIN,wear=1.65), "instalacoes":replace(MAIN,facilities=3.),
    "sem_credito":replace(MAIN,credit=0.), "sem_ofertas":replace(MAIN,low_renewal=True),
    "resultados_ruins":replace(MAIN,weak_results=True), "receita_indexada":replace(MAIN,indexed_public=True),
    "inflacao_5":replace(MAIN,inflation=.05), "vigentes":replace(MAIN,existing=True),
    "multa_65_6":replace(MAIN,fine_65_gap=6), "renovacao_menor":replace(MAIN,renewal=.65),
    "engenharia_menos_retorno":replace(MAIN,return_on_development=.55),
    "reserva_critica_um_mes":replace(MAIN,service_reserve_months=1),
    "desgaste_075":replace(MAIN,wear=.75),
    "classificacao_com_pontos":replace(MAIN,sporting_floor=True),
}

def ratio(x, n, d=100):
    return (x*n+d//2)//d

def bankround(x):
    return np.floor(x+.5).astype(np.int64)

def reducer(cash, cap):
    return np.select([cash*4<=cap,cash*2<=cap,cash<=cap,cash*2<=3*cap,cash<=2*cap],
                     [100,90,75,50,25],default=10)

def condition_loss(condition):
    return np.interp(condition,[0,1,10,20,30,40,50,60,70,80,90,100],
                     [100,50,25,10,8.5,7,5,1.5,1,.5,.25,0])

def ranks(score):
    """Stable ranks, 1 = best. Teams/drivers are already indexed by stable ID."""
    order = np.argsort(-score, axis=1, kind="stable")
    return np.argsort(order,axis=1)+1

def category_ranks(score, tier):
    return np.where(tier==0,ranks(np.where(tier==0,score,-1e12)),
                    np.where(tier==1,ranks(np.where(tier==1,score,-1e12)),
                             ranks(np.where(tier==2,score,-1e12))))

class Randoms:
    def __init__(self, seeds):
        self.seeds = seeds

    def year(self, year, channel, dimensions):
        """Draw each seed in its own stream, independent of run size or scenario."""
        return np.stack([np.random.default_rng(np.random.SeedSequence([seed,year,channel])).random(dimensions)
                         for seed in self.seeds])

class Book:
    def __init__(self, n):
        self.cash = np.zeros(n,dtype=np.int64)
        self.arrears = np.zeros(n,dtype=np.int64)
        self.principal_arrears = np.zeros(n,dtype=np.int64)
        self.cap = np.zeros(n,dtype=np.int64)
        self.flows = {}
        self.paid = self.cash.copy()

    def open(self, cap):
        self.cap = cap
        self.spent = np.zeros_like(self.cash)
        self.paid = np.zeros_like(self.cash)
        self.flows = {key:np.zeros_like(self.cash) for key in FIELDS}

    def credit(self, key, amount):
        self.flows[key] += amount
        self.cash += amount

    def obligation(self, key, amount):
        assert np.all(amount>=0)
        self.flows[key] += amount
        self.arrears += amount
        if key in IN_CAP:
            self.spent += amount

    def optional(self, key, amount, cash_reserve, cap_reserve=0, eligible=True):
        allow = eligible & (amount > 0) & (amount <= self.cash-self.arrears-cash_reserve)
        if key in IN_CAP:
            allow &= amount <= self.cap-self.spent-cap_reserve
        amount = np.where(allow,amount,0)
        self.flows[key] += amount
        self.cash -= amount
        self.paid += amount
        if key in IN_CAP:
            self.spent += amount
        return allow

    def settle(self):
        paid = np.minimum(self.cash,self.arrears)
        paid_principal = np.maximum(0,paid-(self.arrears-self.principal_arrears))
        self.cash -= paid
        self.arrears -= paid
        self.paid += paid
        self.principal_arrears -= paid_principal
        self.flows["principal_paid"] += paid_principal

class World:
    def __init__(self,seeds,cfg):
        self.rng = Randoms(seeds)
        self.seeds = np.array(seeds)
        self.w = len(seeds)
        self.n = len(seeds)*42
        self.cfg = cfg
        self.team = np.tile(np.arange(42),self.w)
        self.idx = np.arange(self.n)
        self.tier = np.tile(np.repeat(np.arange(3),GRID),self.w)
        design = self.rng.year(0,0,(42,12)).reshape(self.n,12)
        self.size = (self.team%3).copy()
        self.policy = (self.team//3)%4
        self.player = self.team==0
        self.aptitude = design[:,0]*10+(self.size-1)*1.6
        self.staff_skill = design[:,1]*9+30
        self.driver_skill = design[:,2:4]*12+36
        self.driver_age = 21+(design[:,8:10]*15).astype(np.int16)
        self.driver_fatigue = np.zeros((self.n,2))
        self.mechanics = design[:,4:8]*20+40
        self.youth_total = np.zeros(self.n,dtype=np.int64)
        self.youth_age = np.zeros(self.n,dtype=np.int64)+16
        self.rep = np.full(self.n,LAB["career_defaults"][0]["initialReputation"],dtype=float)
        self.tech = (self.size+1)*3.
        self.level = np.zeros((self.n,len(BUILD)),dtype=np.int16)
        self.level_purchased = self.level.copy()
        self.fac_ready = self.level.astype(np.int32)
        self.material = np.zeros(self.n,dtype=np.int64)
        self.condition = np.zeros((self.n,2,len(PART_NAMES)),dtype=np.float32)
        self.repairs = np.zeros_like(self.condition,dtype=np.int8)
        self.spares = np.zeros_like(self.condition,dtype=np.float32)
        self.used_quota = np.zeros_like(self.repairs)
        self.tyres = np.zeros((self.n,2,5),dtype=np.int16)
        self.book = Book(self.n)
        self.access = np.zeros(self.n,dtype=np.int16)
        self.tenure = np.zeros(self.n,dtype=np.int16)
        self.loan = np.zeros(self.n,dtype=np.int64)
        self.loan_term = self.loan.copy()
        self.loan_payment = self.loan.copy()
        self.loan_drawn = self.loan.copy()
        self.restructured = self.loan > 0
        self.late_since = np.full(self.n,-1)
        self.initial_tier = self.tier.copy()
        self.won = self.loan.copy()
        self.ever_both = np.zeros((self.n,2),dtype=bool)
        self.game_over = self.restructured.copy()
        self.financial_drop = self.restructured.copy()
        self.investor_years = self.loan.copy()
        self.investor_value = self.loan.copy()
        self.investor_target = self.loan.copy()+1
        self.sp_years = np.zeros((self.n,7),dtype=np.int16)
        self.sp_value = np.zeros((self.n,7),dtype=np.int64)
        self.sp_target = self.sp_years.copy()+1
        self.staff_years = self.loan.copy()
        self.salary_inflation = self.loan.copy()+1
        self.salary_bid_pct = self.loan.copy()+100
        self.salary_band = self.loan.copy()
        self.driver_salary = self.loan.copy()
        self.applied_reducer = self.loan.copy()
        self.oldest_recovery = self.loan.copy()

    def money(self, base):
        return bankround(base*self.index)

    def reputation(self, change):
        factor = np.where(change>=0,POS_REP[self.mark],NEG_REP[self.mark]) if self.cfg.marketing else 1.
        self.rep = np.clip(self.rep+change*factor,0,100)

    def state_debt(self):
        return self.loan+self.book.principal_arrears

    def stocks(self):
        return (self.spares>0).sum(axis=(1,2))+self.material

    def liquid(self, days=30):
        immediate = self.monthly*self.index*days/30 + self.next_gp_cost*2
        return np.maximum(0,self.book.cash-self.book.arrears-np.ceil(immediate).astype(np.int64))

    def facility_value(self):
        cumulative = np.r_[0,np.cumsum(LEVEL_PCT)]
        return self.money(((cumulative[self.level_purchased]*BUILD).sum(axis=1)*60)//100000)

    def event_status(self, day):
        self.book.settle()
        late = self.book.arrears>0
        new = late & (self.late_since<0)
        self.late_since[new] = day
        self.stats["insolvencies"] += new
        recovered = ~late & (self.late_since>=0)
        age = day-self.late_since
        self.stats["recovered"] += recovered
        self.stats["recovery_days"] += np.where(recovered,age,0)
        self.stats["recovery_max"] = np.maximum(self.stats["recovery_max"],np.where(recovered,age,0))
        expired = late & (age>=90)
        first_expiry = expired & ~self.expired_once
        self.expired_once |= expired
        self.stats["expired"] += first_expiry
        self.reputation(-10*first_expiry)
        self.game_over |= expired & self.player & (self.tier==0)
        self.financial_drop |= expired & self.player & (self.tier>0)
        self.late_since[recovered] = -1
        self.expired_once[~late] = False

    def initialize_season(self, year):
        self.year = year
        self.index = (1+self.cfg.inflation)**(year-1)
        self.begin_cash = self.book.cash.copy()
        self.begin_arrears = self.book.arrears.copy()
        self.begin_principal_arrears = self.book.principal_arrears.copy()
        self.begin_debt = self.state_debt().copy()
        self.book.open(self.money(CAP[self.tier]))
        self.season_tier = self.tier.copy()
        self.tenure += 1
        self.points = np.zeros((self.n,2),dtype=np.int32)
        self.team_wins = np.zeros(self.n,dtype=np.int32)
        self.previous_result = getattr(self,"position",GRID[self.tier]//2).copy()
        self.last_race = GRID[self.tier]//2
        self.stats = {k:np.zeros(self.n,dtype=np.int64) for k in (
            "insolvencies","recovered","recovery_days","recovery_max","expired","accidents","failures",
            "blocked_gps","running_cars","tyres_used","tyres_bought","tyres_reused","repairs","emergencies",
            "quota_penalties","used_bought","used_sold","materials_used","promoted","demoted","eligible",
            "blocked_reserve","blocked_facility","rule_changes","staff_hired","heated_market")}
        if year==1:
            self.expired_once = self.restructured.copy()
        self.mark = np.full(self.n,self.cfg.mark_fixed-1) if self.cfg.mark_fixed else np.array([0,2,4,4])[self.policy]
        self.log = np.full(self.n,self.cfg.log_fixed-1) if self.cfg.log_fixed else np.array([0,2,3,4])[self.policy]
        self.fuel = np.array([0,1,3,4])[self.policy]
        if not self.cfg.mark_fixed:
            self.mark[self.late_since>=0] = 0
        if not self.cfg.log_fixed:
            self.log[self.late_since>=0] = 0
        self.fuel[self.late_since>=0] = 0
        self.used_quota[:] = 0
        self.season_sponsor_base = np.zeros_like(self.sp_value)
        self.sponsor_paid = np.zeros_like(self.sp_value)
        self.sponsor_target_payout = np.zeros_like(self.sp_value)
        self.loan_drawn[:] = 0
        self.expired_mark = self.late_since>=0
        self.crisis = self.cfg.crisis and (4<=year<=9 or 32<=year<=37 or 62<=year<=67)
        self.month_random = self.rng.year(year,1,(12,42,16)).transpose(1,0,2,3)
        self.gp_random = self.rng.year(year,2,(24,42,40)).transpose(1,0,2,3)
        self.annual_random = self.rng.year(year,3,(42,24)).reshape(self.n,24)
        self.base_material_unit = self.money(800_000)
        self.purchase_material_unit = ratio(self.base_material_unit,90)
        self.material_need = MAT[self.tier,None,:]
        self.active = self.material_need>0
        self.fab_cost = self.money(FAB*MULT[self.tier,None])[:,None,:]
        self.external_cost = ratio(self.fab_cost,150)+self.money(1_500_000)*self.material_need
        self.repair_cost = ratio(self.fab_cost,25)+self.base_material_unit*self.material_need
        self.used_cost = ratio(self.fab_cost+self.base_material_unit*self.material_need,48)
        self.gp_log = bankround(self.book.cap*LOGISTICS[self.log]/24000) if self.cfg.logistics else np.zeros(self.n,dtype=np.int64)
        self.gp_fuel = bankround(self.book.cap*FUEL[self.fuel]/24000) if self.cfg.fuel else self.gp_log*0
        self.gp_market = bankround(self.book.cap*MARK[self.mark]/2400) if self.cfg.marketing else self.gp_log*0
        self.gp_old = self.money(ECON["gp"][self.tier]) if self.cfg.legacy else self.gp_log*0
        # A prudential tyre reserve assumes replenishing ten sets per driver per GP.
        tyre_reserve = self.money(10*2*280_000*MULT[self.tier]) if self.cfg.tyres else self.gp_log*0
        self.next_gp_cost = self.gp_log+self.gp_fuel+self.gp_old+tyre_reserve
        self.monthly = self.wages(reference=True).sum(axis=0)
        self.investor_years = np.maximum(0,self.investor_years-1)
        self.sp_years = np.maximum(0,self.sp_years-1)
        self.staff_years = np.maximum(0,self.staff_years-1)
        self.open_contracts()
        if year==1:
            target = np.where(CORE,MINLEVEL[self.tier,None],0)
            costs = ((np.r_[0,np.cumsum(LEVEL_PCT)][target]*BUILD)//1000).sum(axis=1)
            self.book.obligation("construction",self.money(costs))
            self.book.settle()
            self.level = target.astype(np.int16)
            self.level_purchased = self.level.copy()
            self.purchases(self.active.repeat(2,axis=1),24,initial=True)
        if year>1 and (year-1)%5==0:
            self.stats["rule_changes"] += 1
            self.tech *= .58
            self.sell_old_parts()
        # Cars entering a different category need compatible new equipment.
        if year>1:
            self.purchases((self.condition==0)&self.active,24,initial=True,eligible=self.changed_category)
        if year%2==0:
            self.preseason_tests()

    def open_contracts(self):
        rng = self.annual_random
        cfg = self.cfg
        ordinary = np.choose(self.policy,[0,1,3,2])+(self.size==2)
        ordinary = np.clip(ordinary,0,4)
        ordinary = np.minimum(ordinary,np.where(self.rep>=50,4,np.where(self.rep>=30,3,2)))
        ordinary = np.where(self.late_since>=0,0,ordinary)
        new = (self.investor_years==0)
        chance = np.clip((.89+.001*self.rep)*cfg.renewal,0,1)
        if self.crisis or cfg.low_renewal:
            chance = chance*(.22 if self.crisis else .5)
        available = new & ((rng[:,0]<chance)|(self.year==1))
        approval = reducer(self.liquid(),self.book.cap) if cfg.reducer else np.full(self.n,100)
        capital = BASE[ordinary,self.tier]
        if cfg.cut:
            capital = ratio(capital,60)
        capital = bankround(self.money(capital)*np.where(self.year==1,1.,(.75+.005*self.rep)))
        capital = ratio(capital,approval)
        term = np.choose(self.policy,[1,2,3,2])
        if cfg.existing and self.year==1:
            inherited = self.team%4==0
            capital = np.where(inherited,BASE[ordinary,self.tier],capital)
            term = np.where(inherited,3,term)
            approval = np.where(inherited,-1,approval)
        self.applied_reducer = np.where(available,approval,0)
        self.investor_value = np.where(available,capital,np.where(new,0,self.investor_value))
        self.investor_target = np.where(available,TARGET[ordinary,self.tier],self.investor_target)
        self.investor_years = np.where(available,term,self.investor_years)
        self.book.credit("investor",self.investor_value)
        tv = ECON["tv"][self.tier]
        self.book.credit("tv",self.money(tv) if cfg.indexed_public else tv)
        available_sp = (self.sp_years==0)&(rng[:,1:8] < np.clip((.62+.0025*self.rep)*(.27 if self.crisis else 1),0,1)[:,None])
        sponsor_base = np.column_stack((ECON["sponsor_main"][self.tier],np.repeat(ECON["sponsor_other"][self.tier,None],6,axis=1)))
        self.sp_value = np.where(available_sp,bankround(self.money(sponsor_base)*(.75+.005*self.rep[:,None])),
                                 np.where(self.sp_years>0,self.sp_value,0))
        self.sp_target = np.where(available_sp,np.clip(self.previous_result[:,None]+np.arange(7)%3-1,
                                                      1,GRID[self.tier,None]),self.sp_target)
        self.sp_years = np.where(available_sp,1+(rng[:,8:15]*3).astype(np.int16),self.sp_years)
        self.season_sponsor_base = self.sp_value.copy()
        split = ratio(self.sp_value,25) if cfg.sponsor else self.sp_value
        self.sponsor_paid += split
        self.book.credit("sponsor_sign",split.sum(axis=1))
        self.book.settle()

    def wages(self,reference=False):
        level = self.level
        preferred = np.array([0,1,2,2])[self.policy]
        band = np.zeros(self.n,dtype=int) if reference else self.salary_band
        engineers = (2+self.size+(level[:,7:].sum(axis=1)//5)).clip(2,24)
        techs = (2+level[:,1]).clip(2,15)
        mechanics = 12+4*self.tier+2*np.minimum(self.log,4)
        staff = 2+self.size+level[:,0]//2
        race = mechanics*WAGES[1,band]+(2+self.size)*WAGES[2,band]
        rnd = np.where(self.late_since>=0,0,np.minimum(1+self.size,3))
        others = (staff*WAGES[3,band]+(1+self.size)*WAGES[4,band]+rnd*300_000)
        drivers = PILOT[preferred] if reference else self.driver_salary
        result = np.array([engineers*WAGES[5,band],race,techs*WAGES[0,band],
                           others,ratio(drivers,240),np.minimum(level[:,6],4).astype(np.int64)*1_500_000])
        if reference:
            return result
        return bankround(result*self.salary_inflation/1_000_000) if not reference else result

    def reserves(self,gps_left,months_left):
        wages = self.wages()
        monthly = wages[:3].sum(axis=0)
        all_month = wages.sum(axis=0)+self.money((self.level*MAINT).sum(axis=1))
        regulated = self.next_gp_cost*gps_left+monthly*months_left
        months = np.array([p["reserve_months"] for p in AI_POLICIES])[self.policy]
        free = all_month*months+(self.next_gp_cost+self.gp_market)*2+self.loan_payment
        return free,regulated

    def bulk(self, mask, prices, first_key, reserve, cap_reserve, second=None, priority=None):
        """Commit whole units and charge separately for fabrication and consumed materials."""
        cost = np.broadcast_to(prices,mask.shape)
        total = cost if second is None else cost+second[1]
        total = np.where(mask,total,0).reshape(self.n,-1)
        if priority is not None:
            order = np.argsort(priority.reshape(self.n,-1),axis=1,kind="stable")
            total = np.take_along_axis(total,order,axis=1)
        limit = np.minimum(self.book.cash-self.book.arrears-reserve,self.book.cap-self.book.spent-cap_reserve)
        selected = (total>0)&(np.cumsum(total,axis=1)<=limit[:,None])
        if priority is not None:
            selected = np.take_along_axis(selected,np.argsort(order,axis=1),axis=1)
        selected = selected.reshape(mask.shape)
        axes = tuple(range(1,mask.ndim))
        self.book.optional(first_key,(selected*cost).sum(axis=axes),reserve,cap_reserve)
        if second is not None:
            self.book.optional(second[0],(selected*second[1]).sum(axis=axes),reserve,cap_reserve)
        return selected

    def purchases(self, mask, gp_left, initial=False, eligible=True):
        reserve, cap_reserve = self.reserves(gp_left,max((gp_left+1)//2,11 if initial else 0))
        if initial:
            reserve = self.gp_log*0
        elif self.cfg.service_reserve_months>=0:
            reserve = bankround(self.monthly*self.index)*self.cfg.service_reserve_months
            reserve += (self.next_gp_cost+self.gp_market)*2+self.loan_payment
        rooms = np.maximum(0,145*self.level[:,3]-self.stocks())
        room_mask = np.cumsum(mask.reshape(self.n,-1),axis=1).reshape(mask.shape)<=rooms[:,None,None]
        mask = mask & np.broadcast_to(np.asarray(eligible).reshape(-1,1,1),mask.shape)
        if initial:
            selected = self.bulk(mask,self.external_cost,"external_parts",reserve,cap_reserve)
            self.condition[selected] = 100
            self.repairs[selected] = 0
            return
        factory = np.minimum(5,np.select([self.level[:,1]<4,self.level[:,1]<7,self.level[:,1]<10],[1,3,4],default=5))
        assembly = (30+8*self.level[:,2])[:,None,None]
        producible = (FAB_DAYS*24+FIT_HOURS <= 180)&(FIT_HOURS <= assembly)
        internal = mask & (self.level[:,7:].max(axis=1)>0)[:,None,None] & producible
        internal &= np.cumsum(internal.reshape(self.n,-1),axis=1).reshape(mask.shape)<=(factory*2)[:,None,None]
        material_sorted = np.cumsum((internal*self.material_need).reshape(self.n,-1),axis=1).reshape(mask.shape)
        on_hand = material_sorted<=self.material[:,None,None]
        mat_cost = np.where(on_hand,0,self.material_need*self.base_material_unit)
        fabricated = self.bulk(internal,self.fab_cost,"fabrication",reserve,cap_reserve,("materials",mat_cost))
        consumed = (fabricated*self.material_need).sum(axis=(1,2))
        self.material -= (fabricated*on_hand*self.material_need).sum(axis=(1,2))
        self.stats["materials_used"] += consumed
        bought = self.bulk(mask & ~internal,self.external_cost,"external_parts",reserve,cap_reserve,
                           priority=np.where(room_mask,0,1)+np.broadcast_to(FAB,mask.shape))
        selected = fabricated | bought
        self.condition[selected] = 100
        self.repairs[selected] = 0

    def preseason_tests(self):
        reserve, cap_reserve = self.reserves(24,11)
        eligible = (self.policy!=0)&(self.condition.sum(axis=(1,2))>2000)&(self.late_since<0)
        track = self.money(4_000_000*MULT[self.tier])
        tyre = self.money(10*280_000*MULT[self.tier]) if self.cfg.tyres else track*0
        enough = (self.book.cash-self.book.arrears-reserve>=track+tyre)&(self.book.cap-self.book.spent-cap_reserve>=track+tyre)
        done = self.book.optional("testing",track,reserve,cap_reserve,eligible&enough)
        self.book.optional("track_test_tyres",tyre,reserve,cap_reserve,done)
        self.condition = np.where(done[:,None,None],np.maximum(0,self.condition-4),self.condition)
        self.tech += .5*done

    def sell_old_parts(self):
        depreciated = np.where(USED & self.active,
                               ratio(self.fab_cost+self.base_material_unit*self.material_need,42),0)
        value = bankround((depreciated*(self.condition+self.spares)/100).sum(axis=(1,2)))
        self.book.credit("part_sale",value)
        self.condition[:] = 0
        self.spares[:] = 0
        self.repairs[:] = 0

    def credit_and_recovery(self,forecast,day):
        book=self.book
        guaranteed = self.investor_value + (ratio(self.sp_value,25) if self.cfg.sponsor else self.sp_value).sum(axis=1)
        # Signed, unconditional fixed TV is counted in one sensitivity by the same rule in every world.
        guaranteed += self.money(ECON["tv"][self.tier]) if self.cfg.indexed_public else ECON["tv"][self.tier]
        debt = self.state_debt()
        credit_limit = np.floor_divide(guaranteed*30,100)
        want = np.maximum(0,forecast+book.arrears-book.cash)
        want = np.where((self.policy>=2)&(self.loan_term==0)&(day%365<150),
                        np.maximum(want,ratio(guaranteed,6)),want)
        principal = np.minimum(want,np.maximum(0,credit_limit-debt))
        terms = np.choose(self.policy,[1,1,0,2])
        months = np.array([12,24,36])[terms]
        eligible = ((self.loan_term==0)&(debt==0)&(self.rep>=5)&(self.late_since<0)
                    &(principal>=self.money(1_000_000))&(self.cfg.credit>0))
        draw = np.where(eligible,principal,0)
        fixed = bankround(draw*(FIXED[terms]/1e12))
        affordable = fixed*12<=ratio(guaranteed,30)
        draw = np.where(affordable,draw,0)
        self.loan += draw
        self.loan_drawn += draw
        self.loan_term = np.where(draw>0,months,self.loan_term)
        self.loan_payment = np.where(draw>0,fixed,self.loan_payment)
        assert np.all((draw==0)|(self.state_debt()<=credit_limit))
        book.credit("loan_in",draw)
        self.restructured[draw>0]=False
        distressed = (self.late_since>=0)&(day-self.late_since>=30)&(book.arrears>book.cash)
        facility = np.argmax(np.where(~CORE,self.level*BUILD,0),axis=1)
        sale = (distressed & ~CORE[facility] & (self.level[self.idx,facility]>0)
                & (self.fac_ready[self.idx,facility]<=day))
        current = self.level_purchased[self.idx,facility]
        cumulative = np.r_[0,np.cumsum(LEVEL_PCT)]
        book.credit("facility_sale",np.where(sale,self.money(ratio(cumulative[current]*BUILD[facility]//1000,60)),0))
        self.level[sale,facility[sale]]=0
        self.level_purchased[sale,facility[sale]]=0
        mat = np.where(distressed,self.material//2,0)
        book.credit("material_sale",mat*ratio(self.base_material_unit,70))
        self.material -= mat
        spare_sale = distressed[:,None,None] & USED & (self.spares>0)
        book.credit("part_sale",bankround((spare_sale*self.used_cost*self.spares/80).sum(axis=(1,2))))
        self.spares[spare_sale]=0
        # Refinance overdue principal without reducing principal or returning cash to the team.
        refi = distressed & ~self.restructured & (self.state_debt()>0)
        convert = np.where(refi,book.principal_arrears,0)
        self.loan += convert
        book.principal_arrears -= convert
        book.arrears -= convert
        self.loan_term = np.where(refi,24,self.loan_term)
        self.loan_payment = np.where(refi,bankround(self.loan*(FIXED[1]/1e12)),self.loan_payment)
        self.restructured |= refi

    def loan_service(self):
        balance = self.state_debt()
        interest = ratio(balance,1)
        portion = np.where(self.loan_term==1,self.loan,np.minimum(self.loan,np.maximum(0,self.loan_payment-interest)))
        self.book.obligation("interest",interest)
        self.book.arrears += portion
        self.book.principal_arrears += portion
        self.loan -= portion
        self.loan_term = np.maximum(0,self.loan_term-1)
        self.loan_payment = np.where(self.loan_term==0,0,self.loan_payment)

    def recruit(self,month,rnd,reserve,cap_reserve):
        if month==0:
            renew = self.staff_years==0
            self.salary_band = np.where(renew,np.where(self.late_since>=0,0,np.choose(self.policy,[0,1,2,3])),self.salary_band)
            self.salary_inflation = np.where(renew,bankround(np.full(self.n,self.index*1_000_000)),self.salary_inflation)
            self.driver_salary = np.where(renew,PILOT[self.salary_band],self.driver_salary)
            self.staff_years = np.where(renew,np.array([p["years"] for p in AI_POLICIES])[self.policy],self.staff_years)
            retired = (self.driver_age>=35)&(rnd[:,4:6]<np.clip((self.driver_age-34)*.11,0,.85))
            self.driver_age[retired] = (18+rnd[:,6:8]*8).astype(int)[retired]
            self.driver_skill[retired] = (35+rnd[:,8:10]*18)[retired]
        if month not in (0,3,6,9):
            return
        # Each of six candidates may accept only one bid. Winning one bid occupies one permanent slot.
        candidate = (rnd[:,0]*6).astype(int)
        salary_pct = np.array([p["salary_pct"] for p in AI_POLICIES])[self.policy]
        score = salary_pct+self.staff_years*6+self.rep*.2+rnd[:,1]*10
        interested = (self.late_since<0)&(self.book.cash>reserve)&(rnd[:,2]<.36)
        skill_gain = .7+2*rnd[:,3]
        term_remaining = np.maximum(0,12*self.staff_years-month)
        fee_driver = np.where(self.driver_age[:,0]>33,ratio(self.money(self.driver_salary*term_remaining),25),0)
        fee_staff = ratio(self.money(WAGES[5,self.salary_band]*term_remaining),25)
        optional_hire = self.money(np.full(self.n,350_000))
        for slot in range(6):
            role = slot//2
            fee = fee_driver+optional_hire if role==0 else fee_staff+optional_hire
            price_ok = self.book.cash-self.book.arrears-reserve>=fee
            if role==1:
                price_ok &= self.book.cap-self.book.spent-cap_reserve>=fee
            offers = (candidate==slot)&interested&price_ok
            values = np.where(offers,score,-1.).reshape(self.w,42)
            winner = np.argmax(values,axis=1)+np.arange(self.w)*42
            win = np.zeros(self.n,dtype=bool)
            win[winner] = offers[winner]
            assert np.all(win.reshape(self.w,42).sum(axis=1)<=1)
            self.stats["heated_market"] += offers & ~win
            self.stats["staff_hired"] += win
            key = "sport_hiring" if role==1 else "other_hiring"
            self.book.optional(key,optional_hire,reserve,cap_reserve,win)
            if role==0:
                self.book.optional("driver_release",fee_driver,reserve,cap_reserve,win)
                self.driver_skill[:,0] += win*skill_gain
                self.driver_age[win,0] = (22+rnd[win,4]*7).astype(np.int16)
            if role==1:
                self.book.optional("sport_release",fee_staff,reserve,cap_reserve,win)
                self.staff_skill += win*skill_gain
            if role==2:
                self.book.optional("other_release",fee_staff,reserve,cap_reserve,win)
                self.mechanics += (win*skill_gain)[:,None]*.4
        # An academy graduate is bought by at most one competitor, using the buyer's cash.
        outgoing = (self.youth_age>=24)&(self.youth_total>0)
        self.academy_market(outgoing,reserve,rnd)
        self.youth_age[outgoing]=16
        self.youth_total[outgoing]=0
        if month==6:
            self.staff_market(rnd,reserve,cap_reserve)

    def staff_market(self,rnd,reserve,cap_reserve):
        # At most one employer-to-employer transfer per world in this window.
        months_left = np.maximum(0,12*self.staff_years-6)
        fees = ratio(bankround(WAGES[5,self.salary_band]*self.salary_inflation/1e6)*months_left,25)
        for start in range(0,self.n,42):
            rows=np.arange(start,start+42)
            sellers=rows[(rnd[rows,7]<.10)&(self.staff_skill[rows]>35)&(fees[rows]>0)]
            if not len(sellers):
                continue
            seller=sellers[np.argmax(self.staff_skill[sellers])]
            fee=fees[seller]
            interested=(rows!=seller)&(self.late_since[rows]<0)&(rnd[rows,8]<.14)
            interested &= self.book.cash[rows]-self.book.arrears[rows]-reserve[rows]>=fee
            interested &= self.book.cap[rows]-self.book.spent[rows]-cap_reserve[rows]>=fee
            bidders=rows[interested]
            if not len(bidders):
                continue
            buyer=bidders[np.argmax(rnd[bidders,9]+self.rep[bidders]/100)]
            self.book.cash[buyer]-=fee
            self.book.paid[buyer]+=fee
            self.book.spent[buyer]+=fee
            self.book.flows["sport_hiring"][buyer]+=fee
            self.book.flows["staff_transfer_in"][seller]+=fee
            self.book.cash[seller]+=fee
            self.staff_skill[buyer]+=1.6
            self.staff_skill[seller]-=1.6

    def academy_market(self,outgoing,reserve,rnd):
        for world in range(self.w):
            start=world*42
            seller_ids=np.flatnonzero(outgoing[start:start+42])+start
            if not len(seller_ids):
                continue
            order=np.argsort(-rnd[start:start+42,1])+start
            chosen=set()
            for seller in seller_ids:
                price=int(ratio(self.youth_total[seller],150))
                buyer=next((b for b in order if b!=seller and b not in chosen and self.late_since[b]<0
                            and self.book.cash[b]-self.book.arrears[b]-reserve[b]>=price),None)
                if buyer is not None:
                    self.book.cash[buyer]-=price
                    self.book.paid[buyer]+=price
                    self.book.flows["academy_transfer_out"][buyer]+=price
                    self.book.cash[seller]+=price
                    self.book.flows["academy_transfer_in"][seller]+=price
                    self.driver_skill[buyer,1]+=.7
                    chosen.add(buyer)

    def facilities(self,day,reserve,cap_reserve,rnd):
        complete = self.fac_ready<=day
        self.level[complete] = self.level_purchased[complete]
        desired = MINLEVEL[np.minimum(self.tier+1,2)]
        needs_promotion = (self.access>=20)&(self.tier<2)&(self.previous_result<=5)
        promotion_need = CORE & (self.level_purchased<desired[:,None])
        options = np.maximum(0, np.choose(self.policy,[1,3,5,5])[:,None]-(~CORE)*1)
        target = np.maximum(MINLEVEL[self.tier,None]*CORE,options)
        if self.cfg.facilities>1:
            target = np.maximum(target,MAXLEVEL-1)
        permitted = (self.level_purchased<target)&(self.level_purchased<MAXLEVEL)&complete
        preference_by_policy = np.array([[1,7,1,2,0,0,0,6,4,3,2,1,1,1],
                                         [1,1,1,1,3,6,7,5,4,3,2,1,1,1],
                                         [1,3,1,1,6,4,2,8,6,5,4,3,2,1],
                                         [1,7,1,1,8,7,3,5,2,2,2,2,2,2]])
        preference = preference_by_policy[self.policy]+rnd[:,11,None] * np.arange(len(BUILD))/len(BUILD)
        for profile,policy in enumerate(AI_POLICIES):
            actions=policy["actions"]
            for action,site in (("fabrica",1),("pesquisa",7),("academia",6)):
                preference[self.policy==profile,site]+=len(actions)-actions.index(action)
        preference=np.where(needs_promotion[:,None]&promotion_need,50-self.level_purchased,
                            np.where(permitted,preference,-1))
        site=np.argmax(preference,axis=1)
        step=self.level_purchased[self.idx,site]
        price=self.money(ratio(BUILD[site],LEVEL_PCT[np.minimum(9,step)],1000))
        allowed=(preference[self.idx,site]>=0)&complete[self.idx,site]&(self.late_since<0)
        rate=np.where(self.policy==0,.25,np.where(self.policy==1,.40,.63))
        approved=self.book.optional("construction",price,reserve,cap_reserve,
                                    allowed&(rnd[:,12]<rate*self.cfg.facilities))
        self.level_purchased[approved,site[approved]]+=1
        self.fac_ready[approved,site[approved]]=day+LEVEL_DAYS[step[approved]]

    def month(self,month,day,gps_left):
        rnd=self.month_random[month].reshape(self.n,16)
        self.level[self.fac_ready<=day]=self.level_purchased[self.fac_ready<=day]
        if month==0:
            self.recruit(month,rnd,*self.reserves(gps_left,12))
        wages=self.wages()
        maintenance=self.money((self.level*MAINT).sum(axis=1))
        self.loan_service()
        for key,amount in zip(("engineering_wages","race_staff_wages","fabrication_wages"),wages[:3]):
            assert np.all(self.book.spent+amount<=self.book.cap)
            self.book.obligation(key,amount)
        for key,amount in zip(("other_staff_wages","driver_wages","academy","maintenance"),[*wages[3:],maintenance]):
            self.book.obligation(key,amount)
        self.monthly=bankround((wages.sum(axis=0)+maintenance)/self.index)
        self.credit_and_recovery(self.next_gp_cost*(EVENT_MONTH.count(month))+wages.sum(axis=0),day)
        self.event_status(day)
        academy_paid=np.where(self.book.arrears==0,wages[5],0)
        self.youth_total+=academy_paid
        self.drivers_age_now=rnd[:,15]
        reserve,cap_reserve=self.reserves(gps_left,11-month)
        if month!=0:
            self.recruit(month,rnd,reserve,cap_reserve)
        self.facilities(day,reserve,cap_reserve,rnd)
        desirable=np.where(self.policy==0,8,18)
        purchase=np.minimum(np.maximum(0,desirable-self.material),np.maximum(0,145*self.level[:,3]-self.stocks()))
        buy=self.book.optional("materials",purchase*self.purchase_material_unit,reserve,cap_reserve,
                               (self.late_since<0)&(month%3==0)&(self.level[:,7:].max(axis=1)>0))
        self.material+=purchase*buy
        variant=(rnd[:,13]*15).astype(int)
        can_project=(self.active[self.idx,0,variant])&(self.level[:,7:].max(axis=1)>0)&(self.late_since<0)
        allocated=(6+2*self.log<12+self.size*3)
        project=self.money(DEV[variant]*MULT[self.tier])
        did=self.book.optional("development",project,reserve,cap_reserve,can_project &
                               ((month<2)|~allocated)&(rnd[:,14]<np.choose(self.policy,[.18,.45,.68,.67])))
        self.tech+=did*(1.2+self.staff_skill/100)*self.cfg.return_on_development*np.where(self.policy==3,.37,1)
        test=self.money(np.where(self.level[:,5]>0,1_000_000,2_500_000)*MULT[self.tier])
        tested=self.book.optional("testing",test,reserve,cap_reserve,did&(month%2==0))
        self.tech+=tested*.35*self.cfg.return_on_development
        self.used_market(month,reserve,cap_reserve,rnd)
        stock_need=(self.condition>50)&(self.spares==0)&USED&self.active
        variants=np.arange(15)[None,None,:]
        stock_need &= variants==variant[:,None,None]
        stock_need &= (self.policy>0)[:,None,None] & (month%2==0)
        made=self.bulk(stock_need,self.fab_cost,"fabrication",reserve,cap_reserve,
                       ("materials",self.material_need*self.base_material_unit))
        self.spares[made]=100
        # One session in a chosen week, no more than four sessions per month, so no weekly limit breach.
        desired_sessions=np.choose(self.policy,[1,2,3,4])
        duration=np.choose(self.policy,[1,2,4,4])
        trained=self.book.optional("sport_training",self.money(PIT_TRAIN[self.tier]*duration*desired_sessions),
                                   reserve,cap_reserve,self.late_since<0)
        self.mechanics=np.minimum(100,self.mechanics+(trained*desired_sessions*(.50+.50*rnd[:,10]))[:,None]*.13)

    def used_market(self,month,reserve,cap_reserve,rnd):
        if month not in (2,5,8,11):
            return
        # A bounded, same-class market. Each transferred unit is removed from the seller's stock.
        part=(2,3,11,14)[month//3]
        asks=(self.spares[:,0,part]>0)&((self.late_since>=0)|(rnd[:,4]<.38))
        bids=(self.condition[:,0,part]<62)&(self.spares[:,0,part]==0)&(rnd[:,5]<.74)&(self.late_since<0)
        price=self.used_cost[:,0,part]
        bids &= (self.book.cash-self.book.arrears-reserve>=price)&(self.book.cap-self.book.spent-cap_reserve>=price)
        for start in range(0,self.n,42):
            end=start+42
            for tier in range(3):
                sellers=np.flatnonzero(asks[start:end]&(self.tier[start:end]==tier))+start
                buyers=np.flatnonzero(bids[start:end]&(self.tier[start:end]==tier))+start
                size=min(len(sellers),len(buyers))
                s,b=sellers[:size],buyers[:size]
                if size:
                    payment=price[b]
                    self.book.spent[b]+=payment
                    self.book.paid[b]+=payment
                    self.book.cash[b]-=payment
                    self.book.cash[s]+=payment
                    self.book.flows["used_parts"][b]+=payment
                    self.book.flows["part_sale"][s]+=payment
                    self.spares[b,0,part]=self.spares[s,0,part]
                    self.spares[s,0,part]=0
                    self.stats["used_sold"][s]+=1
                    self.stats["used_bought"][b]+=1

    def tyre_order(self, wet, gp, cap_reserve):
        # Sets per driver and compound M/S/H/I/W. Counts apply before the first session.
        dry = np.array([[3,2,2],[4,3,2],[5,3,2],[4,3,3]])[self.policy]
        wet_order = np.array([[4,4],[4,4],[5,4],[5,5]])[self.policy]
        target = np.concatenate((dry,wet_order),axis=1)[:,None,:]
        prior = self.tyres if self.cfg.tyre_carry else np.zeros_like(self.tyres)
        demand = np.maximum(0,target-prior)
        prices = self.money(TYRE*MULT[self.tier,None])[:,None,:]
        bill = (demand*prices).sum(axis=(1,2))
        mandate = ((bill<=self.book.cap-self.book.spent-cap_reserve)
                   &(bill<=self.book.cash-self.book.arrears))
        self.book.optional("tyres",bill,0,cap_reserve,mandate)
        self.stats["tyres_bought"]+= (demand*mandate[:,None,None]).sum(axis=(1,2))
        self.stats["tyres_reused"]+= (np.minimum(prior,target)*mandate[:,None,None]).sum(axis=(1,2))
        available = prior+demand*mandate[:,None,None]
        dry_use = np.array([2,2,1,0,0])[None,None,:]+np.array([1,0,0,0,0])[None,None,:]*(gp%2)
        wet_use = np.array([1,1,0,3,3])[None,None,:]
        use = np.minimum(available,np.where(wet[:,:,None],wet_use,dry_use))*mandate[:,None,None]
        self.tyres=available
        return mandate,use

    def prepare_parts(self, rnd, gp_left, months_left, repair_in_time=True):
        reserve,cap_reserve = self.reserves(gp_left,months_left)
        if self.cfg.service_reserve_months>=0:
            reserve = bankround(self.monthly*self.index)*self.cfg.service_reserve_months
            reserve += (self.next_gp_cost+self.gp_market)*2+self.loan_payment
        replace_below = np.choose(self.policy,[13,18,22,24])[:,None,None]
        need = self.active & (self.condition<=replace_below)
        transported = np.cumsum((need&(self.spares>0)).reshape(self.n,-1),axis=1).reshape(need.shape)
        swap = need & (self.spares>0) & (transported<=(10+5*self.log)[:,None,None])
        self.condition[swap]=self.spares[swap]
        self.spares[swap]=0
        self.repairs[swap]=0
        self.new_part |= swap
        need &= ~swap
        repairable = REPAIR if self.cfg.engineering else OLD_REPAIR
        normal_gap = 180
        on_time = (np.maximum(24,FAB_DAYS*12)+FIT_HOURS+2<=normal_gap)&repair_in_time
        can_repair=need&repairable&on_time&(self.repairs<2)&(self.condition>0)
        # At heavily quota-limited parts a repair is attempted first.
        repaired=self.bulk(can_repair,self.repair_cost,"repair",reserve,cap_reserve,
                           priority=np.broadcast_to(QUOTA[self.tier,None,:],need.shape))
        recovery = (.30+.20*rnd[:,8]) if self.cfg.engineering else (.15+.05*rnd[:,8])
        self.condition += repaired*(100-self.condition)*recovery[:,None,None]
        self.repairs += repaired
        self.stats["repairs"]+=repaired.sum(axis=(1,2))
        initial_condition=self.condition.copy()
        self.purchases(need&~repaired,gp_left,eligible=True)
        self.new_part |= (self.condition==100)&(initial_condition!=100)

    def emergency(self, dmg, rnd, months_left, gp_left):
        if not self.cfg.engineering:
            return
        reserve,cap_reserve=self.reserves(gp_left,months_left)
        # Before race day, simulator allows delivery (4h), fitting and 2h inspection.
        hours=6+rnd[:,10]*16
        available=(4+FIT_HOURS+2<=hours[:,None,None])&USED&self.active
        options = dmg & (self.condition<12)&available
        priorities=np.where(options,self.condition,999).reshape(self.n,-1)
        ix=np.argmin(priorities,axis=1)
        part=ix%15
        car=ix//15
        price=2*self.external_cost[self.idx,0,part]
        bought=self.book.optional("emergency",price,0,cap_reserve,(priorities[self.idx,ix]<999)&~self.emergency_used)
        row=self.idx[bought]
        self.condition[row,car[bought],part[bought]]=100
        self.repairs[row,car[bought],part[bought]]=0
        self.new_part[row,car[bought],part[bought]]=True
        self.stats["emergencies"]+=bought
        self.emergency_used|=bought

    def incident(self, rnd, phase, wet, running):
        available=np.broadcast_to(self.active,self.condition.shape)
        prefix=11+phase*8
        # Two independent opportunity draws per driver. Track time and condition drive hazard.
        accident=rnd[:,prefix:prefix+2] < np.array([.024,.016,.052])[phase]*self.cfg.crash*(1+.65*wet)
        state=np.where(available,self.condition,100).min(axis=2)
        # Each repair reduces the unit's reliability by five points permanently.
        reliability=np.where(available,75-5*self.repairs,75).min(axis=2)
        mechanical=(.009+np.maximum(0,48-state)/1800+(75-reliability)*.0006)
        failure=rnd[:,prefix+2:prefix+4] < mechanical*np.array([.8,.6,1.5])[phase]
        accident &= running
        failure &= running
        hit=accident|failure
        selected=(rnd[:,prefix+4:prefix+6]*15).astype(int)
        selected=np.where((self.tier[:,None]==0)&((selected==6)|(selected==7)),2,selected)
        incident=np.zeros_like(self.condition,dtype=bool)
        incident[self.idx[:,None],np.arange(2),selected]=hit
        severity=(35+65*rnd[:,prefix+6:prefix+8])*(1+.25*failure)
        self.condition[self.idx[:,None],np.arange(2),selected]=np.maximum(
            0,self.condition[self.idx[:,None],np.arange(2),selected]-hit*severity)
        self.stats["accidents"]+=accident.sum(axis=1)
        self.stats["failures"]+=failure.sum(axis=1)
        return incident,hit

    def gp(self, gp,month,day):
        self.book.settle()
        rnd=self.gp_random[gp].reshape(self.n,40)
        world_weather=rnd.reshape(self.w,42,40)[:,:3,0]
        wet=(world_weather[self.idx//42,self.tier]<.28)[:,None]
        wet=np.broadcast_to(wet,(self.n,2))
        left=23-gp
        months_left=11-month
        self.new_part=np.zeros_like(self.condition,dtype=bool)
        self.prepare_parts(rnd,24-gp,months_left)
        forced=self.gp_log+self.gp_fuel+self.gp_old
        future_cap=self.reserves(left,months_left)[1]
        # Safe reservation for contracted charges, plus regulated payroll still due.
        assert np.all(self.book.spent+forced+self.wages()[:3].sum(axis=0)*months_left<=self.book.cap)
        for name,amount in (("logistics",self.gp_log),("fuel",self.gp_fuel),("legacy_gp",self.gp_old),
                            ("marketing",self.gp_market)):
            self.book.obligation(name,amount)
        self.book.settle()
        if self.cfg.tyres:
            tyre_ready,tyre_usage=self.tyre_order(wet,gp,future_cap)
        else:
            tyre_ready=self.book.arrears==0
            tyre_usage=np.zeros_like(self.tyres)
        race_ready=tyre_ready&(self.book.arrears==0)
        ready_car=race_ready[:,None]&(np.where(self.active,self.condition,100).min(axis=2)>0)
        tyre_usage*=ready_car[:,:,None]
        self.stats["tyres_used"]+=tyre_usage.sum(axis=(1,2))
        self.tyres-=tyre_usage
        engine_power=np.minimum(POWER_LIMIT[self.tier],
                        (np.array([450,700,1000])[self.tier]+self.tech*.53)
                        *(1+(POWER_GAIN[self.fuel] if self.cfg.fuel else 0)))
        assert np.all(engine_power<=POWER_LIMIT[self.tier])
        distance=np.array([115,35,305],dtype=float)
        extra_wear=FUEL_WEAR[self.fuel] if self.cfg.fuel else np.zeros(self.n)
        wear=(100/(LIFE[None,None,:]*(.92+self.staff_skill[:,None,None]/610)))*self.cfg.wear
        wear=wear*(1+extra_wear[:,None,None])*np.where(wet[:,:,None],.93,1)
        wear= np.where(self.active,wear,0)
        quota_uses=(self.new_part|(self.used_quota==0)) & self.active & ready_car[:,:,None]
        self.used_quota += quota_uses.astype(np.int8)
        self.new_part[:]=False
        self.condition=np.maximum(0,self.condition-distance[0]*wear*ready_car[:,:,None])
        damage_p, _ = self.incident(rnd,0,wet,ready_car)
        self.emergency_used=np.zeros(self.n,dtype=bool)
        self.emergency(damage_p,rnd,months_left,24-gp)
        ready_quali=race_ready[:,None]&(np.where(self.active,self.condition,100).min(axis=2)>0)
        self.condition=np.maximum(0,self.condition-distance[1]*wear*ready_quali[:,:,None])
        damage_q, _ = self.incident(rnd,1,wet,ready_quali)
        self.emergency(damage_q & ~damage_p,rnd,months_left,24-gp)
        ready_race=race_ready[:,None]&(np.where(self.active,self.condition,100).min(axis=2)>0)
        self.used_quota += (self.new_part & self.active & ready_race[:,:,None]).astype(np.int8)
        quota=(self.used_quota>QUOTA[self.tier,None,:])&self.new_part
        quota |= (self.used_quota>QUOTA[self.tier,None,:])&quota_uses
        penalty=quota.any(axis=2)
        self.stats["quota_penalties"]+=penalty.sum(axis=1)
        pit_required=12+4*self.tier
        carried_mechanics=pit_required+2*self.log
        pit_time_bonus=(self.mechanics.mean(axis=1)-50)*.045
        staff_available=np.minimum(carried_mechanics,pit_required)
        assert np.all(staff_available==pit_required)
        self.driver_fatigue=np.maximum(0,self.driver_fatigue-4)+ready_race*(3+rnd[:,5:7]*5)
        weakness=(16 if self.cfg.weak_results else 0)*(self.size==0)
        efficiency=np.where(self.policy==3,-2.,0.)
        pace=(self.aptitude+self.tech+pit_time_bonus+(engine_power/POWER_LIMIT[self.tier])*12
              +efficiency-weakness+((CONSUMPTION[self.fuel] if self.cfg.fuel else 0)*8))
        component_loss=(condition_loss(self.condition)*self.active).sum(axis=2)/self.active.sum(axis=2) if self.cfg.engineering else 0
        pace=pace[:,None]+self.driver_skill*.42-self.driver_fatigue*.09-component_loss*.8
        qualify_score=np.where(ready_quali,pace+rnd[:,2:4]*35-penalty*130,-1e6)
        qualify=category_ranks(qualify_score.reshape(self.w,84),np.repeat(self.tier.reshape(self.w,42),2,axis=1)).reshape(self.n,2)
        _, hit=self.incident(rnd,2,wet,ready_race)
        self.condition=np.maximum(0,self.condition-distance[2]*wear*ready_race[:,:,None]*np.where(hit[:,:,None],.58,1))
        late_failure=np.where(self.active,self.condition,100).min(axis=2)<=0
        classified=ready_race&(~(hit|late_failure)|(rnd[:,7:9]<.18))
        pace = pace+rnd[:,4:6]*51-qualify*.25-(hit|late_failure)*43
        score=np.where(classified,pace,-1e6)
        finish=category_ranks(score.reshape(self.w,84),np.repeat(self.tier.reshape(self.w,42),2,axis=1)).reshape(self.n,2)
        awards=(finish<=10)&classified
        points=np.where(awards,POINT[np.minimum(finish,10)-1],0)
        best_lap=(pace+rnd[:,5:7]*50)
        fastest=category_ranks(np.where(classified,best_lap,-1e6).reshape(self.w,84),
                               np.repeat(self.tier.reshape(self.w,42),2,axis=1)).reshape(self.n,2)
        points+=(fastest==1)&classified
        self.points+=points
        self.team_wins+=((finish==1)&classified).sum(axis=1)
        self.stats["blocked_gps"]+=~ready_race.any(axis=1)
        self.stats["running_cars"]+=ready_race.sum(axis=1)
        prize=np.where(awards,ECON["race"][self.tier[:,None],np.minimum(finish,10)-1],0).sum(axis=1)
        self.book.credit("race_prize",self.money(prize) if self.cfg.indexed_public else prize)
        strength=points.sum(axis=1)*1000+np.where(classified,100-finish,0).sum(axis=1)
        self.last_race=category_ranks(strength.reshape(self.w,42),self.tier.reshape(self.w,42)).ravel()
        if self.cfg.sponsor:
            sponsor_gp_position=np.where(classified.any(axis=1),self.last_race,GRID[self.tier])
            gap=np.clip(sponsor_gp_position[:,None]-self.sp_target,0,6)
            self.sponsor_target_payout+=SP_GP[gap]*6
            # 0.60 divided by 24 gives weight 1/40 before performance factors.
            gp_due=ratio(self.sp_value,self.sponsor_target_payout,24_000)
            slice_paid=ratio(self.sp_value,25)
            net=np.maximum(0,gp_due-(self.sponsor_paid-slice_paid))
            self.book.credit("sponsor_gp",net.sum(axis=1))
            self.sponsor_paid+=net
        pole=(qualify==1)&ready_quali
        podium=np.where(classified,np.maximum(0,4-finish),0)
        wage=bankround(self.driver_salary*self.salary_inflation/1e6)
        self.book.obligation("driver_bonus",ratio(wage,pole.sum(axis=1)*10+podium.sum(axis=1)*10))
        self.reputation(np.where(((finish==1)&classified).any(axis=1),.5,
                                 np.where((podium>0).any(axis=1),.2,0)))
        self.event_status(day)

    def close(self,day):
        tier=self.tier.copy()
        strength=self.points.sum(axis=1)*10_000+self.team_wins*100-self.stats["blocked_gps"]
        self.position=category_ranks(strength.reshape(self.w,42),tier.reshape(self.w,42)).ravel()
        scored=self.points.sum(axis=1)>0
        champion=(self.position==1)&(scored if self.cfg.sporting_floor else True)
        effective_position=np.where(scored|~np.full(self.n,self.cfg.sporting_floor),self.position,GRID[tier])
        self.won+=champion
        constructed=ECON["last"][tier]+ratio(ECON["champion"][tier]-ECON["last"][tier],GRID[tier]-self.position,GRID[tier]-1)
        if self.cfg.sporting_floor:
            constructed=np.where(scored,constructed,0)
        self.book.credit("constructor",self.money(constructed) if self.cfg.indexed_public else constructed)
        if self.cfg.sponsor:
            final=ratio(self.sp_value,SP_END[np.clip(effective_position[:,None]-self.sp_target,-5,6)+5]*15,10_000)
            self.book.credit("sponsor_end",final.sum(axis=1))
        gap=effective_position-self.investor_target
        fines=-np.array(LAB["fines_lab"][5:])[np.clip(gap,0,6)]
        fines=np.where(gap>=self.cfg.fine_65_gap,65,fines)
        self.book.credit("investor_bonus",ratio(self.investor_value,np.clip(-gap*5,0,25)))
        self.book.obligation("investor_fine",ratio(self.investor_value,fines))
        self.reputation(np.where(self.investor_value>0,np.select([gap<0,gap==0],[4,2],default=-3),0))
        self.reputation(champion*5)
        driver_rank=category_ranks(self.points.reshape(self.w,84),np.repeat(tier.reshape(self.w,42),2,axis=1)).reshape(self.n,2)
        winner=(driver_rank==1).sum(axis=1)
        wage=bankround(self.driver_salary*self.salary_inflation/1e6)
        self.book.obligation("driver_bonus",wage*(winner*2+champion*2))
        self.event_status(day)
        access_award=np.select([self.position==1,self.position==2,self.position==3],[25,15,5],default=0)
        self.access+=np.where(scored|~np.full(self.n,self.cfg.sporting_floor),access_award,0).astype(np.int16)
        self.driver_age+=1
        self.driver_skill-=((self.driver_age>=33)*(1+(self.annual_random[:,18:20]*3).astype(int)))*.18
        self.driver_skill=np.clip(self.driver_skill,20,82)
        self.tech=np.clip(self.tech*.94,0,70)
        self.youth_age+=self.youth_total>0
        self.level[self.fac_ready<=day]=self.level_purchased[self.fac_ready<=day]
        self.transitions()
        self.event_status(day)
        return self.output(tier)

    def transitions(self):
        self.changed_category=np.zeros(self.n,dtype=bool)
        min_for_destination=MINLEVEL[np.minimum(self.tier+1,2)]
        current_req=self.liquid()-np.maximum(self.loan_drawn,self.state_debt())
        fitness=(self.position<=3)&(self.access>=50)&(self.tier<2)
        if self.cfg.sporting_floor:
            fitness &= self.points.sum(axis=1)>0
        thresholds=self.money(np.where(self.tier==0,5*M,15*M))
        valid_facility=(self.level[:,CORE]>=min_for_destination[:,None]).all(axis=1)
        valid_cash=(current_req>=thresholds)&(self.late_since<0)
        eligible=fitness&valid_facility&valid_cash
        self.stats["eligible"]+=eligible
        self.stats["blocked_facility"]+=fitness&~valid_facility
        self.stats["blocked_reserve"]+=fitness&~valid_cash
        start_tier=self.tier.copy()
        min_down=(self.late_since>=0)|(self.financial_drop)
        for i in range(self.w):
            start=i*42
            rows=np.arange(start,start+42)
            for tier in (1,0):
                upper=rows[(start_tier[rows]==tier+1)&~self.changed_category[rows]]
                lower=rows[(start_tier[rows]==tier)&eligible[rows]&~self.changed_category[rows]]
                if not len(lower) or not len(upper):
                    continue
                promote=lower[np.lexsort((self.team[lower],-self.points[lower].sum(axis=1),self.position[lower],-self.access[lower]))[0]]
                demote=upper[np.lexsort((self.team[upper],-self.position[upper],~min_down[upper]))[0]]
                self.tier[promote]+=1
                self.tier[demote]-=1
                self.changed_category[[promote,demote]]=True
                self.stats["promoted"][promote]+=1
                self.stats["demoted"][demote]+=1
                self.ever_both[promote,tier]=True
        for t in range(3):
            assert np.all((self.tier.reshape(self.w,42)==t).sum(axis=1)==GRID[t])
        changed=self.changed_category
        self.access[changed]=0
        self.tenure[changed]=0
        self.investor_years[changed]=0
        self.sp_years[changed]=0
        self.staff_skill[changed]*=.8
        self.tech[changed]*=.80
        self.reputation((self.stats["promoted"]-self.stats["demoted"])*5)
        sale_value=bankround((self.used_cost*USED*(self.condition+self.spares)/80).sum(axis=(1,2)))
        self.book.credit("part_sale",np.where(changed,sale_value,0))
        self.condition[changed]=0
        self.spares[changed]=0
        self.tyres[changed]=0
        self.financial_drop[changed]=False

    def output(self,tier):
        book=self.book
        incomes=sum(book.flows[key] for key in INCOME)
        expenses_in=sum(book.flows[key] for key in IN_CAP)
        expenses_out=sum(book.flows[key] for key in OUT_CAP)
        expenses=expenses_in+expenses_out
        debt=self.state_debt()
        principal_due=book.flows["loan_in"]+self.begin_debt-debt
        assert np.array_equal(principal_due,book.flows["principal_paid"])
        owed_nonprincipal=book.arrears-book.principal_arrears
        paid_expenses=book.paid-book.flows["principal_paid"]
        assert np.array_equal(book.cash,self.begin_cash+incomes+book.flows["loan_in"]-book.paid)
        open_nonprincipal=self.begin_arrears-self.begin_principal_arrears
        assert np.array_equal(paid_expenses,open_nonprincipal+expenses-owed_nonprincipal)
        assert np.array_equal(book.spent,expenses_in)
        assert np.all((book.spent<=book.cap)&(book.cash>=0)&(owed_nonprincipal>=0))
        assert np.all(self.material>=0)
        assert np.all(self.level[:,CORE]>=MINLEVEL[self.tier,None])
        assert np.array_equal(book.flows["academy_transfer_out"].reshape(self.w,42).sum(axis=1),
                              book.flows["academy_transfer_in"].reshape(self.w,42).sum(axis=1))
        part_assets=bankround((self.used_cost*(self.condition+self.spares)/80).sum(axis=(1,2)))
        assets=self.facility_value()+part_assets+self.material*ratio(self.base_material_unit,70)
        equity=book.cash+assets-debt-owed_nonprincipal
        return pd.DataFrame({
            "seed":np.repeat(self.seeds,42),"team":self.team,"player_proxy":self.player,
            "season":self.year,"tier":tier+1,"next_tier":self.tier+1,"starting_tier":self.initial_tier+1,
            "size":self.size,"policy":self.policy,"position":self.position,"wins":self.team_wins,
            "points":self.points.sum(axis=1),"championships":self.won,"tenure":self.tenure,
            "open_cash":self.begin_cash,"cash":book.cash,"real_cash":bankround(book.cash/self.index),
            "wealth":equity,"real_wealth":bankround(equity/self.index),"assets":assets,"debt":debt,
            "arrears":book.arrears,"nonprincipal_arrears":owed_nonprincipal,"paid":book.paid,
            "paid_expenses":paid_expenses,"income":incomes,"expense_in":expenses_in,"expense_out":expenses_out,
            "profit":incomes-expenses,"real_profit":bankround((incomes-expenses)/self.index),
            "cap":book.cap,"cap_pct":100*book.spent/book.cap,"cpi":self.index,"facilities":self.level.sum(axis=1),
            "core_min_level":self.level[:,CORE].min(axis=1),"tech":self.tech.round(3),"rep":self.rep.round(3),
            "investor_reducer_pct":self.applied_reducer,"logistics_company":self.log+1,"marketing_level":self.mark+1,
            "fuel_company":self.fuel+1,"tyre_stock":self.tyres.sum(axis=(1,2)),"material_stock":self.material,
            "part_spares":(self.spares>0).sum(axis=(1,2)),"access_points":self.access,"game_over_proxy":self.game_over,
            "reached_silver":self.ever_both[:,0],"reached_gold":self.ever_both[:,1],
            **self.stats,**book.flows})

    def simulate(self,years):
        for year in range(1,years+1):
            self.initialize_season(year)
            gp=0
            for month in range(12):
                date=(year-1)*365+int(np.r_[0,np.cumsum([31,28,31,30,31,30,31,31,30,31,30])][month])
                self.month(month,date,24-gp)
                count=EVENT_MONTH.count(month)
                for j in range(count):
                    self.gp(gp,month,date+5+8*j)
                    gp+=1
            yield self.close(year*365-1)

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("scenario",choices=SCENARIOS)
    parser.add_argument("--years",type=int,default=100)
    parser.add_argument("--runs",type=int,default=32)
    parser.add_argument("--first-seed",type=int,default=530001)
    parser.add_argument("--output",type=Path,required=True)
    args=parser.parse_args()
    args.output.parent.mkdir(parents=True,exist_ok=True)
    temp=args.output.with_suffix(".partial.gz")
    world=World(list(range(args.first_seed,args.first_seed+args.runs)),SCENARIOS[args.scenario])
    import gzip
    with temp.open("wb") as f, gzip.GzipFile(filename="",fileobj=f,mode="wb",mtime=0,compresslevel=3) as zipped:
        for year,data in enumerate(world.simulate(args.years),1):
            data.to_csv(zipped,index=False,header=year==1)
            if year%10==0:
                print(f"{args.scenario}: {year} temporadas, {args.runs} sementes",flush=True)
    temp.replace(args.output)

if __name__=="__main__":
    main()
