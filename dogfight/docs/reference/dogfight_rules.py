"""
Dogfight Rules - Executable Specification (reference implementation)
=====================================================================
This file is the SINGLE SOURCE OF TRUTH for scoring, handicap, quota and payout
math. The production C# domain library MUST reproduce every result produced here.
`python dogfight_rules.py` regenerates golden test vectors (golden_vectors.json)
that the .NET unit tests load and assert against.

Do not "optimize" these rules. Change them only via an approved ADR.
"""
from decimal import Decimal, ROUND_DOWN, ROUND_HALF_UP
import json, math

# ---------- BR-01: Points per hole (gross score vs. par) ----------
POINTS_BY_DIFF = {1: 1, 0: 2, -1: 4, -2: 8, -3: 16}   # bogey..albatross
HOLE_IN_ONE_POINTS = 32

def hole_points(strokes: int, par: int) -> int:
    if strokes < 1:
        raise ValueError("strokes must be >= 1")
    if par not in (3, 4, 5, 6):
        raise ValueError("par must be 3-6")
    if strokes == 1:
        return HOLE_IN_ONE_POINTS            # BR-01a: HIO always 32 (overrides eagle/albatross)
    diff = strokes - par
    if diff >= 2:
        return 0                              # BR-01b: double bogey or worse = 0
    if diff <= -3:
        return 16                             # BR-01c: albatross or better (non-HIO) capped at 16
    return POINTS_BY_DIFF[diff]

# ---------- BR-02: Course handicap (World Handicap System) ----------
def course_handicap(handicap_index: float, slope: int, course_rating: float, par: int) -> int:
    """CH = HI x (Slope/113) + (CR - Par), rounded to nearest integer, .5 rounds up."""
    hi = Decimal(str(handicap_index))
    raw = hi * Decimal(slope) / Decimal(113) + (Decimal(str(course_rating)) - Decimal(par))
    return int(raw.quantize(Decimal("1"), rounding=ROUND_HALF_UP))

# ---------- BR-03: Quota ----------
QUOTA_BASE = 36   # configurable per game; classic quota = 36 - course handicap

def quota(ch: int, base: int = QUOTA_BASE) -> dict:
    total = max(base - ch, 0)                 # BR-03a: quota never below 0 (flag for admin)
    front = total // 2                        # BR-03b: odd quota -> extra point on BACK nine (configurable)
    back = total - front
    return {"total": total, "front": front, "back": back}

# ---------- BR-04: Round result ----------
def nine_points(strokes: list, pars: list) -> int:
    return sum(hole_points(s, p) for s, p in zip(strokes, pars))

def round_result(strokes18: list, pars18: list, q: dict) -> dict:
    f = nine_points(strokes18[:9], pars18[:9])
    b = nine_points(strokes18[9:], pars18[9:])
    return {"front_points": f, "back_points": b,
            "front_net": f - q["front"], "back_net": b - q["back"],
            "total_net": (f - q["front"]) + (b - q["back"])}

# ---------- BR-07: Payouts ----------
CENT = Decimal("0.01")

def split(amount: Decimal, n: int):
    """Split amount across n winners, rounding DOWN to the cent; return (each, leftover)."""
    each = (amount / n).quantize(CENT, rounding=ROUND_DOWN)
    return each, amount - each * n

def payouts(paid_players: int, buy_in: Decimal, blue_plates_awarded: int,
            blue_plate_amount: Decimal, overall_winners: int = 1,
            pair_front_winning_pairs: int = 1, pair_back_winning_pairs: int = 1) -> dict:
    pot = Decimal(paid_players) * buy_in
    bp_total = Decimal(blue_plates_awarded) * blue_plate_amount     # unawarded plates roll into the pot
    if bp_total > pot:
        raise ValueError("Pot too small to fund blue plates")
    remainder = pot - bp_total
    third = (remainder / 3).quantize(CENT, rounding=ROUND_DOWN)
    leftover = remainder - third * 3
    ov_each, lo1 = split(third, overall_winners)
    pf_each, lo2 = split(third, pair_front_winning_pairs * 2)       # each pair splits 50/50
    pb_each, lo3 = split(third, pair_back_winning_pairs * 2)
    return {"pot": str(pot), "blue_plate_total": str(bp_total), "remainder": str(remainder),
            "third": str(third), "overall_each": str(ov_each),
            "pair_front_each_player": str(pf_each), "pair_back_each_player": str(pb_each),
            "unallocated_rounding": str(leftover + lo1 + lo2 + lo3)}

if __name__ == "__main__":
    PARS = [4,4,3,5,4,3,4,4,5, 4,3,5,3,4,4,5,4,4]   # SAMPLE layout - replace with ICC card
    vectors = {"hole_points": [], "course_handicap": [], "quota": [], "round": [], "payouts": []}
    for par in (3, 4, 5):
        for s in range(1, par + 5):
            vectors["hole_points"].append({"par": par, "strokes": s, "points": hole_points(s, par)})
    for hi, sl, cr, p in [(10.4,131,71.2,72),(0.0,131,71.2,72),(-2.1,135,72.8,72),(18.5,125,69.8,72),
                          (25.3,118,67.9,72),(36.0,113,72.0,72),(12.5,113,72.0,72),(13.5,113,72.0,72)]:
        vectors["course_handicap"].append({"index": hi, "slope": sl, "rating": cr, "par": p,
                                           "course_handicap": course_handicap(hi, sl, cr, p)})
    for ch in (-3, 0, 5, 12, 16, 21, 36, 40):
        vectors["quota"].append({"course_handicap": ch, **quota(ch)})
    # Worked example from the original brief (quota 20 -> 10/10)
    q = {"total": 20, "front": 10, "back": 10}
    front = [4,4,3,6,6,5,4,6,5]   # vs pars 4,4,3,5,4,3,4,4,5 -> 5 pars, 1 bogey, 3 doubles = 11
    back  = [4,3,6,2,5,5,6,6,4]   # 3 pars, 1 birdie, 4 bogeys, 1 double = 14
    vectors["round"].append({"name": "brief-worked-example", "pars": PARS, "strokes": front + back,
                             "quota": q, **round_result(front + back, PARS, q)})
    for n, plates, ov, pf, pb in [(16,8,1,1,1),(20,8,1,1,1),(24,8,1,1,1),(20,6,1,1,1),(20,8,2,1,1),(8,8,1,1,1)]:
        vectors["payouts"].append({"paid_players": n, "buy_in": "20.00", "blue_plates_awarded": plates,
                                   "blue_plate_amount": "12.00", "overall_winners": ov,
                                   "pair_front_winning_pairs": pf, "pair_back_winning_pairs": pb,
                                   **payouts(n, Decimal("20.00"), plates, Decimal("12.00"), ov, pf, pb)})
    with open("golden_vectors.json", "w") as fh:
        json.dump(vectors, fh, indent=2)
    print(json.dumps(vectors["round"], indent=1))
    for v in vectors["payouts"]: print(v)
    for v in vectors["course_handicap"]: print(v)
    for v in vectors["quota"]: print(v)
