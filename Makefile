TARGET := iphone:clang:16.5:9.0
ARCHS = armv7
SDKVERSION = 16.5
THEOS_PLATFORM_DEB_COMPRESSION_TYPE = gzip
INSTALL_TARGET_PROCESSES = TubePod
TARGET_PRIVATE_FRAMEWORK_PATH = $(THEOS)/sdks/iPhoneOS16.5.sdk/System/Library/Frameworks

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = TubePod
TubePod_FILES = Sources/main.m Sources/TPAppDelegate.m Sources/TPHomeViewController.m Sources/TPBrowseViewController.m Sources/TPPlayerViewController.m Sources/TPYouTubeLink.m Sources/TPYouTubeAPIClient.m Sources/TPVideoTableViewCell.m Sources/YTPlayerView.m
TubePod_FRAMEWORKS = UIKit WebKit CoreGraphics QuartzCore
TubePod_RESOURCE_DIRS = Resources
TubePod_CFLAGS = -fobjc-arc -fblocks -Wno-deprecated-declarations -ISources -F$(SYSROOT)/System/Library/Frameworks
TubePod_LDFLAGS = -F$(SYSROOT)/System/Library/Frameworks

include $(THEOS_MAKE_PATH)/application.mk

after-stage::
	@chmod 644 "$(THEOS_STAGING_DIR)/Applications/TubePod.app/Info.plist"
	@python3 "$(THEOS_PROJECT_DIR)/scripts/configure_youtube_api_key.py" "$(THEOS_STAGING_DIR)/Applications/TubePod.app/Info.plist"
	@python3 "$(THEOS_PROJECT_DIR)/scripts/validate_tubepod.py" "$(THEOS_STAGING_DIR)/Applications/TubePod.app"

after-package::
	@python3 "$(THEOS_PROJECT_DIR)/scripts/validate_tubepod.py" "$(__THEOS_LAST_PACKAGE_FILENAME)"
