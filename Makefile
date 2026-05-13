APP_NAME := VoiceInput
BUILD_DIR := .build
APP_BUNDLE := $(BUILD_DIR)/$(APP_NAME).app
EXECUTABLE := $(BUILD_DIR)/release/$(APP_NAME)
IDENTITY := -

.PHONY: build run install clean

build:
	swift build -c release
	@mkdir -p "$(APP_BUNDLE)/Contents/MacOS"
	@mkdir -p "$(APP_BUNDLE)/Contents/Resources"
	@cp "$(EXECUTABLE)" "$(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)"
	@cp Sources/Info.plist "$(APP_BUNDLE)/Contents/Info.plist"
	@codesign --force --sign $(IDENTITY) \
		--entitlements entitlements.plist \
		--deep "$(APP_BUNDLE)"
	@echo "Built $(APP_BUNDLE)"

run: build
	@open "$(APP_BUNDLE)"

install: build
	@rm -rf "/Applications/$(APP_NAME).app"
	@cp -R "$(APP_BUNDLE)" "/Applications/$(APP_NAME).app"
	@echo "Installed to /Applications/$(APP_NAME).app"

clean:
	swift package clean
	rm -rf "$(APP_BUNDLE)"
