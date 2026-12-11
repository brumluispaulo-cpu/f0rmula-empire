"""SIM-ECO-003 · FEM-CCD — motor experimental (não normativo).

O simulador original `../sim_eco_001/simulate.py` (commit 1a751dfc, SHA-256 fixado) é lido e
nunca editado. Este módulo compila uma cópia em memória com substituições textuais exatas
(cada trecho deve ocorrer uma única vez) e acrescenta uma subclasse com a gestão individual de
pessoas. Cenários:

  C0  controle indexado do PR #93 (`receita_indexada`, sem nenhuma substituição)
  S1  correções estruturais (H-CCD-01..14 em HIPOTESES-CCD.md), economia de C0
  S2  S1 + despesas, TV e patrocínio da seção 6 (mesmas tabelas da estratégia F)
  S3  S2 + capital inicial único (20/25/30% do teto por porte)
  S4  S3 + investidores progressivos (redução de referência 20/30/40%)
"""
from pathlib import Path
import argparse
import gzip
import hashlib
import os
import sys

import numpy as np

HERE = Path(__file__).resolve().parent
ORIGINAL = Path(os.environ.get("SIM_ECO_ORIGINAL", HERE.parent / "sim_eco_001")).resolve()
ORIGINAL_SHA256 = {"simulate.py": "0b17b9d9a0943c7f60e6e9e71b55215b1bf6d01a548d2bd1d869b7747ef6ddd5",
                   "lab_data.json": "eef613aa5e2ebbcf33fbf0f4ba8b66fda2c0efcd897eba63a4631ed7a74d4375"}

# ---------------------------------------------------------------- seção 6 (tabelas candidatas)
S2_MARK = np.array([[500, 750, 1000, 1250, 1500],          # % do teto ×100 por 24 GPs
                    [750, 1125, 1500, 1875, 2250],
                    [1000, 1500, 2000, 2500, 3000]])
S2_LOGISTICS = np.array([[3000, 3750, 4500, 5250, 6000],
                         [4000, 4875, 5750, 6625, 7500],
                         [4500, 5500, 6500, 7500, 8500]])
S2_FUEL = np.array([[10000, 15000, 20000, 25000, 30000],
                    [12500, 19375, 26250, 33125, 40000],
                    [15000, 22500, 30000, 40000, 50000]])
S2_TV = np.array([350_000_000, 810_000_000, 1_600_000_000])
S2_SIGN = np.array([45, 35, 25])
S2_PERFORMANCE = np.array([40, 50, 60])
CAPITAL_PCT = np.array([20, 25, 30])                        # seção 7, por porte 0/1/2
S4_CUT = np.array([80, 70, 60])                             # seção 8: 100 − redução 20/30/40%
BASE_CUT = np.array([60, 60, 60])

ECON_REPLACEMENTS = (
    ("bankround(self.book.cap*LOGISTICS[self.log]/24000)",
     "ratio(self.book.cap,X_LOGISTICS[self.tier,self.log],2_400_000)"),
    ("bankround(self.book.cap*FUEL[self.fuel]/24000)",
     "ratio(self.book.cap,X_FUEL[self.tier,self.fuel],24_000_000)"),
    ("bankround(self.book.cap*MARK[self.mark]/2400)",
     "ratio(self.book.cap,X_MARK[self.tier,self.mark],240_000)"),
    ("split = ratio(self.sp_value,25)", "split = ratio(self.sp_value,X_SIGN[self.tier,None])"),
    ("(ratio(self.sp_value,25) if self.cfg.sponsor", "(ratio(self.sp_value,X_SIGN[self.tier,None]) if self.cfg.sponsor"),
    ("self.sponsor_target_payout+=SP_GP[gap]*6",
     "self.sponsor_target_payout+=SP_GP[gap]*X_PERFORMANCE[self.tier,None]"),
    ("gp_due=ratio(self.sp_value,self.sponsor_target_payout,24_000)",
     "gp_due=ratio(self.sp_value,self.sponsor_target_payout,240_000)"),
    ("slice_paid=ratio(self.sp_value,25)", "slice_paid=ratio(self.sp_value,X_SIGN[self.tier,None])"),
)
STRUCTURAL_REPLACEMENTS = (
    # H-CCD-01: fadiga 0–100 com recuperação entre eventos (GDD §4/§8); mesma coluna aleatória.
    ("self.driver_fatigue=np.maximum(0,self.driver_fatigue-4)+ready_race*(3+rnd[:,5:7]*5)",
     "self.driver_fatigue=np.minimum(100,ready_race*(3+rnd[:,5:7]*5))"),
    ("-self.driver_fatigue*.09", "-fatigue_penalty(self.driver_fatigue)"),
    # H-CCD-06: treino de mecânicos limitado por idade e potencial individuais.
    ("self.mechanics=np.minimum(100,self.mechanics+(trained*desired_sessions*(.50+.50*rnd[:,10]))[:,None]*.13)",
     "self.crew_training(trained*desired_sessions*(.50+.50*rnd[:,10])*.13)"),
    # H-CCD-04/05: envelhecimento, evolução e declínio individuais.
    ("""        self.driver_age+=1
        self.driver_skill-=((self.driver_age>=33)*(1+(self.annual_random[:,18:20]*3).astype(int)))*.18
        self.driver_skill=np.clip(self.driver_skill,20,82)
""", "        self.people_close()\n"),
    # GDD §1: engenheiros ×0,8 nas transições, aplicado às pessoas e não a um agregado.
    ("self.staff_skill[changed]*=.8", "self.skill[\"eng\"][changed]*=.8"),
    # Contagem de projetos para a evolução por trabalho dos engenheiros (H-CCD-05).
    ("self.tech+=tested*.35*self.cfg.return_on_development",
     "self.tech+=tested*.35*self.cfg.return_on_development\n        self.projects_done+=did"),
)
INVESTOR_REPLACEMENT = ("capital = ratio(capital,60)", "capital = ratio(capital,X_CUT[self.tier])")

