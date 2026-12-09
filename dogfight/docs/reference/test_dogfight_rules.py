"""Focused acceptance tests for the Q-01 through Q-10 decisions."""
import json
import unittest

import dogfight_rules as rules


class DecisionTests(unittest.TestCase):
    def test_q01_odd_quota_can_go_to_either_nine(self):
        self.assertEqual(rules.quota(21), {"total": 15, "front": 7, "back": 8})
        self.assertEqual(rules.quota(21, odd_nine="front"),
                         {"total": 15, "front": 8, "back": 7})
        with self.assertRaises(ValueError):
            rules.quota(21, odd_nine="middle")

    def test_q06_q08_four_shares_and_all_residuals_go_to_individual(self):
        for paid, individual, pair_each, residual in (
                (16, 56, 28, 0), (18, 66, 33, 0), (20, 76, 38, 0),
                (24, 96, 48, 0), (8, 16, 8, 0), (17, 64, 30, 3)):
            with self.subTest(paid=paid):
                result = rules.payouts(paid, 20, 8, 12)
                self.assertEqual(result["overall_award"], individual)
                self.assertEqual(result["pair_front_each_player"], pair_each)
                self.assertEqual(result["rounding_to_overall"], residual)
                self.assertEqual(result["allocated_total"], paid * 20)
                self.assertTrue(all(type(value) is int for value in result.values()))

    def test_q06_conservation_across_pot_sizes(self):
        for paid in range(5, 97):
            for buy_in in (20, 21, 23):
                result = rules.payouts(paid, buy_in, 8, 12)
                total = result["blue_plate_total"] + result["overall_award"]
                total += 2 * sum(result[key] for key in (
                    "pair_front_each_player", "pair_back_each_player",
                    "pair_overall_each_player"))
                self.assertEqual(total, result["pot"])

    def test_q03_blind_half_goes_to_individual_not_donor(self):
        result = rules.payouts(20, 20, 8, 12,
                               blind_categories=("front", "overall"))
        self.assertEqual(result["blind_to_overall"], 76)
        self.assertEqual(result["overall_award"], 152)
        self.assertEqual(result["allocated_total"], 400)

    def test_q05_no_winner_and_insufficient_pot_block_settlement(self):
        with self.assertRaises(ValueError):
            rules.payouts(20, 20, 6, 12)
        with self.assertRaises(ValueError):
            rules.payouts(4, 20, 8, 12)

    def test_q06_rejects_fractional_and_invalid_money(self):
        for amount in (20.5, 20.0, "20", True, -1):
            with self.subTest(amount=amount), self.assertRaises(ValueError):
                rules.payouts(20, amount, 8, 12)
        for categories in (("other",), ("front", "front")):
            with self.assertRaises(ValueError):
                rules.payouts(20, 20, 8, 12, blind_categories=categories)

    def contestant(self, name, net, cards, paid=None):
        return {"id": name, "net": net, "strokes": cards,
                "paid": paid if paid is not None else [True] * len(cards)}

    def test_q02_net_ranking_precedes_gross_tiebreak(self):
        a = self.contestant("a", 5, [[5] * 18])
        b = self.contestant("b", 4, [[3] * 18])
        self.assertEqual(rules.prize_winner([a, b]), "a")

    def test_q07_individual_tie_uses_18_then_17(self):
        a, b = [4] * 18, [4] * 18
        b[16] = 5
        self.assertEqual(rules.prize_winner([
            self.contestant("a", 5, [a]), self.contestant("b", 5, [b])]), "a")
        b[17] = 3
        self.assertEqual(rules.prize_winner([
            self.contestant("a", 5, [a]), self.contestant("b", 5, [b])]), "b")

    def test_q07_pairs_use_sum_not_best_ball_even_for_front_prize(self):
        a = [[4] * 18, [4] * 18]
        b = [[4] * 18, [4] * 18]
        b[0][17], b[1][17] = 2, 7
        self.assertEqual(rules.prize_winner([
            self.contestant("a", 2, a), self.contestant("b", 2, b)]), "a")

    def test_q07_identical_cards_require_admin_resolution(self):
        with self.assertRaisesRegex(ValueError, "admin"):
            rules.prize_winner([
                self.contestant("a", 1, [[4] * 18]),
                self.contestant("b", 1, [[4] * 18])])

    def test_q09_all_pair_members_including_blind_donor_must_be_paid(self):
        unpaid = self.contestant("unpaid", 20, [[3] * 18, [3] * 18],
                                [True, False])
        eligible = self.contestant("eligible", 1, [[4] * 18, [4] * 18])
        self.assertEqual(rules.prize_winner([unpaid, eligible]), "eligible")
        with self.assertRaisesRegex(ValueError, "eligible"):
            rules.prize_winner([unpaid])

    def test_tiebreak_requires_complete_valid_cards_and_unique_ids(self):
        invalid = self.contestant("a", 0, [[4] * 17])
        with self.assertRaises(ValueError):
            rules.prize_winner([invalid])
        duplicate = self.contestant("a", 0, [[4] * 18])
        with self.assertRaises(ValueError):
            rules.prize_winner([duplicate, duplicate])

    def test_decision_vectors_reproduce_the_reference_contract(self):
        vectors = json.loads((rules.HERE / "golden_vectors.json").read_text())
        for vector in vectors["quota"]:
            result = rules.quota(vector["course_handicap"],
                                 odd_nine=vector.get("odd_nine", "back"))
            self.assertEqual(result, {key: vector[key] for key in result})
        for vector in vectors["payouts"]:
            result = rules.payouts(
                vector["paid_players"], vector["buy_in"],
                vector["blue_plates_awarded"], vector["blue_plate_amount"],
                blind_categories=tuple(vector["blind_categories"]))
            self.assertEqual(result, {key: vector[key] for key in result})
        for vector in vectors["payout_errors"]:
            with self.assertRaises(ValueError) as error:
                rules.payouts(vector["paid_players"], vector["buy_in"],
                              vector["blue_plates_awarded"], vector["blue_plate_amount"])
            self.assertEqual(str(error.exception), vector["error"])
        for vector in vectors["prize_winners"]:
            if "error" in vector:
                with self.assertRaises(ValueError) as error:
                    rules.prize_winner(vector["contestants"])
                self.assertEqual(str(error.exception), vector["error"])
            else:
                self.assertEqual(rules.prize_winner(vector["contestants"]), vector["winner"])


if __name__ == "__main__":
    unittest.main()
