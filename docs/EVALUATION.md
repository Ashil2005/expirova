# Evaluation Plan

## Research question

Measure whether region-targeted enhancement and cross-polarized acquisition improve expiry-date recovery over baseline OCR on degraded consumer packaging. Keep model experiments separate from app reliability tests.

## Conditions

Run every labelled capture through these fixed conditions:

| Condition | Input and processing |
| --- | --- |
| Baseline OCR | Single unenhanced frame, whole-image OCR baseline |
| Enhanced OCR | Same unpolarized capture, YOLOv8 date-region detection, enhancement, and PaddleOCR |
| Enhanced + polarized | Cross-polarized station capture, region detection, enhancement, frame fusion, and PaddleOCR |

The mobile fast path is an operational fallback, not the research baseline. Record the exact model, preprocessing parameters, firmware revision, lighting setting, and package-template revision for every run.

## Dataset collection protocol

1. Obtain permission from product owners or use purchased retail packaging; never photograph people, receipts, or customer information.
2. Select at least 50 SKUs across food, medicine, cosmetics, and household goods. Include printed, laser, inkjet, embossed, curved, metallic, and dot-matrix expiry panels.
3. For each SKU, collect at least five packaging instances or print conditions where possible. Capture normal, faded, glare-heavy, blurry, angled, and curved-surface cases.
4. Acquire paired unpolarized and cross-polarized frame bursts from the same placement. Preserve camera distance, angle, LED PWM duty, and autofocus outcome in metadata.
5. Record the human-verified EXP date, MFG date, batch/LOT string, barcode, date panel bounds, and label type. Two annotators independently verify ambiguous samples; adjudicate disagreement before testing.
6. Use a product-level split: no SKU, packaging revision, or near-duplicate frame may appear in more than one of train, validation, or test. Recommended split is 60/20/20 by SKU.
7. Assign opaque sample IDs. Keep raw photos in access-controlled research storage and keep only anonymized correction metadata in the mobile feedback queue.

## Run procedure

1. Freeze a manifest containing sample ID, expected fields, partition, and capture metadata.
2. Run all three conditions on the same test manifest without manual correction.
3. Save one row per result with raw OCR, selected region, fused text, parser output, confidence, runtime, and failure reason.
4. Re-run the deterministic `DateValidationEngine` with a fixed reference date and packaging template for reproducibility.
5. Compute metrics per sample and aggregate by condition, product category, degradation type, and label style.
6. Bootstrap 95% confidence intervals over SKU groups, not individual frames, to avoid artificially narrow estimates.

## Metrics

### Character error rate

For the target date string, calculate:

```text
CER = Levenshtein(predicted_text, ground_truth_text) / max(1, length(ground_truth_text))
```

Report mean and median CER, plus the distribution by degradation class. Normalize whitespace and case consistently before scoring; do not normalize OCR-confusion characters unless the experiment explicitly measures correction effectiveness.

### Date-level exact match

A prediction is correct only when its normalized calendar date exactly equals the human-verified EXP date. For month-year labels, document the convention used for a missing day and report these separately from full dates.

```text
Exact-match rate = correct EXP dates / evaluable EXP samples
```

Report both raw OCR-to-date and validation-assisted exact match so the effect of the deterministic correction model is visible.

### EXP-versus-MFG disambiguation

Treat EXP as the positive class. For every sample containing an EXP and MFG candidate, report:

```text
Precision = TP / (TP + FP)
Recall = TP / (TP + FN)
F1 = 2 * Precision * Recall / (Precision + Recall)
```

Also publish a confusion matrix for EXP, MFG, BATCH/LOT, and rejected/no-date outcomes. This is required because a syntactically valid MFG date selected as an expiry is more harmful than a rejected sample.

### Supporting measures

- Calibrated confidence: reliability diagram, expected calibration error, and confirmation rate by confidence band.
- Latency: capture-to-result median and p95 for on-device, mock/staging cloud, and station paths.
- Region quality: date-panel detection IoU when labelled bounds are available.
- Failure taxonomy: glare, blur, fade, curvature, separator loss, language/font, and parser ambiguity.

## Reporting template

Each experiment report must state dataset version, split manifest hash, device and lighting configuration, model checkpoints, OCR version, validation-engine commit, threshold values, and exclusions. Include qualitative examples only with permitted imagery and redacted non-expiry product information where necessary.

## Go/no-go criteria

Do not replace the safe confirmation workflow merely because mean OCR improves. A deployment candidate must improve date-level exact match, maintain or improve EXP/MFG precision and recall, show calibrated confidence, and have no regression on the difficult glare and fade slices.
