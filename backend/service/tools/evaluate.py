"""Score Expiro recognition output using the metrics defined in docs/EVALUATION.md."""

from __future__ import annotations

import argparse
import csv
import json
import random
from collections import Counter, defaultdict
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable, Sequence

CLASS_LABELS = ("EXP", "MFG", "BATCH", "LOT", "REJECTED")


@dataclass(frozen=True)
class EvaluationRecord:
    """Carries one sample's already-normalized truth and prediction evidence."""

    sample_id: str
    sku_id: str
    reference_text: str
    hypothesis_text: str
    reference_date: str | None
    predicted_date: str | None
    reference_class: str
    predicted_class: str


def levenshtein_distance(reference: str, hypothesis: str) -> int:
    """Computes character edits so OCR error is comparable across all evaluation conditions."""

    previous = list(range(len(hypothesis) + 1))
    for reference_index, reference_character in enumerate(reference, start=1):
        current = [reference_index]
        for hypothesis_index, hypothesis_character in enumerate(hypothesis, start=1):
            replacement = previous[hypothesis_index - 1] + (reference_character != hypothesis_character)
            current.append(min(current[-1] + 1, previous[hypothesis_index] + 1, replacement))
        previous = current
    return previous[-1]


def character_error_rate(records: Sequence[EvaluationRecord]) -> float:
    """Normalizes total edit distance by ground-truth characters, not by captured frames."""

    references = [_normalize_text(record.reference_text) for record in records if record.reference_text]
    hypotheses = [_normalize_text(record.hypothesis_text) for record in records if record.reference_text]
    denominator = sum(len(value) for value in references)
    if denominator == 0:
        return 0.0
    return sum(levenshtein_distance(reference, hypothesis) for reference, hypothesis in zip(references, hypotheses, strict=True)) / denominator


def date_exact_match(records: Sequence[EvaluationRecord]) -> float:
    """Measures exact normalized date recovery only where expiry truth is known."""

    comparable = [record for record in records if record.reference_date]
    if not comparable:
        return 0.0
    return sum(record.reference_date == record.predicted_date for record in comparable) / len(comparable)


def confusion_matrix(records: Sequence[EvaluationRecord]) -> dict[str, dict[str, int]]:
    """Builds a full EXP/MFG/BATCH/LOT/rejected matrix instead of a binary-only summary."""

    matrix = {actual: {predicted: 0 for predicted in CLASS_LABELS} for actual in CLASS_LABELS}
    for record in records:
        actual = record.reference_class if record.reference_class in CLASS_LABELS else "REJECTED"
        predicted = record.predicted_class if record.predicted_class in CLASS_LABELS else "REJECTED"
        matrix[actual][predicted] += 1
    return matrix


def classification_metrics(records: Sequence[EvaluationRecord], label: str) -> dict[str, float]:
    """Reports precision, recall, and F1 for EXP or MFG against all alternate classes."""

    matrix = confusion_matrix(records)
    true_positive = matrix[label][label]
    false_positive = sum(matrix[actual][label] for actual in CLASS_LABELS if actual != label)
    false_negative = sum(matrix[label][predicted] for predicted in CLASS_LABELS if predicted != label)
    precision = _safe_divide(true_positive, true_positive + false_positive)
    recall = _safe_divide(true_positive, true_positive + false_negative)
    return {"precision": precision, "recall": recall, "f1": _safe_divide(2 * precision * recall, precision + recall)}


def bootstrap_intervals(
    records: Sequence[EvaluationRecord],
    iterations: int = 1000,
    seed: int = 17,
) -> dict[str, tuple[float, float]]:
    """Bootstraps whole SKUs so near-duplicate frames cannot exaggerate confidence."""

    groups: dict[str, list[EvaluationRecord]] = defaultdict(list)
    for record in records:
        groups[record.sku_id].append(record)
    sku_ids = sorted(groups)
    if not sku_ids:
        return {name: (0.0, 0.0) for name in _metric_values(())}
    random_source = random.Random(seed)
    samples: dict[str, list[float]] = defaultdict(list)
    for _ in range(iterations):
        selected = [random_source.choice(sku_ids) for _ in sku_ids]
        resampled = [record for sku_id in selected for record in groups[sku_id]]
        for name, value in _metric_values(resampled).items():
            samples[name].append(value)
    return {name: (_percentile(values, 0.025), _percentile(values, 0.975)) for name, values in samples.items()}


def main() -> int:
    """Loads predictions and labels, then writes a Markdown summary and per-sample CSV."""

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--predictions", required=True)
    parser.add_argument("--labels", required=True)
    parser.add_argument("--report", required=True)
    parser.add_argument("--csv", required=True)
    parser.add_argument("--bootstrap-iterations", type=int, default=1000)
    arguments = parser.parse_args()
    records = _load_records(Path(arguments.predictions), Path(arguments.labels))
    metrics = _metric_values(records)
    intervals = bootstrap_intervals(records, arguments.bootstrap_iterations)
    _write_csv(Path(arguments.csv), records)
    _write_report(Path(arguments.report), records, metrics, intervals)
    return 0


