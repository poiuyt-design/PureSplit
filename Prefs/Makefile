ARCHS = arm64e
TARGET := iphone:clang:latest:16.0
THEOS_PACKAGE_SCHEME = roothide

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = PureSplitPrefs
PureSplitPrefs_FILES = PSRootListController.m
PureSplitPrefs_FRAMEWORKS = UIKit
PureSplitPrefs_INSTALL_PATH = /Library/PreferenceBundles
PureSplitPrefs_CFLAGS = -fobjc-arc -Wno-error
PureSplitPrefs_LDFLAGS = -Wl,-undefined,dynamic_lookup

include $(THEOS_MAKE_PATH)/bundle.mk
