TARGET := iphone:clang:latest:14.0
INSTALL_TARGET_PROCESSES = LiveContainer
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = LCBG-Tweak
LCBG-Tweak_FILES = Tweak.xm
LCBG-Tweak_FRAMEWORKS = UIKit
LCBG-Tweak_CFLAGS = -fobjc-arc
include $(THEOS_MAKE_PATH)/tweak.mk