FATIGUE_X = np.array([0, 20, 40, 60, 80, 100])
FATIGUE_PCT = np.array([0, 0, .5, 1.5, 3, 5])               # GDD §8, "até" → interpolação linear
PACE_REFERENCE = 100.                                       # H-CCD-01: pontos de ritmo por 100%

# Faixas e regras de pessoas (H-CCD-02..07)
AGE_GAIN = ((20, 6), (25, 4), (30, 3), (35, 2), (200, 1))  # GDD §4, ganho anual máximo
DRIVER_BANDS = np.array([40, 52, 64, 76])                   # H-CCD-03: habilidade → faixa 0..4
ROLES = ("driver", "eng", "crew")
SEATS = {"driver": 2, "eng": 4, "crew": 4}
POOL = 96
NEW_PER_YEAR = {"driver": 8, "eng": 12, "crew": 12}
CHANNEL = {"init": 70, "market": 71, "evolve": 72, "retire": 73, "new": 74, "academy": 75}


def age_cap(age):
    out = np.ones_like(age, dtype=float)
    for limit, cap in reversed(AGE_GAIN):
        out = np.where(age <= limit, cap, out)
    return out


def fatigue_penalty(fatigue):
    return np.interp(fatigue, FATIGUE_X, FATIGUE_PCT) / 100 * PACE_REFERENCE


def driver_band(skill):
    return np.searchsorted(DRIVER_BANDS, skill, side="right")


def check_original():
    for name, expected in ORIGINAL_SHA256.items():
        digest = hashlib.sha256((ORIGINAL / name).read_bytes()).hexdigest()
        if digest != expected:
            raise ValueError(f"{name}: SHA-256 inesperado {digest}")


def compile_engine(name, structural=False, econ=False, progressive=False):
    """Compila uma cópia isolada do simulador original com as substituições pedidas."""
    check_original()
    source = (ORIGINAL / "simulate.py").read_text(encoding="utf-8")
    replacements = list(STRUCTURAL_REPLACEMENTS if structural else ())
    replacements += list(ECON_REPLACEMENTS if econ else ())
    replacements.append(INVESTOR_REPLACEMENT)
    for old, new in replacements:
        if source.count(old) != 1:
            raise ValueError(f"trecho ausente ou ambíguo: {old[:60]}")
        source = source.replace(old, new)
    namespace = {"__name__": name, "__file__": str(ORIGINAL / "simulate.py")}
    namespace.update(fatigue_penalty=fatigue_penalty, X_MARK=S2_MARK, X_LOGISTICS=S2_LOGISTICS,
                     X_FUEL=S2_FUEL, X_SIGN=S2_SIGN, X_PERFORMANCE=S2_PERFORMANCE,
                     X_CUT=S4_CUT if progressive else BASE_CUT)
    exec(compile(source, str(ORIGINAL / "simulate.py"), "exec"), namespace)
    if econ:
        namespace["ECON"]["tv"] = S2_TV.copy()
    return namespace


