FLUTTER_SDK := $(shell awk -F= '$$1 == "flutter.sdk" { print $$2 }' android/local.properties)
FLUTTER ?= $(FLUTTER_SDK)/bin/flutter
DART ?= $(FLUTTER_SDK)/bin/dart

.PHONY: setup check format generate \
	development production

setup:
	"$(FLUTTER)" pub get
	@for f in development production; do [ -f env/$$f.env ] || cp env/$$f.env.example env/$$f.env; done
	python3 .claude/guard/guard.py install

check:
	"$(FLUTTER)" analyze
	"$(FLUTTER)" test
	python3 .claude/guard/guard.py check

format:
	"$(DART)" format lib test

generate:
	"$(DART)" run build_runner build
	"$(DART)" run .claude/scripts/generate_locale_keys.dart
	"$(DART)" format lib/src/config/language/locale_keys.g.dart

development:
	"$(FLUTTER)" run --flavor development -t lib/main/main_development.dart \
		--dart-define-from-file=env/development.env

production:
	"$(FLUTTER)" run --flavor production -t lib/main/main_production.dart \
		--dart-define-from-file=env/production.env
