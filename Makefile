export TARGET = iphone:clang:latest:15.0
export ARCHS = arm64 arm64e
export THEOS_PACKAGE_SCHEME = roothide

INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = BallKeyMapper

BallKeyMapper_FILES = Tweak.xm \
	Sources/BKMConfig.m \
	Sources/BKMTouchInjector.m \
	Sources/BKMStick.m \
	Sources/BKMInput.m \
	Sources/BKMOverlay.m

BallKeyMapper_CFLAGS = -fobjc-arc
BallKeyMapper_FRAMEWORKS = UIKit IOKit
BallKeyMapper_LDFLAGS = -rpath @loader_path/.jbroot/usr/lib -rpath @loader_path/.jbroot/usr/lib/ellekit

include $(THEOS_MAKE_PATH)/tweak.mk