class Pool:
    """Profissionais livres de um papel, por mundo: arrays (w, POOL)."""

    def __init__(self, w):
        self.id = np.full((w, POOL), -1, dtype=np.int64)
        self.age = np.zeros((w, POOL), dtype=np.int16)
        self.skill = np.zeros((w, POOL))
        self.pot = np.zeros((w, POOL))

    def free_slots(self, world):
        return np.flatnonzero(self.id[world] < 0)

    def add(self, world, pid, age, skill, pot):
        slots = self.free_slots(world)
        if not len(slots):                              # descarta o pior para abrir vaga
            worst = int(np.argmin(np.where(self.id[world] >= 0, self.skill[world], 1e9)))
            self.retire_slot(world, worst)
            slots = np.array([worst])
        s = slots[0]
        self.id[world, s], self.age[world, s] = pid, age
        self.skill[world, s], self.pot[world, s] = skill, pot

    def retire_slot(self, world, slot):
        self.id[world, slot] = -1


def make_world_class(ns, structural, capital):
    Base = ns["World"]
    if not structural and not capital:
        return Base

    class World(Base):
        def __init__(self, seeds, cfg):
            super().__init__(seeds, cfg)
            self.capital_applied = np.zeros(self.n, dtype=np.int64)
            self.first_marker_season = np.zeros(self.n, dtype=np.int16)
            self.first_marker_tier = np.zeros(self.n, dtype=np.int8)
            if structural:
                self._init_people()

        # ------------------------------------------------ capital inicial (seção 7)
        def initialize_season(self, year):
            if capital and year == 1:
                index = (1 + self.cfg.inflation) ** (year - 1)
                cap = ns["bankround"](ns["CAP"][self.tier] * index)
                amount = ns["ratio"](cap, CAPITAL_PCT[self.size])
                self.book.cash += amount           # caixa e patrimônio de abertura, não receita
                self.capital_applied += amount
            if structural:
                self.projects_done = np.zeros(self.n, dtype=np.int64)
                self.year_gain = {r: np.zeros((self.n, SEATS[r])) for r in ROLES}
            super().initialize_season(year)

        def event_status(self, day):
            super().event_status(day)
            new = (self.game_over | self.financial_drop) & (self.first_marker_season == 0)
            self.first_marker_season[new] = getattr(self, "year", 0)
            self.first_marker_tier[new] = self.tier[new] + 1

        # ------------------------------------------------ pessoas individuais
        def _rand(self, year, key, dims):
            return self.rng.year(year, CHANNEL[key], dims)

        def _init_people(self):
            w, n = self.w, self.n
            r = self._rand(0, "init", (42, 16)).reshape(n, 16)
            self.next_id = np.zeros(w, dtype=np.int64)
            self.pid, self.age, self.skill, self.pot = {}, {}, {}, {}
            self.years, self.pct = {}, {}
            # pilotos: idade e habilidade iniciais idênticas ao original (pareamento com C0)
            self.skill["driver"] = self.driver_skill
            self.age["driver"] = self.driver_age.astype(np.int16)
            self.pot["driver"] = np.minimum(100, self.driver_skill + 4 + 26 * r[:, 0:2])
            # engenheiros-chave: média inicial = staff_skill original
            spread = (r[:, 2:6] - r[:, 2:6].mean(axis=1, keepdims=True)) * 12
            self.skill["eng"] = np.clip(self._staff0[:, None] + spread, 0, 100)
            self.age["eng"] = (28 + 26 * r[:, 6:10]).astype(np.int16)
            self.pot["eng"] = np.minimum(100, self.skill["eng"] + 4 + 26 * r[:, 10:14])
            # chefes de mecânica: os quatro atributos originais viram quatro pessoas
            rc = self._rand(1, "init", (42, 8)).reshape(n, 8)
            self.skill["crew"] = np.array(self._mech0, dtype=float)
            self.age["crew"] = (24 + 26 * rc[:, :4]).astype(np.int16)
            self.pot["crew"] = np.minimum(100, self.skill["crew"] + 4 + 26 * rc[:, 4:])
            for role in ROLES:
                k = SEATS[role]
                self.pid[role] = np.zeros((n, k), dtype=np.int64)
                self.years[role] = np.zeros((n, k), dtype=np.int16)
                self.pct[role] = np.full((n, k), 100.)
            for world in range(w):
                for role in ROLES:
                    rows = slice(world * 42, world * 42 + 42)
                    count = 42 * SEATS[role]
                    self.pid[role][rows] = (self.next_id[world] + np.arange(count)).reshape(42, -1)
                    self.next_id[world] += count
            self.pool = {role: Pool(w) for role in ROLES}
            for role in ROLES:
                self._new_free_agents(0, role, 24)
            self.stats_people = {k: np.zeros(n, dtype=np.int64) for k in (
                "hires_driver", "hires_eng", "hires_crew", "released", "retired_driver",
                "retired_staff", "poached", "academy_signed", "vacancy_fills")}

        @property
        def staff_skill(self):
            return self.skill["eng"].mean(axis=1) if hasattr(self, "skill") else self._staff0

        @staff_skill.setter
        def staff_skill(self, value):
            self._staff0 = value

        @property
        def mechanics(self):
            return self.skill["crew"] if hasattr(self, "skill") else self._mech0

        @mechanics.setter
        def mechanics(self, value):
            self._mech0 = value

        def _new_free_agents(self, year, role, count):
            r = self._rand(year * 10 + ROLES.index(role), "new", (count, 3))
            for world in range(self.w):
                d = r[world]
                if role == "driver":
                    age, skill = 18 + (d[:, 0] * 5).astype(int), 30 + 22 * d[:, 1]
                elif role == "eng":
                    age, skill = 24 + (d[:, 0] * 8).astype(int), 22 + 25 * d[:, 1]
                else:
                    age, skill = 22 + (d[:, 0] * 8).astype(int), 32 + 25 * d[:, 1]
                pot = np.minimum(100, skill + 8 + 45 * d[:, 2])
                for i in range(count):
                    self.pool[role].add(world, self.next_id[world], age[i], skill[i], pot[i])
                    self.next_id[world] += 1

        def _wage_monthly(self, role, skill, band_team):
            if role == "driver":
                return ns["PILOT"][driver_band(skill)].astype(float)
            col = 5 if role == "eng" else 1
            return ns["WAGES"][col, band_team].astype(float)

        def _sync_driver_salary(self):
            nominal = ns["PILOT"][driver_band(self.skill["driver"])] * self.pct["driver"] / 100
            self.driver_salary = np.rint(nominal.mean(axis=1)).astype(np.int64)

        def wages(self, reference=False):
            result = super().wages(reference)
            if structural and not reference:
                result[0] = ns["bankround"](result[0] * self.pct["eng"].mean(axis=1) / 100)
                result[1] = ns["bankround"](result[1] * self.pct["crew"].mean(axis=1) / 100)
            return result

        # ------------------------------------------------ mercado (substitui recruit)
        def recruit(self, month, rnd, reserve, cap_reserve):
            if not structural:
                return super().recruit(month, rnd, reserve, cap_reserve)
            bankround, ratio = ns["bankround"], ns["ratio"]
            policies = ns["AI_POLICIES"]
            if month == 0:
                renew = self.staff_years == 0
                self.salary_band = np.where(renew, np.where(self.late_since >= 0, 0,
                                            np.choose(self.policy, [0, 1, 2, 3])), self.salary_band)
                self.salary_inflation = np.where(renew, bankround(np.full(self.n, self.index * 1_000_000)),
                                                 self.salary_inflation)
                self.staff_years = np.where(renew, np.array([p["years"] for p in policies])[self.policy],
                                            self.staff_years)
                self._renew_contracts()
                self._retire(rnd)
                for role in ROLES:
                    self._new_free_agents(self.year, role, NEW_PER_YEAR[role])
                self._fill_vacancies(month)
                self._sync_driver_salary()
            if month not in (0, 3, 6, 9):
                return
            salary_pct = np.array([p["salary_pct"] for p in policies])[self.policy]
            interested = (self.late_since < 0) & (self.book.cash > reserve) & (rnd[:, 2] < .36)
            role_of = np.array([0, 0, 1, 1, 2, 2])[(rnd[:, 0] * 6).astype(int)]
            mr = self._rand(self.year * 12 + month, "market", (42, 4)).reshape(self.n, 4)
            optional_hire = self.money(np.full(self.n, 350_000))
            for ridx, role in enumerate(ROLES):
                self._auction(role, interested & (role_of == ridx), salary_pct, mr, month,
                              reserve, cap_reserve, optional_hire)
            outgoing = (self.youth_age >= 24) & (self.youth_total > 0)
            self.academy_market(outgoing, reserve, rnd)
            self.youth_age[outgoing] = 16
            self.youth_total[outgoing] = 0
            if month == 6:
                self.staff_market(rnd, reserve, cap_reserve)
            self._sync_driver_salary()

        def _remaining_months(self, role, rows, seats, month):
            return np.maximum(0, 12 * self.years[role][rows, seats].astype(int) - month)

        def _rescission(self, role, rows, seats, month):
            """GDD §3/§4: 25% dos salários restantes do contrato do profissional dispensado."""
            monthly = self._wage_monthly(role, self.skill[role][rows, seats], self.salary_band[rows])
            monthly = monthly * self.pct[role][rows, seats] / 100 * self.salary_inflation[rows] / 1e6
            return ns["ratio"](ns["bankround"](monthly * self._remaining_months(role, rows, seats, month)), 25)

        def _auction(self, role, interested, salary_pct, mr, month, reserve, cap_reserve, fee):
            key = {"driver": "other_hiring", "eng": "sport_hiring", "crew": "sport_hiring"}[role]
            release = {"driver": "driver_release", "eng": "sport_release", "crew": "other_release"}[role]
            pool = self.pool[role]
            for world in range(self.w):
                rows = np.arange(world * 42, world * 42 + 42)
                teams = rows[interested[rows]]
                if not len(teams):
                    continue
                free = pool.free_slots(world)
                cand = np.flatnonzero(pool.id[world] >= 0)
                cand = cand[np.argsort(-pool.skill[world, cand], kind="stable")][:16]
                taken = set()
                for c in cand:
                    if not len(teams):
                        break
                    skill = pool.skill[world, c]
                    worst = np.argmin(self.skill[role][teams], axis=1)
                    gain = skill - self.skill[role][teams, worst]
                    resc = self._rescission(role, teams, worst, month)
                    wage_new = self._wage_monthly(role, np.full(len(teams), skill), self.salary_band[teams])
                    wage_new = wage_new * salary_pct[teams] / 100 * self.salary_inflation[teams] / 1e6
                    cost = fee[teams] + resc
                    ok = (gain >= 3) & (self.book.cash[teams] - self.book.arrears[teams] - reserve[teams] >= cost)
                    if role != "driver":   # dentro do teto: taxa, rescisão e folha restante do ano
                        headroom = self.book.cap[teams] - self.book.spent[teams] - cap_reserve[teams]
                        ok &= headroom >= cost + wage_new * (12 - month)
                    if not ok.any():
                        continue
                    bidders = teams[ok]
                    # GDD §3: escolha por salário, duração e reputação (forma do escore original)
                    utility = (salary_pct[bidders] + 6 * self.staff_years[bidders] + .2 * self.rep[bidders]
                               + 10 * mr[bidders, ROLES.index(role)])
                    pick = int(np.argmax(utility))
                    team = bidders[pick]
                    seat = int(worst[ok][pick])
                    one = np.array([team])
                    self._charge(key, team, int(fee[team]))
                    self._charge(release, team, int(self._rescission(role, one, np.array([seat]), month)[0]))
                    # o dispensado volta ao mercado com a mesma identidade, idade e atributos
                    pool.add(world, self.pid[role][team, seat], self.age[role][team, seat],
                             self.skill[role][team, seat], self.pot[role][team, seat])
                    self._seat(role, team, seat, pool, world, c, salary_pct[team])
                    self.stats_people["hires_" + role][team] += 1
                    self.stats_people["released"][team] += 1
                    self.stats["staff_hired"][team] += 1
                    teams = teams[teams != team]

        def _charge(self, key, team, amount):
            """Despesa opcional de uma única equipe, pelo livro-caixa original (vetor completo)."""
            vector = np.zeros(self.n, dtype=np.int64)
            vector[team] = amount
            zero = np.zeros(self.n, dtype=np.int64)
            allowed = self.book.optional(key, vector, zero, zero)
            assert amount == 0 or allowed[team], (key, team, amount)

        def _seat(self, role, team, seat, pool, world, slot, pct):
            self.pid[role][team, seat] = pool.id[world, slot]
            self.age[role][team, seat] = pool.age[world, slot]
            self.skill[role][team, seat] = pool.skill[world, slot]
            self.pot[role][team, seat] = pool.pot[world, slot]
            self.years[role][team, seat] = max(1, int(self.staff_years[team]))
            self.pct[role][team, seat] = pct
            if role == "driver":
                self.driver_fatigue[team, seat] = 0
            pool.retire_slot(world, slot)

        def _renew_contracts(self):
            for role in ROLES:
                self.years[role] = np.maximum(0, self.years[role] - 1)
                expired = self.years[role] == 0
                # Hipótese H-CCD-03: renovação na referência (100%) e prazo da política
                self.pct[role] = np.where(expired, 100., self.pct[role])
                self.years[role] = np.where(expired, np.maximum(1, self.staff_years)[:, None], self.years[role])

        def _retire(self, rnd):
            rr = self._rand(self.year, "retire", (42, 10)).reshape(self.n, 10)
            for ridx, role in enumerate(ROLES):
                pr = self._rand(self.year * 10 + ridx, "retire", (POOL,))
                age = self.age[role].astype(float)
                if role == "driver":           # hipótese original preservada (≥35, +11 p.p./ano)
                    p = np.clip((age - 34) * .11, 0, .85)
                    draw = rr[:, 0:2]
                else:                          # H-CCD-04: profissionais ≥62, +20 p.p./ano
                    p = np.clip((age - 61) * .2, 0, .9)
                    draw = rr[:, 2:6] if role == "eng" else rr[:, 6:10]
                out = draw < p
                self.pid[role][out] = -1
                key = "retired_driver" if role == "driver" else "retired_staff"
                self.stats_people[key] += out.sum(axis=1)
                for world in range(self.w):    # livres também se aposentam
                    pool = self.pool[role]
                    a = pool.age[world].astype(float)
                    q = np.clip((a - 34) * .11, 0, .85) if role == "driver" else np.clip((a - 61) * .2, 0, .9)
                    gone = (pool.id[world] >= 0) & (pr[world] < q)
                    pool.id[world, gone] = -1

        def _fill_vacancies(self, month):
            """Vaga aberta por aposentadoria é preenchida pelo melhor livre disponível (mesma regra para todos)."""
            for role in ROLES:
                pool = self.pool[role]
                for world in range(self.w):
                    rows = np.arange(world * 42, world * 42 + 42)
                    seats = np.argwhere(self.pid[role][rows] < 0)
                    order = np.lexsort((rows[seats[:, 0]], -self.rep[rows[seats[:, 0]]])) if len(seats) else []
                    for k in order:
                        t, s = rows[seats[k, 0]], seats[k, 1]
                        cand = np.flatnonzero(pool.id[world] >= 0)
                        if not len(cand):
                            self._new_free_agents_world(world, role)
                            cand = np.flatnonzero(pool.id[world] >= 0)
                        best = cand[np.argmax(pool.skill[world, cand])]
                        self._seat(role, t, s, pool, world, best, 100.)
                        self.stats_people["vacancy_fills"][t] += 1

        def _new_free_agents_world(self, world, role):
            pool = self.pool[role]
            age = {"driver": 19, "eng": 25, "crew": 23}[role]
            skill = {"driver": 30., "eng": 22., "crew": 32.}[role]
            pool.add(world, self.next_id[world], age, skill, skill + 20)
            self.next_id[world] += 1

        def staff_market(self, rnd, reserve, cap_reserve):
            """Transferência entre empregadores: a pessoa muda de equipe, com multa paga à anterior."""
            if not structural:
                return super().staff_market(rnd, reserve, cap_reserve)
            ratio, bankround = ns["ratio"], ns["bankround"]
            months_left = np.maximum(0, 12 * self.staff_years - 6)
            fees = ratio(bankround(ns["WAGES"][5, self.salary_band] * self.salary_inflation / 1e6) * months_left, 25)
            for start in range(0, self.n, 42):
                rows = np.arange(start, start + 42)
                best = self.skill["eng"][rows].max(axis=1)
                sellers = rows[(rnd[rows, 7] < .10) & (best > 35) & (fees[rows] > 0)]
                if not len(sellers):
                    continue
                seller = sellers[np.argmax(best[sellers - start])]
                fee = fees[seller]
                s_seat = int(np.argmax(self.skill["eng"][seller]))
                gain_ok = self.skill["eng"][seller, s_seat] - self.skill["eng"][rows].min(axis=1) >= 3
                interested = (rows != seller) & (self.late_since[rows] < 0) & (rnd[rows, 8] < .14) & gain_ok
                interested &= self.book.cash[rows] - self.book.arrears[rows] - reserve[rows] >= fee
                interested &= self.book.cap[rows] - self.book.spent[rows] - cap_reserve[rows] >= fee
                bidders = rows[interested]
                if not len(bidders):
                    continue
                buyer = bidders[np.argmax(rnd[bidders, 9] + self.rep[bidders] / 100)]
                b_seat = int(np.argmin(self.skill["eng"][buyer]))
                self.book.cash[buyer] -= fee
                self.book.paid[buyer] += fee
                self.book.spent[buyer] += fee
                self.book.flows["sport_hiring"][buyer] += fee
                self.book.flows["staff_transfer_in"][seller] += fee
                self.book.cash[seller] += fee
                world = start // 42
                pool = self.pool["eng"]
                pool.add(world, self.pid["eng"][buyer, b_seat], self.age["eng"][buyer, b_seat],
                         self.skill["eng"][buyer, b_seat], self.pot["eng"][buyer, b_seat])
                for attr in ("pid", "age", "skill", "pot", "pct"):
                    getattr(self, attr)["eng"][buyer, b_seat] = getattr(self, attr)["eng"][seller, s_seat]
                self.years["eng"][buyer, b_seat] = max(1, int(self.staff_years[buyer]))
                self.pid["eng"][seller, s_seat] = -1
                self.stats_people["poached"][buyer] += 1
                self.stats_people["released"][buyer] += 1
                # a vendedora repõe a vaga imediatamente pelo mercado livre
                cand = np.flatnonzero(pool.id[world] >= 0)
                bestfree = cand[np.argmax(pool.skill[world, cand])]
                self._seat("eng", seller, s_seat, pool, world, bestfree, 100.)
                self.stats_people["vacancy_fills"][seller] += 1

        def academy_market(self, outgoing, reserve, rnd):
            """O formado é uma pessoa nova; a compradora paga 150% e ganha preferência de contratação."""
            if not structural:
                return super().academy_market(outgoing, reserve, rnd)
            ra = self._rand(self.year, "academy", (42, 3)).reshape(self.n, 3)
            for world in range(self.w):
                start = world * 42
                seller_ids = np.flatnonzero(outgoing[start:start + 42]) + start
                if not len(seller_ids):
                    continue
                order = np.argsort(-rnd[start:start + 42, 1]) + start
                chosen = set()
                for seller in seller_ids:
                    price = int(ns["ratio"](self.youth_total[seller], 150))
                    skill = 34 + 16 * ra[seller, 0]
                    pot = min(100., skill + 15 + 40 * ra[seller, 1])
                    pid = self.next_id[world]
                    self.next_id[world] += 1
                    buyer = next((b for b in order if b != seller and b not in chosen and self.late_since[b] < 0
                                  and self.book.cash[b] - self.book.arrears[b] - reserve[b] >= price), None)
                    pool = self.pool["driver"]
                    pool.add(world, pid, 24, skill, pot)
                    if buyer is None:
                        continue
                    self.book.cash[buyer] -= price
                    self.book.paid[buyer] += price
                    self.book.flows["academy_transfer_out"][buyer] += price
                    self.book.cash[seller] += price
                    self.book.flows["academy_transfer_in"][seller] += price
                    chosen.add(buyer)
                    seat = int(np.argmin(self.skill["driver"][buyer]))
                    if skill - self.skill["driver"][buyer, seat] >= 3:
                        slot = int(np.flatnonzero(pool.id[world] == pid)[0])
                        pool.add(world, self.pid["driver"][buyer, seat], self.age["driver"][buyer, seat],
                                 self.skill["driver"][buyer, seat], self.pot["driver"][buyer, seat])
                        self._seat("driver", buyer, seat, pool, world, slot, 100.)
                        self.stats_people["academy_signed"][buyer] += 1

        # ------------------------------------------------ evolução, envelhecimento
        def crew_training(self, gain):
            room = np.maximum(0, age_cap(self.age["crew"]) - self.year_gain["crew"])
            delta = np.minimum(np.minimum(gain[:, None], room), np.maximum(0, self.pot["crew"] - self.skill["crew"]))
            self.skill["crew"] = self.skill["crew"] + delta
            self.year_gain["crew"] += delta

        def people_close(self):
            re = self._rand(self.year, "evolve", (42, 16)).reshape(self.n, 16)
            raced = np.clip(self.stats["running_cars"] / 48, 0, 1)
            work = {"driver": raced[:, None] * (.5 + .5 * re[:, 0:2]),
                    "eng": np.minimum(1, self.projects_done / 6)[:, None] * (.5 + .5 * re[:, 2:6])}
            for role in ("driver", "eng"):
                room = np.maximum(0, self.pot[role] - self.skill[role])
                self.skill[role] = self.skill[role] + np.minimum(room, age_cap(self.age[role]) * work[role])
            # declínio físico: pilotos 1–3/ano a partir de 33 (GDD §4); demais ≥58, 1–2/ano (H-CCD-04)
            self.skill["driver"] -= (self.age["driver"] >= 33) * (1 + (re[:, 6:8] * 3).astype(int))
            self.skill["eng"] -= (self.age["eng"] >= 58) * (1 + (re[:, 8:12] * 2).astype(int))
            self.skill["crew"] -= (self.age["crew"] >= 58) * (1 + (re[:, 12:16] * 2).astype(int))
            for role in ROLES:
                self.skill[role] = np.clip(self.skill[role], 0, 100)
                self.age[role] += 1
                pool = self.pool[role]
                active = pool.id >= 0
                pool.age[active] += 1
                if role == "driver":
                    pool.skill = np.where(active & (pool.age >= 33), pool.skill - 2, pool.skill)
                pool.skill = np.clip(pool.skill, 0, 100)
            self.driver_skill = self.skill["driver"]
            self.driver_age = self.age["driver"]

        def output(self, tier):
            frame = super().output(tier)
            frame["opening_capital"] = self.capital_applied
            frame["first_marker_season"] = self.first_marker_season
            frame["first_marker_tier"] = self.first_marker_tier
            frame["projects"] = getattr(self, "projects_done", np.zeros(self.n, dtype=np.int64))
            if structural:
                self.check_people()
                for s in range(2):
                    frame[f"driver_skill_{s}"] = self.skill["driver"][:, s].round(3)
                    frame[f"driver_age_{s}"] = self.age["driver"][:, s]
                    frame[f"driver_pot_{s}"] = self.pot["driver"][:, s].round(3)
                    frame[f"driver_id_{s}"] = self.pid["driver"][:, s]
                frame["driver_salary_base"] = self.driver_salary
                for role in ("eng", "crew"):
                    frame[f"{role}_skill_mean"] = self.skill[role].mean(axis=1).round(3)
                    frame[f"{role}_skill_max"] = self.skill[role].max(axis=1).round(3)
                    frame[f"{role}_age_mean"] = self.age[role].mean(axis=1).round(3)
                    frame[f"{role}_pct_mean"] = self.pct[role].mean(axis=1).round(3)
                frame["driver_pct_mean"] = self.pct["driver"].mean(axis=1).round(3)
                for key, value in self.stats_people.items():
                    frame[key] = value
                    value[:] = 0
            return frame

        def check_people(self):
            """Integridade: identidades únicas por mundo, atributos 0–100 e ≤ potencial+ε, sem vagas."""
            for role in ROLES:
                assert np.all(self.pid[role] >= 0), role
                sk = self.skill[role]
                assert np.all((sk >= 0) & (sk <= 100)), role
                assert np.all(sk <= self.pot[role] + 1e-9), role
                for world in range(self.w):
                    employed = self.pid[role][world * 42:(world + 1) * 42].ravel()
                    free = self.pool[role].id[world]
                    free = free[free >= 0]
                    allids = np.concatenate((employed, free))
                    assert len(np.unique(allids)) == len(allids), f"identidade duplicada {role} {world}"

    return World


