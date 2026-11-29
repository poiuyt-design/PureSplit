ARCHS = arm64e
TARGET := iphone:clang:latest:16.0
THEOS_PACKAGE_SCHEME = roothide

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = PureSplit
PureSplit_FILES = Tweak.x \
	Sources/PSPrefsManager.m \
	Sources/PSBackgrounder.m \
	Sources/PSSceneHelper.m \
	Sources/PSPassthroughWindow.m \
	Sources/PSFloatingWindowView.m

PureSplit_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-error -IHeaders -ISources
PureSplit_FRAMEWORKS = UIKit CoreGraphics QuartzCore Foundation
PureSplit_LDFLAGS = -Wl,-undefined,dynamic_lookup

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
