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
import json, math, pathlib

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

# ---------- BR-15: Course data (ICC scorecard rev. 4/26) ----------
HERE = pathlib.Path(__file__).parent

def load_course(path=HERE / "icc_course.json") -> dict:
    return json.loads(pathlib.Path(path).read_text())

def validate_course(c: dict) -> None:
    """Invariants every course must satisfy before it is used (also enforced in Dogfight.Domain)."""
    holes = c["holes"]
    assert len(holes) == 18 and [h["number"] for h in holes] == list(range(1, 19))
    assert all(3 <= h["par"] <= 6 for h in holes)
    assert sum(h["par"] for h in holes[:9]) == c["par"]["out"]
    assert sum(h["par"] for h in holes[9:]) == c["par"]["in"]
    assert c["par"]["out"] + c["par"]["in"] == c["par"]["total"]
    for key in ("strokeIndexMen", "strokeIndexLadies"):
        assert sorted(h[key] for h in holes) == list(range(1, 19)), key
    for t in c["tees"]:
        y = [h["yards"][t["name"]] for h in holes]
        assert (sum(y[:9]), sum(y[9:]), sum(y)) == (t["yardage"]["out"], t["yardage"]["in"], t["yardage"]["total"]), t["name"]
        for r in t["ratings"].values():
            if r:
                assert 55 <= r["courseRating"] <= 80 and 55 <= r["slope"] <= 155 and r["par"] == c["par"]["total"]
        if t["isCombo"]:
            for h, src in zip(holes, t["comboSource"]):
                assert h["yards"][t["name"]] == h["yards"][src], (t["name"], h["number"])

def tee_rating(c: dict, tee: str, rating_set: str = "men") -> dict:
    """rating_set is 'men' or 'ladies' (the card's labels). Raises if the tee has no rating for that set."""
    t = next(t for t in c["tees"] if t["name"] == tee)
    r = t["ratings"][rating_set]
    if r is None:
        raise ValueError(f"{tee} tee has no {rating_set} rating on the ICC card")
    return r

def course_handicap_for(c: dict, handicap_index: float, tee: str, rating_set: str = "men") -> int:
    r = tee_rating(c, tee, rating_set)
    return course_handicap(handicap_index, r["slope"], r["courseRating"], r["par"])

if __name__ == "__main__":
    ICC = load_course(); validate_course(ICC)
    PARS = [h["par"] for h in ICC["holes"]]          # ICC: 4 5 3 4 4 3 4 5 4 | 4 3 4 3 5 4 4 4 4 (36/35/71)
    vectors = {"course": {"courseId": ICC["courseId"], "revision": ICC["source"]["revision"], "pars": PARS},
               "hole_points": [], "course_handicap": [], "icc_course_handicap": [], "quota": [], "round": [], "payouts": []}
    for par in (3, 4, 5):
        for s in range(1, par + 5):
            vectors["hole_points"].append({"par": par, "strokes": s, "points": hole_points(s, par)})
    # Formula vectors (course-independent)
    for hi, sl, cr, p in [(10.4,131,71.2,72),(0.0,131,71.2,72),(-2.1,135,72.8,72),(18.5,125,69.8,72),
                          (25.3,118,67.9,72),(36.0,113,72.0,72),(12.5,113,72.0,72),(13.5,113,72.0,72)]:
        vectors["course_handicap"].append({"index": hi, "slope": sl, "rating": cr, "par": p,
                                           "course_handicap": course_handicap(hi, sl, cr, p)})
    # ICC vectors: every tee x rating set on the card
    for t in ICC["tees"]:
        for rs in ("men", "ladies"):
            if t["ratings"][rs] is None: continue
            r = t["ratings"][rs]
            for hi in (-2.1, 0.0, 5.4, 11.6, 18.5, 27.1, 36.0):
                ch = course_handicap_for(ICC, hi, t["name"], rs)
                vectors["icc_course_handicap"].append({"tee": t["name"], "ratingSet": rs, "index": hi,
                    "rating": r["courseRating"], "slope": r["slope"], "par": r["par"],
                    "course_handicap": ch, **{"quota_" + k: v for k, v in quota(ch).items()}})
    for ch in (-3, 0, 5, 12, 16, 21, 36, 40):
        vectors["quota"].append({"course_handicap": ch, **quota(ch)})
    # Worked example from the original brief, played on the ICC layout (quota 20 -> 10/10)
    q = {"total": 20, "front": 10, "back": 10}
    front = [4,5,3,4,4,4,6,7,6]   # pars 4 5 3 4 4 3 4 5 4 -> holes 1-5 par, 6 bogey, 7-9 double = 5 pars, 1 bogey, 3 doubles = 11
    back  = [4,3,4,2,6,5,5,5,6]   # pars 4 3 4 3 5 4 4 4 4 -> 10-12 par, 13 birdie, 14-17 bogey, 18 double = 14
    vectors["round"].append({"name": "brief-worked-example-icc", "pars": PARS, "strokes": front + back,
                             "quota": q, **round_result(front + back, PARS, q)})
    for n, plates, ov, pf, pb in [(16,8,1,1,1),(18,8,1,1,1),(20,8,1,1,1),(24,8,1,1,1),(20,6,1,1,1),(20,8,2,1,1),(8,8,1,1,1)]:
        vectors["payouts"].append({"paid_players": n, "buy_in": "20.00", "blue_plates_awarded": plates,
                                   "blue_plate_amount": "12.00", "overall_winners": ov,
                                   "pair_front_winning_pairs": pf, "pair_back_winning_pairs": pb,
                                   **payouts(n, Decimal("20.00"), plates, Decimal("12.00"), ov, pf, pb)})
    with open(HERE / "golden_vectors.json", "w") as fh:
        json.dump(vectors, fh, indent=2)
    print(json.dumps(vectors["round"], indent=1))
    print(len(vectors["icc_course_handicap"]), "ICC course-handicap vectors")
    for v in vectors["icc_course_handicap"]:
        if v["index"] == 11.6: print(v["tee"], v["ratingSet"], v["course_handicap"], v["quota_total"])
