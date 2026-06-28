export THEOS_PACKAGE_SCHEME = rootless   # закомментируй для rootful (unc0ver/checkra1n)

include $(THEOS)/makefiles/common.mk
export ARCHS  = arm64 arm64e
export TARGET = iphone:clang:latest:15.0

SUBPROJECTS += prefs

TWEAK_NAME = TouchBlocker
TouchBlocker_FILES = Tweak.xm
TouchBlocker_CFLAGS = -fobjc-arc -Wno-error=deprecated-declarations

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk

after-install::
	install.exec "killall -9 SpringBoard"
