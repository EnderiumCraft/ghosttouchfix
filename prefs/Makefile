include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = TouchBlockerPrefs
TouchBlockerPrefs_FILES = TBRootListController.m
TouchBlockerPrefs_INSTALL_PATH = /Library/PreferenceBundles
TouchBlockerPrefs_FRAMEWORKS = UIKit
TouchBlockerPrefs_PRIVATE_FRAMEWORKS = Preferences
TouchBlockerPrefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk

internal-stage::
	$(ECHO_NOTHING)mkdir -p $(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences$(ECHO_END)
	$(ECHO_NOTHING)cp entry.plist $(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences/TouchBlocker.plist$(ECHO_END)
