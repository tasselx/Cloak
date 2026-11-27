APP_NAME      ?= Cloak
PROJECT       ?= Cloak.xcodeproj
SCHEME        ?= Cloak
CONFIGURATION ?= Release

VERSION := $(shell sed -n 's/.*MARKETING_VERSION:[[:space:]]*"\([^"]*\)".*/\1/p' project.yml | head -n 1)
ifeq ($(strip $(VERSION)),)
VERSION := 0.1.0
endif

BUILD_DIR := build
APP_PATH  := $(BUILD_DIR)/Build/Products/$(CONFIGURATION)/$(APP_NAME).app
DIST_DIR  := dist
DMG_PATH  := $(DIST_DIR)/$(APP_NAME)-$(VERSION).dmg
STAGING   := $(BUILD_DIR)/dmg

.PHONY: all app dmg project clean

all: dmg

# 以 Universal（arm64 + x86_64）方式编译 Release 版本
app:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) \
		-configuration $(CONFIGURATION) \
		-derivedDataPath $(BUILD_DIR) \
		ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
		CODE_SIGN_IDENTITY="-" CODE_SIGN_STYLE=Manual \
		build
	@lipo -archs "$(APP_PATH)/Contents/MacOS/$(APP_NAME)"

# 生成带 /Applications 快捷方式的 dmg
dmg: app
	@rm -rf "$(STAGING)" "$(DMG_PATH)"
	@mkdir -p "$(STAGING)" "$(DIST_DIR)"
	ditto "$(APP_PATH)" "$(STAGING)/$(APP_NAME).app"
	ln -s /Applications "$(STAGING)/Applications"
	hdiutil create -volname "$(APP_NAME)" -srcfolder "$(STAGING)" \
		-ov -format UDZO "$(DMG_PATH)"
	@rm -rf "$(STAGING)"
	@echo "生成完成: $(DMG_PATH)"

# 修改 project.yml 后重新生成 Xcode 工程
project:
	xcodegen generate

clean:
	rm -rf "$(BUILD_DIR)" "$(DIST_DIR)"