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

PureSplit_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -IHeaders -ISources
PureSplit_FRAMEWORKS = UIKit CoreGraphics QuartzCore Foundation
PureSplit_PRIVATE_FRAMEWORKS = FrontBoardServices RunningBoardServices AssertionServices BackBoardServices

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
