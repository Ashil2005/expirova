# ADR 0005: Confidence-aware date validation and correction

- Status: Accepted
- Date: 2026-07-31

## Context

Expiry text is frequently degraded by blur, glare, curved surfaces, and dot-matrix print. A boolean parser cannot distinguish a reliable expiry from a weak interpretation, and incorrect automatic inventory entries are costly.

## Decision

Implement `DateValidationEngine` as a deterministic pure-Dart service. It extracts date-like regions, parses day/month/year, month/year, textual month, ISO, and compact formats, then assigns EXP, MFG, or BATCH/LOT using directional keyword proximity and date ordering. The engine emits all plausible candidates, transparent issues, and `accepted`, `needsConfirmation`, or `rejected` dispositions.

The correction model uses weighted Levenshtein distance. `O`/`0`, `B`/`8`, `S`/`5`, `I`/`1`, and `I`/`7` substitutions cost 0.2; `1`/`7` costs 0.4; all other replacements, insertions, and deletions cost 1. A nearest calendar-plausible correction is proposed only when its cost is at most 2.4. Direct valid parses always take precedence over hypothetical OCR alternatives.

Final confidence combines OCR (25%), format (20%), keyword (20%), chronology (15%), packaging-template fit (12%), and correction quality (8%). Any correction, ambiguous numeric format, chronology conflict, or score below the caller-provided threshold requires human confirmation.

## Consequences

The UI can explain why it trusts a date, request feedback when it should not, and retain correction evidence for anonymized training data. The engine has no Flutter or package imports and is exercised by more than forty real-world unit scenarios.