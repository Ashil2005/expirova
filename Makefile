.RECIPEPREFIX := >

DART ?= dart
FLUTTER ?= flutter
PYTHON ?= python
FLAVOR ?= dev
API_BASE_URL ?= http://10.0.2.2:8000
ENABLE_FIREBASE ?= false
DART_DEFINES = --dart-define=FLAVOR=$(FLAVOR) --dart-define=API_BASE_URL=$(API_BASE_URL) --dart-define=ENABLE_FIREBASE=$(ENABLE_FIREBASE)

.PHONY: format format-check analyze test integration coverage mock mock-test apk ci

format:
>$(DART) format .

format-check:
>$(DART) format --output=none --set-exit-if-changed .

analyze:
>$(FLUTTER) analyze

test:
>$(FLUTTER) test

integration:
>$(FLUTTER) test integration_test/scan_flow_test.dart

coverage:
>$(FLUTTER) test --coverage

mock:
>cd backend/mock && $(PYTHON) -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload

mock-test:
>cd backend/mock && $(PYTHON) -m unittest discover -s tests -v

apk:
>$(FLUTTER) build apk --debug --flavor $(FLAVOR) $(DART_DEFINES)

ci: format-check analyze test mock-test
