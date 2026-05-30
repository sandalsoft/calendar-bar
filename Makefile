PROJECT := CalBar.xcodeproj
SCHEME := CalBar
CONFIG ?= Debug
DESTINATION ?= platform=macOS
DERIVED_DATA := $(CURDIR)/.build/DerivedData
APP_PATH := $(DERIVED_DATA)/Build/Products/$(CONFIG)/CalBar.app
XCODEBUILD := xcodebuild -project "$(PROJECT)" -scheme "$(SCHEME)" -configuration "$(CONFIG)" -destination "$(DESTINATION)" -derivedDataPath "$(DERIVED_DATA)"

.PHONY: help build release test clean run open kill app-path reset-calendar-permissions

help:
	@printf "CalBar CLI build system\n\n"
	@printf "Targets:\n"
	@printf "  make build                      Build CalBar (Debug by default)\n"
	@printf "  make release                    Build CalBar with CONFIG=Release\n"
	@printf "  make test                       Run unit tests\n"
	@printf "  make run                        Build and launch CalBar\n"
	@printf "  make open                       Open the Xcode project\n"
	@printf "  make kill                       Quit any running CalBar process\n"
	@printf "  make app-path                   Print the built .app path\n"
	@printf "  make clean                      Remove CLI build products\n"
	@printf "  make reset-calendar-permissions Reset CalBar calendar TCC prompt\n\n"
	@printf "Variables:\n"
	@printf "  CONFIG=Debug|Release            Build configuration (default: Debug)\n"
	@printf "  DESTINATION='platform=macOS'     xcodebuild destination\n"

build:
	$(XCODEBUILD) build

release:
	$(MAKE) build CONFIG=Release

test:
	$(XCODEBUILD) test

run: build
	@open "$(APP_PATH)"

open:
	open "$(PROJECT)"

kill:
	@osascript -e 'tell application "CalBar" to quit' >/dev/null 2>&1 || true
	@pkill -x CalBar >/dev/null 2>&1 || true

app-path:
	@printf "%s\n" "$(APP_PATH)"

clean:
	rm -rf "$(CURDIR)/.build"

reset-calendar-permissions:
	tccutil reset Calendar com.eric.CalBar
