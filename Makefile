# Every command for working on Tritium. Run `make` for the list.

APP     := app
ANDROID := $(APP)/android
OUT     := release

# Devices; override them like this: make run DEVICE=chrome
PHONE    ?= 33011JEHN1008
EMULATOR ?= emulator-5554
AVD      ?= pixel_brokeaf
DEVICE   ?=
on_device = $(if $(DEVICE),-d $(DEVICE))

# Version names come from the git tags and version codes from the number of
# commits, which only grows. Between releases a name looks like
# 0.3.0-4-g1a2b3c4: four commits after 0.3.0.
VERSION ?= $(or $(patsubst v%,%,$(shell git describe --tags --match 'v[0-9]*' 2>/dev/null)),0.0.0-dev)
CODE    ?= $(shell git rev-list --count HEAD)
version_flags = --build-name=$(VERSION) --build-number=$(CODE)
APK = $(OUT)/tritium-v$(VERSION).apk
AAB = $(OUT)/tritium-v$(VERSION).aab

# What to release: major, minor, patch or same; stable, beta, alpha or rc.
BUMP    ?= patch
CHANNEL ?= stable
NOTES   ?=

KEYSTORE := $(ANDROID)/app/tritium-release.keystore

.DEFAULT_GOAL := help
.PHONY: help setup upgrade clean devices emulator run run-phone run-emulator \
	profile format format-check analyze test test-android test-scripts coverage \
	check icons apk apk-debug bundle install version next-version release \
	keystore signing-secrets

help: ## Show this list
	@awk 'BEGIN {FS = ":.*## "} \
		/^##@/ {printf "\n%s\n", substr($$0, 5)} \
		/^[a-z-]+:.*## / {printf "  %-16s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

##@ Setup

setup: ## Download the packages
	cd $(APP) && flutter pub get

upgrade: ## Update the packages within their version limits
	cd $(APP) && flutter pub upgrade

icons: ## Generate the launcher icons from assets/icon/logo.png
	cd $(APP) && dart run flutter_launcher_icons

clean: ## Delete all build files (APKs in release/ are kept)
	cd $(APP) && flutter clean

##@ Run

devices: ## List connected devices
	flutter devices

emulator: ## Start the Android emulator (AVD=name)
	flutter emulators --launch $(AVD)

run: ## Debug on any device (DEVICE=id)
	cd $(APP) && flutter run $(on_device)

run-phone: ## Debug on the phone (PHONE=id)
	cd $(APP) && flutter run -d $(PHONE)

run-emulator: ## Wait for the emulator, then debug on it (EMULATOR=id)
	adb -s $(EMULATOR) wait-for-device
	cd $(APP) && flutter run -d $(EMULATOR)

profile: ## Run in profile mode, to measure speed (DEVICE=id)
	cd $(APP) && flutter run --profile $(on_device)

##@ Check

format: ## Format the code
	cd $(APP) && dart format lib test

format-check:
	cd $(APP) && dart format --output=none --set-exit-if-changed lib test

analyze: ## Look for mistakes without running the code
	cd $(APP) && flutter analyze

test: ## Run the Flutter tests (T=path for some of them)
	cd $(APP) && flutter test $(T)

test-android: ## Run the tests of the Android widget
	cd $(APP) && flutter build apk --config-only
	cd $(ANDROID) && ./gradlew :app:testDebugUnitTest

test-scripts: ## Test the version script
	scripts/test_next_version.sh

coverage: ## Run the tests and print the share of covered lines
	cd $(APP) && flutter test --coverage
	@awk -F: '/^LF/ {all += $$2} /^LH/ {hit += $$2} \
		END {printf "Coverage: %.1f%% of %d lines\n", 100 * hit / all, all}' \
		$(APP)/coverage/lcov.info

check: format-check analyze test-scripts test ## Everything to pass before a commit

##@ Build

apk: setup ## Build the release APK into release/
	cd $(APP) && flutter build apk --release $(version_flags)
	@mkdir -p $(OUT)
	cp $(APP)/build/app/outputs/flutter-apk/app-release.apk $(APK)
	@echo "Built $(APK)"

apk-debug: setup ## Build a debug APK into release/
	cd $(APP) && flutter build apk --debug $(version_flags)
	@mkdir -p $(OUT)
	cp $(APP)/build/app/outputs/flutter-apk/app-debug.apk $(OUT)/tritium-v$(VERSION)-debug.apk

bundle: setup ## Build the app bundle for Google Play into release/
	cd $(APP) && flutter build appbundle --release $(version_flags)
	@mkdir -p $(OUT)
	cp $(APP)/build/app/outputs/bundle/release/app-release.aab $(AAB)
	@echo "Built $(AAB)"

install: apk ## Build the release APK and install it (DEVICE=id)
	adb $(if $(DEVICE),-s $(DEVICE)) install -r $(APK)

##@ Release

version: ## Show the version a build would get now
	@echo "$(VERSION) (code $(CODE))"

next-version: ## Show the next version (BUMP=minor CHANNEL=beta)
	@git fetch --quiet --tags
	@scripts/next_version.sh $(BUMP) $(CHANNEL)

release: ## Release from GitHub (BUMP=minor CHANNEL=beta NOTES="...")
	gh workflow run release.yml --ref main \
		-f bump="$(BUMP)" -f channel="$(CHANNEL)" -f notes="$(NOTES)"
	@echo "Started. Follow it with: gh run watch"

keystore: ## Create the key that signs releases (once; back it up)
	@test ! -e $(KEYSTORE) || { echo "$(KEYSTORE) already exists"; exit 1; }
	keytool -genkeypair -v -keystore $(KEYSTORE) -alias tritium \
		-keyalg RSA -keysize 4096 -validity 10000
	@echo
	@echo "Now create $(ANDROID)/key.properties with:"
	@echo "  storeFile=tritium-release.keystore"
	@echo "  storePassword=<the password you chose>"
	@echo "  keyAlias=tritium"
	@echo "  keyPassword=<the same password>"

signing-secrets: ## Store the signing key in the GitHub repository's secrets
	@test -f $(KEYSTORE) || { echo "Run 'make keystore' first"; exit 1; }
	base64 < $(KEYSTORE) | gh secret set ANDROID_KEYSTORE_BASE64
	@echo "Enter the password of the keystore:"
	gh secret set ANDROID_KEYSTORE_PASSWORD
