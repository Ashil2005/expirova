# Evaluation Plan

## Research question

Measure whether Expiro's region-targeted classical enhancement and multi-frame fusion improve expiry-date recovery over whole-image baseline OCR on degraded consumer packaging. Keep research accuracy experiments separate from mobile reliability tests.

## Current runnable conditions

Run every labelled **unpolarized** capture through these three fixed conditions. `backend/service/tools/run_pipeline.py` implements exactly these names.

| Condition | Current input and processing |
| --- | --- |
| `baseline` | One original BGR frame, whole-image PaddleOCR, no classical preprocessing or fusion. |
| `enhanced` | One unpolarized frame, EXIF normalization, denoise, CLAHE, compact-glare suppression, document-edge correction, sharpening, adaptive threshold companion, heuristic OCR-driven ROI selection, and PaddleOCR. |
| `enhanced_fused` | A 5-10 frame unpolarized burst, the same preprocessing, sharpness filtering, ECC alignment with no-op fallback, median fusion, heuristic ROI selection, and PaddleOCR. |

`YoloRegionDetector` is not trained or runnable yet. The current enhanced conditions use `HeuristicRegionDetector`; record that detector in every report. The mobile fast path is an operational fallback, not the research baseline.

## Future paired polarization comparison

Cross-polarized data is collected as a paired acquisition variable, not a fourth service condition yet. After the station/rig is verified, run `enhanced_fused` on the unpolarized and polarized members of the same `pair_id`, preserving camera geometry and capture settings. Report the paired change separately. Do not claim a polarized gain until real paired data exists.

## Dataset protocol

`docs/DATA-COLLECTION.md` is the authoritative collection procedure. It requires a SKU-disjoint manifest, an explicit `date_class` target (EXP/MFG/BATCH/LOT/rejected), date-panel bounds, degradation tags, and capture metadata. Keep photos, labels, model weights, and generated results outside Git.

## Run procedure

1. Freeze a manifest and record its `manifest_hash`, service commit, dependencies, host OS/CPU, model-cache state, and preprocessing configuration.
2. Run all three conditions on the same SKU-held-out samples without manual OCR correction.
3. Save one JSONL row per sample. The runner records raw OCR, regions, confidence, stage timings, frames used, detector, engine, and failure metadata.
4. Run the deterministic Flutter `DateValidationEngine` with a fixed reference date/template and attach `normalized_date` plus `predicted_class` to prediction JSONL before date/class scoring. The service intentionally returns evidence, not a final expiry decision.
5. Score outputs with `backend/service/tools/evaluate.py`; it joins labels by `sample_id`, uses the label's `date_class`, and bootstraps complete SKU groups.
6. Aggregate by condition, product category, degradation tag, packaging style, and (when available) paired polarization state. Never tune on held-out test SKUs.

```powershell
backend\service\.venv\Scripts\python.exe backend\service\tools\run_pipeline.py --input data\manifests\expiro-v1.json --photos-root data\photos --output results\baseline.jsonl --condition baseline
backend\service\.venv\Scripts\python.exe backend\service\tools\run_pipeline.py --input data\manifests\expiro-v1.json --photos-root data\photos --output results\enhanced.jsonl --condition enhanced
backend\service\.venv\Scripts\python.exe backend\service\tools\run_pipeline.py --input data\manifests\expiro-v1.json --photos-root data\photos --output results\enhanced-fused.jsonl --condition enhanced_fused
backend\service\.venv\Scripts\python.exe backend\service\tools\evaluate.py --predictions results\enhanced-fused.jsonl --labels data\labels\labels.jsonl --report results\enhanced-fused.md --csv results\enhanced-fused.csv
```

Use real PaddleOCR for experiments. `--ocr-engine fake` is only for CI and interface tests.

## Metrics

### Character error rate

For each target string, calculate:

```text
CER = Levenshtein(predicted_text, ground_truth_text) / max(1, length(ground_truth_text))
```

The current evaluator reports normalized corpus CER (uppercase with whitespace removed) and writes per-sample raw text to CSV for slice/median analysis. Do not normalize OCR-confusion characters unless the experiment explicitly studies correction effectiveness.

### Date-level exact match

A prediction is correct only when its post-validation normalized calendar date exactly equals the ground-truth normalized date for the label's target class. Month-year conventions must be documented and reported separately from full dates.

```text
Exact-match rate = correct normalized target dates / evaluable target-date samples
```

Report raw OCR-to-date and validation-assisted exact match separately whenever both are available.

### EXP-versus-MFG disambiguation

Treat EXP as the positive class and report precision, recall, and F1. The evaluator also emits the full matrix over `EXP`, `MFG`, `BATCH`, `LOT`, and `REJECTED`:

```text
Precision = TP / (TP + FP)
Recall = TP / (TP + FN)
F1 = 2 * Precision * Recall / (Precision + Recall)
```

A syntactically valid MFG date selected as expiry is more harmful than a rejected/no-date sample; inspect the matrix, not F1 alone.

### Confidence, latency, and region quality

The current runner emits confidence, per-stage timings, selected detector, and ROI count. Calculate reliability diagrams/expected calibration error, p50/p95 capture-to-result latency, and ROI IoU externally once real data exists. Report model warm/cold state separately. The synthetic local timing in `docs/STATE.md` is not a benchmark.

## Reporting template

Every report must state: manifest hash, condition, SKU split, date-class distribution, device/camera/lighting/polarization configuration, service commit, Python/package/model versions, OS/CPU/GPU, model-cache state, preprocessing parameters, validation-engine commit/reference date, threshold values, exclusions, per-SKU bootstrap 95% intervals, and failures. Include qualitative images only with permission and redaction.

## Go/no-go criteria

Do not replace safe user confirmation merely because mean OCR improves. A deployment candidate must improve date-level exact match, maintain or improve EXP/MFG precision and recall, show calibrated confidence, have no material regression on glare/fade slices, and meet a measured latency budget on the target service hardware.