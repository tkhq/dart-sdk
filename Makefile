test:
	dart run melos exec --dir-exists=test -- dart test

.PHONY: fmt
fmt:
	dart format .

# Regenerates the HTTP client and models from the Swagger specs.
.PHONY: gen
gen:
	make -C packages/http generate
	dart format packages/http

# Fails on analyzer errors (e.g. broken generated code), not on warnings or lints.
.PHONY: lint
lint:
	dart analyze --no-fatal-warnings

.PHONY: changeset
changeset:
	dart run tool/changeset.dart

.PHONY: version
version:
	dart run tool/changeset_version.dart

.PHONY: changelog
changelog:
	dart run tool/changeset_changelog.dart

# Prepare release by updating versions and changelogs. Does not publish.
.PHONY: prepare-release
prepare-release:
	dart run tool/changeset_version.dart
	dart run tool/changeset_changelog.dart