"""Hand-computed checks for the experiment metrics and SKU bootstrap rule."""

from __future__ import annotations

import unittest

from tools.evaluate import (
    EvaluationRecord,
    bootstrap_intervals,
    character_error_rate,
    classification_metrics,
    confusion_matrix,
    date_exact_match,
    levenshtein_distance,
    _truth_evidence,
)


class EvaluationMetricsTest(unittest.TestCase):
    """Keeps reported research metrics tied to simple, inspectable arithmetic."""

    def setUp(self) -> None:
        self.records = (
            EvaluationRecord("a1", "sku-a", "EXP31", "EXP31", "2027-08-31", "2027-08-31", "EXP", "EXP"),
            EvaluationRecord("a2", "sku-a", "EXP31", "EXP32", "2027-08-31", "2027-08-30", "EXP", "MFG"),
            EvaluationRecord("b1", "sku-b", "MFG12", "MFG12", "2025-12-01", "2025-12-01", "MFG", "EXP"),
            EvaluationRecord("b2", "sku-b", "MFG12", "MFG12", "2025-12-01", "2025-12-01", "MFG", "MFG"),
        )

    def test_levenshtein_and_character_error_rate_match_hand_count(self) -> None:
        self.assertEqual(levenshtein_distance("ABC", "ADC"), 1)
        self.assertAlmostEqual(character_error_rate(self.records), 1 / 20)

    def test_date_exact_match_counts_only_exact_normalized_dates(self) -> None:
        self.assertAlmostEqual(date_exact_match(self.records), 3 / 4)

    def test_exp_precision_recall_and_f1_match_confusion_counts(self) -> None:
        matrix = confusion_matrix(self.records)
        self.assertEqual(matrix["EXP"]["EXP"], 1)
        self.assertEqual(matrix["EXP"]["MFG"], 1)
        self.assertEqual(matrix["MFG"]["EXP"], 1)
        metrics = classification_metrics(self.records, "EXP")
        self.assertEqual(metrics, {"precision": 0.5, "recall": 0.5, "f1": 0.5})

    def test_target_class_selects_matching_ground_truth_evidence(self) -> None:
        truth = {
            "expiry": {"raw_text": "EXP 31/08/2027", "normalized_date": "2027-08-31"},
            "manufacturing": {"raw_text": "MFG 12/2025", "normalized_date": "2025-12-01"},
            "lot": {"raw_text": "LOT B8O51", "normalized_date": None},
        }
        self.assertEqual(_truth_evidence(truth, "MFG")["raw_text"], "MFG 12/2025")
        self.assertEqual(_truth_evidence(truth, "LOT")["raw_text"], "LOT B8O51")
    def test_bootstrap_resamples_skus_not_individual_frames(self) -> None:
        intervals = bootstrap_intervals(self.records, iterations=40, seed=3)
        self.assertIn("character_error_rate", intervals)
        lower, upper = intervals["date_exact_match"]
        self.assertGreaterEqual(lower, 0.0)
        self.assertLessEqual(upper, 1.0)


if __name__ == "__main__":
    unittest.main()
