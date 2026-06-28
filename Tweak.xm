#import <UIKit/UIKit.h>

static BOOL    gEnabled;
static BOOL    gShowOverlay;
static CGRect  gDeadZone;
static UIView *gOverlay;

static UIWindow *activeKeyWindow(UIApplication *app) {
    // Scene-based поиск (iOS 13+), без устаревших -windows / -keyWindow
    for (UIScene *scene in app.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        UIWindowScene *ws = (UIWindowScene *)scene;
        for (UIWindow *w in ws.windows) {
            if (w.isKeyWindow) return w;
        }
    }
    return nil;
}

static void updateOverlay() {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIApplication *app = UIApplication.sharedApplication;
        if (!app) return;                       // процесс без UIApplication (часть демонов)

        UIWindow *kw = activeKeyWindow(app);

        if (gShowOverlay && gEnabled && kw) {
            if (!gOverlay) {
                gOverlay = [[UIView alloc] init];
                gOverlay.userInteractionEnabled = NO;   // оверлей не ловит касания
                gOverlay.backgroundColor = [UIColor colorWithRed:1 green:0 blue:0 alpha:0.3];
                gOverlay.layer.borderColor = UIColor.redColor.CGColor;
                gOverlay.layer.borderWidth = 1.0;
            }
            gOverlay.frame = gDeadZone;
            [kw addSubview:gOverlay];
            [kw bringSubviewToFront:gOverlay];
        } else {
            [gOverlay removeFromSuperview];
            gOverlay = nil;
        }
    });
}

static void loadPrefs() {
    CFStringRef appID = CFSTR("com.yourname.touchblocker");
    NSDictionary *prefs = nil;
    CFArrayRef keys = CFPreferencesCopyKeyList(appID, kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    if (keys) {
        prefs = (__bridge_transfer NSDictionary *)
            CFPreferencesCopyMultiple(keys, appID, kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
        CFRelease(keys);
    }

    gEnabled     = prefs[@"Enabled"]     ? [prefs[@"Enabled"] boolValue]     : YES;
    gShowOverlay = prefs[@"ShowOverlay"] ? [prefs[@"ShowOverlay"] boolValue] : NO;

    CGFloat x = prefs[@"X"]      ? [prefs[@"X"] floatValue]      : 0;
    CGFloat y = prefs[@"Y"]      ? [prefs[@"Y"] floatValue]      : 0;
    CGFloat w = prefs[@"Width"]  ? [prefs[@"Width"] floatValue]  : 120;
    CGFloat h = prefs[@"Height"] ? [prefs[@"Height"] floatValue] : 120;
    gDeadZone = CGRectMake(x, y, w, h);

    updateOverlay();
}

%hook UIWindow
- (void)sendEvent:(UIEvent *)event {
    if (gEnabled && event.type == UIEventTypeTouches) {
        NSSet<UITouch *> *touches = [event allTouches];
        if (touches.count > 0) {
            BOOL allInside = YES;
            for (UITouch *t in touches) {
                CGPoint p = [t locationInView:nil];
                if (!CGRectContainsPoint(gDeadZone, p)) { allInside = NO; break; }
            }
            if (allInside) return;
        }
    }
    %orig;
}
%end

%ctor {
    loadPrefs();
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL, (CFNotificationCallback)loadPrefs,
        CFSTR("com.yourname.touchblocker/prefsChanged"),
        NULL, CFNotificationSuspensionBehaviorCoalesce);
}
