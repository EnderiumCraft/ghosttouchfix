#import <UIKit/UIKit.h>

#define MAX_ZONES 2

typedef struct {
    BOOL   enabled;
    CGRect rect;
} TBZone;

static BOOL    gEnabled;
static BOOL    gShowOverlay;
static TBZone  gZones[MAX_ZONES];
static UIView *gOverlays[MAX_ZONES];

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

static BOOL pointBlocked(CGPoint p) {
    for (int i = 0; i < MAX_ZONES; i++) {
        if (gZones[i].enabled && CGRectContainsPoint(gZones[i].rect, p)) return YES;
    }
    return NO;
}

static void updateOverlay() {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIApplication *app = UIApplication.sharedApplication;
        if (!app) return;                       // процесс без UIApplication (часть демонов)
        UIWindow *kw = activeKeyWindow(app);

        for (int i = 0; i < MAX_ZONES; i++) {
            BOOL show = gShowOverlay && gEnabled && gZones[i].enabled && kw;
            if (show) {
                if (!gOverlays[i]) {
                    UIView *v = [[UIView alloc] init];
                    v.userInteractionEnabled = NO;   // оверлей не ловит касания
                    v.backgroundColor = [UIColor colorWithRed:1 green:0 blue:0 alpha:0.3];
                    v.layer.borderColor = UIColor.redColor.CGColor;
                    v.layer.borderWidth = 1.0;
                    gOverlays[i] = v;
                }
                gOverlays[i].frame = gZones[i].rect;
                [kw addSubview:gOverlays[i]];
                [kw bringSubviewToFront:gOverlays[i]];
            } else {
                [gOverlays[i] removeFromSuperview];
                gOverlays[i] = nil;
            }
        }
    });
}

static float prefFloat(NSDictionary *p, NSString *key, float def) {
    return p[key] ? [p[key] floatValue] : def;
}
static BOOL prefBool(NSDictionary *p, NSString *key, BOOL def) {
    return p[key] ? [p[key] boolValue] : def;
}

static void loadPrefs() {
    CFStringRef appID = CFSTR("com.yourname.touchblocker");
    NSDictionary *p = nil;
    CFArrayRef keys = CFPreferencesCopyKeyList(appID, kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    if (keys) {
        p = (__bridge_transfer NSDictionary *)
            CFPreferencesCopyMultiple(keys, appID, kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
        CFRelease(keys);
    }

    gEnabled     = prefBool(p, @"Enabled", YES);
    gShowOverlay = prefBool(p, @"ShowOverlay", NO);

    // Зона 1 — маленький квадрат СЛЕВА от notch, у самой верхней кромки
    gZones[0].enabled = prefBool(p, @"Zone1Enabled", YES);
    gZones[0].rect = CGRectMake(prefFloat(p, @"Z1X", 80),  prefFloat(p, @"Z1Y", 0),
                                prefFloat(p, @"Z1W", 40),   prefFloat(p, @"Z1H", 14));

    // Зона 2 — маленький квадрат СПРАВА от notch, у самой верхней кромки
    gZones[1].enabled = prefBool(p, @"Zone2Enabled", YES);
    gZones[1].rect = CGRectMake(prefFloat(p, @"Z2X", 255), prefFloat(p, @"Z2Y", 0),
                                prefFloat(p, @"Z2W", 40),   prefFloat(p, @"Z2H", 14));

    updateOverlay();
}

%hook UIWindow
- (void)sendEvent:(UIEvent *)event {
    if (gEnabled && event.type == UIEventTypeTouches) {
        NSSet<UITouch *> *touches = [event allTouches];
        if (touches.count > 0) {
            BOOL allBlocked = YES;
            for (UITouch *t in touches) {
                if (!pointBlocked([t locationInView:nil])) { allBlocked = NO; break; }
            }
            if (allBlocked) return;   // все касания в мёртвых зонах — игнорируем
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