def _metric_values(records: Sequence[EvaluationRecord]) -> dict[str, float]:
    exp = classification_metrics(records, "EXP")
    mfg = classification_metrics(records, "MFG")
    return {
        "character_error_rate": character_error_rate(records),
        "date_exact_match": date_exact_match(records),
        **{f"exp_{name}": value for name, value in exp.items()},
        **{f"mfg_{name}": value for name, value in mfg.items()},
    }


def _load_records(predictions_path: Path, labels_path: Path) -> list[EvaluationRecord]:
    predictions = {str(item["sample_id"]): item for item in _read_jsonl(predictions_path)}
    records: list[EvaluationRecord] = []
    for label in _read_jsonl(labels_path):
        sample_id = str(label["sample_id"])
        prediction = predictions.get(sample_id, {})
        truth = label.get("ground_truth", {})
        target_class = str(label.get("date_class") or _infer_truth_class(truth)).upper()
        evidence = _truth_evidence(truth, target_class)
        reference_text = str(evidence.get("raw_text") or "")
        reference_date = _optional_string(evidence.get("normalized_date"))
        hypothesis_text = str(prediction.get("raw_text", ""))
        records.append(
            EvaluationRecord(
                sample_id=sample_id,
                sku_id=str(label.get("sku_id", "unknown")),
                reference_text=reference_text,
                hypothesis_text=hypothesis_text,
                reference_date=reference_date,
                predicted_date=_optional_string(prediction.get("normalized_date")),
                reference_class=target_class,
                predicted_class=str(prediction.get("predicted_class", _classify_text(hypothesis_text))).upper(),
            )
        )
    return records


def _truth_evidence(truth: object, target_class: str) -> dict[str, object]:
    if not isinstance(truth, dict):
        return {}
    field = {"EXP": "expiry", "MFG": "manufacturing", "BATCH": "lot", "LOT": "lot"}.get(target_class)
    evidence = truth.get(field, {}) if field else {}
    return evidence if isinstance(evidence, dict) else {}


def _infer_truth_class(truth: object) -> str:
    if not isinstance(truth, dict):
        return "REJECTED"
    for label, field in (("EXP", "expiry"), ("MFG", "manufacturing"), ("LOT", "lot")):
        evidence = truth.get(field)
        if isinstance(evidence, dict) and evidence.get("raw_text"):
            return label
    return "REJECTED"


def _read_jsonl(path: Path) -> list[dict[str, object]]:
    return [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]


def _classify_text(text: str) -> str:
    upper = text.upper()
    if "EXP" in upper or "BEST BEFORE" in upper:
        return "EXP"
    if "MFG" in upper or "MANF" in upper:
        return "MFG"
    if "BATCH" in upper:
        return "BATCH"
    if "LOT" in upper:
        return "LOT"
    return "REJECTED"


def _normalize_text(value: str) -> str:
    return "".join(value.upper().split())


def _optional_string(value: object) -> str | None:
    return str(value) if isinstance(value, str) and value else None


def _safe_divide(numerator: float, denominator: float) -> float:
    return numerator / denominator if denominator else 0.0


def _percentile(values: Iterable[float], percentile: float) -> float:
    ordered = sorted(values)
    if not ordered:
        return 0.0
    index = round((len(ordered) - 1) * percentile)
    return ordered[index]


def _write_csv(path: Path, records: Sequence[EvaluationRecord]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as output:
        writer = csv.DictWriter(output, fieldnames=EvaluationRecord.__dataclass_fields__.keys())
        writer.writeheader()
        writer.writerows(record.__dict__ for record in records)


def _write_report(
    path: Path,
    records: Sequence[EvaluationRecord],
    metrics: dict[str, float],
    intervals: dict[str, tuple[float, float]],
) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    matrix = confusion_matrix(records)
    lines = ["# Expiro Recognition Evaluation", "", f"Samples: {len(records)}", "", "| Metric | Value | SKU-bootstrap 95% CI |", "| --- | ---: | --- |"]
    lines.extend(f"| {name} | {value:.4f} | [{intervals[name][0]:.4f}, {intervals[name][1]:.4f}] |" for name, value in metrics.items())
    lines.extend(["", "## EXP/MFG/BATCH/LOT/Rejection Confusion Matrix", "", "| Actual \\ Predicted | " + " | ".join(CLASS_LABELS) + " |", "| --- |" + " ---: |" * len(CLASS_LABELS)])
    lines.extend(f"| {actual} | " + " | ".join(str(matrix[actual][predicted]) for predicted in CLASS_LABELS) + " |" for actual in CLASS_LABELS)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    raise SystemExit(main())