SCENARIOS = {
    "S1": dict(structural=True, econ=False, capital=False, progressive=False),
    "S2": dict(structural=True, econ=True, capital=False, progressive=False),
    "S3": dict(structural=True, econ=True, capital=True, progressive=False),
    "S4": dict(structural=True, econ=True, capital=True, progressive=True),
    "C0": dict(structural=False, econ=False, capital=False, progressive=False),
}


def build(scenario):
    opts = SCENARIOS[scenario]
    ns = compile_engine(f"ccd_{scenario.lower()}", opts["structural"], opts["econ"], opts["progressive"])
    World = make_world_class(ns, opts["structural"], opts["capital"])
    return ns, World, ns["SCENARIOS"]["receita_indexada"]


def run(scenario, seeds, years):
    ns, World, cfg = build(scenario)
    return World(list(seeds), cfg).simulate(years)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("scenario", choices=SCENARIOS)
    parser.add_argument("--years", type=int, default=100)
    parser.add_argument("--runs", type=int, default=128)
    parser.add_argument("--first-seed", type=int, default=530001)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    temp = args.output.with_suffix(".partial.gz")
    seeds = range(args.first_seed, args.first_seed + args.runs)
    with temp.open("wb") as f, gzip.GzipFile(filename="", fileobj=f, mode="wb", mtime=0, compresslevel=3) as z:
        for year, frame in enumerate(run(args.scenario, seeds, args.years), 1):
            frame.to_csv(z, index=False, header=year == 1)
            if year % 10 == 0:
                print(f"{args.scenario}: {year} temporadas, {args.runs} sementes", flush=True)
    temp.replace(args.output)


if __name__ == "__main__":
    main()
