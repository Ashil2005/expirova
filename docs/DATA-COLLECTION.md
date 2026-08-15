# Data Collection Protocol

This protocol creates the labelled images needed for Expiro's actual research claim: expiry recovery under packaging degradation. It does **not** produce a YOLO model by itself; it produces the traceable data required to train and evaluate one later.

## 1. Before Capture

1. Use the rear **main 1x** camera only; do not use ultrawide, macro, portrait, beauty, filters, or digital zoom.
2. Set the camera to 4:3, highest standard JPEG resolution (usually 12 MP). Turn off scene optimisation and HDR if the phone exposes those switches; otherwise record that the phone controlled them automatically in the capture notes.
3. Clean the lens, remove the product from any person-facing background, and place a plain matte grey or black card behind it.
4. Give each physical pack an instance identifier (`inst01`, `inst02`, ...). Do not relabel a different physical package as the same instance.
5. Photograph only packaging the team owns or has permission to record. Never capture faces, pharmacy records, customer names, prescriptions, payment labels, home addresses, or barcodes not needed for the approved study.

## 2. Dataset Size

Collect a pilot before the main dataset so the team can find bad labelling and rig problems early.

| Stage | Minimum | Target | Why |
| --- | ---: | ---: | --- |
| Pilot SKUs | 15 | 20 | Validates the workflow before large collection. |
| Main SKUs | 50 | 60 | Gives enough unseen products for SKU-held-out evaluation. |
| Physical instances per SKU | 2 | 3 | Separates print/package variation from camera variation. |
| Bursts per instance and condition | 3 | 5 | Supports the five-to-ten-frame fusion experiment. |
| Frames per burst | 5 | 10 | Matches the mobile and backend capture contract. |

For the main target, capture three bursts at each of three distances and three angles under two lighting conditions. That is 60 SKUs × 3 instances × 3 bursts × 3 distances × 3 angles × 2 lights × 5 frames = **48,600 frames**. If this is too large, preserve the 60-SKU / three-instance target first and reduce repeated bursts; never reduce the number of SKUs by splitting frames from the same SKU across evaluation sets.

## 3. Capture Matrix

Use this exact baseline matrix for each selected pack instance:

| Factor | Values |
| --- | --- |
| Distance from date panel | 12 cm, 20 cm, 30 cm |
| Panel angle from camera axis | 0°, 15°, 30° left or right |
| Lighting | `daylight` and `fluorescent` (or `warm_led` if daylight is unavailable) |
| Deliberate degradation | naturally faded ink; controlled glare; slight motion blur; curved surface; low light |
| Burst | hold the phone steady and take 5–10 consecutive JPEG frames without moving the pack |

Use one factor change at a time. For glare, tilt the pack or light source—not the phone—until a saturated highlight crosses the date panel, then tag `glare`. For blur, use a small controlled hand movement and tag `blur`; do not fabricate blur digitally in the primary dataset.

## 4. File Names and Folders

Store images under one photos root, for example `data/photos/`. Use one lowercase, portable filename per frame:

```text
sku_<barcode-or-local-id>_inst<NN>_<light>_d<cm>_a<deg>_b<NN>_f<NN>.jpg
sku_8901234567890_inst01_fluorescent_d20_a15_b02_f03.jpg
```

Keep all frames from one burst adjacent in the same folder. The `frames` field in a label must list every frame in burst order; `image_path` is the sharpest representative frame. Do not rename a file after it has been labelled.

## 5. Labelling

Create a Python environment with `jsonschema` installed (the service environment already has it), then run the local helper from the repository root:

```powershell
backend\service\.venv\Scripts\python.exe dataset\tools\label_helper.py `
  --photos data\photos `
  --labels data\labels\labels.jsonl
```

Open the printed `http://127.0.0.1:8765` address. For every representative frame:

1. Draw **one** tight box around the entire date panel—not individual characters. Set the evaluation target to the EXP, MFG, LOT, BATCH, or rejected candidate that this record is intended to score.
2. Enter exactly what is visibly printed in EXP, MFG, and LOT raw-text fields. Use blank fields only when the pack truly does not show that value.
3. Enter ISO normalized dates only when the true calendar date is known, e.g. `2027-08-31`. For month-only dates, agree the day convention with the research supervisor before labelling; record it consistently in the notes.
4. Select every applicable degradation tag. Select `none` only if no listed degradation is visible.
5. Set `polarized` to `true` only for a cross-polarized capture; never infer it from image appearance.

The helper validates every record against `dataset/schema/label.schema.json` before appending it. `dataset/schema/example-label.json` is the canonical field example.

Build the split only after labels are complete:

```powershell
backend\service\.venv\Scripts\python.exe dataset\tools\build_manifest.py `
  --photos data\photos `
  --labels data\labels\labels.jsonl `
  --output data\manifests\expiro-v1.json
```

The output's `manifest_hash` identifies the exact input labels, seed, and SKU-level split. Record it in every experiment report. The tool fails on invalid labels, missing images, duplicate sample IDs, or unlabeled images.

## 6. Paired Unpolarized / Polarized Collection

Do not start paired captures until the cross-polarized station is mechanically stable. For each pair:

1. Mount the product and camera in a fixed jig. Mark the pack position and keep focus, distance, and exposure fixed.
2. Capture the unpolarized burst first, with the analyser removed or parallel to the light polarizer.
3. Without moving the product, rotate the analyser by 90° for cross-polarization and capture the matching burst.
4. Put both bursts in the same `pair_id` in the capture notes and use the same SKU, instance, distance, angle, lighting, and panel label.
5. If the product moves or autofocus changes materially, discard the pair and repeat; it is not a valid polarization comparison.

The current ESP32 firmware skeleton has not been flashed or hardware-verified. Collect paired phone/rig images before claiming any station result.

## 7. Running the Three Conditions

The service runner writes one JSONL result per sample. Point `--input` at an image folder for individual-frame runs, or at a manifest for burst runs. When a manifest is stored outside `data/photos`, use image paths relative to the manifest or invoke it from the photo-root layout.

```powershell
backend\service\.venv\Scripts\python.exe backend\service\tools\run_pipeline.py --input data\photos --output results\baseline.jsonl --condition baseline
backend\service\.venv\Scripts\python.exe backend\service\tools\run_pipeline.py --input data\photos --output results\enhanced.jsonl --condition enhanced
backend\service\.venv\Scripts\python.exe backend\service\tools\run_pipeline.py --input data\manifests\expiro-v1.json --output results\fused.jsonl --condition enhanced_fused
```

Use the real PaddleOCR engine for experiments. `--ocr-engine fake` exists only for CI and interface testing. Attach post-validation normalized date and class fields to prediction JSONL before scoring date exact match, then run:

```powershell
backend\service\.venv\Scripts\python.exe backend\service\tools\evaluate.py `
  --predictions results\fused.jsonl `
  --labels data\labels\labels.jsonl `
  --report results\fused-report.md `
  --csv results\fused-rows.csv
```

The evaluator reports CER, date-level exact match, EXP/MFG precision/recall/F1, the full EXP/MFG/BATCH/LOT/rejected confusion matrix, and SKU-grouped bootstrap confidence intervals.

## 8. Quality and Privacy Checks

- A second team member reviews 10% of labels and every low-confidence or ambiguous date.
- Store photos on the project drive with access limited to the capstone team; do not upload raw package images to public issue trackers.
- Do not put raw data, model weights, API credentials, or generated result files in Git.
- Record rejected samples and why (unreadable date, forbidden personal data, damaged packaging) in the lab log rather than silently deleting them.
