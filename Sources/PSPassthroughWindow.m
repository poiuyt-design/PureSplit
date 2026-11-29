#import "PSPassthroughWindow.h"
#import "PSFloatingWindowView.h"
#import "PSSceneHelper.h"
#import "PSPrefsManager.h"

@interface PSPassthroughWindow ()
@property (nonatomic, strong) NSMutableDictionary<NSString *, PSFloatingWindowView *> *activeWindows;
@end

@implementation PSPassthroughWindow

+ (instancetype)sharedWindow {
    static PSPassthroughWindow *window = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        UIWindowScene *targetScene = nil;
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]] &&
                scene.activationState == UISceneActivationStateForegroundActive) {
                targetScene = (UIWindowScene *)scene;
                break;
            }
        }
        if (targetScene) {
            window = [[self alloc] initWithWindowScene:targetScene];
        } else {
            window = [[self alloc] initWithFrame:[UIScreen mainScreen].bounds];
        }
        window.windowLevel = UIWindowLevelStatusBar - 1;
        window.backgroundColor = [UIColor clearColor];
        window.hidden = NO;
        window.rootViewController = [[UIViewController alloc] init];
        window.rootViewController.view.backgroundColor = [UIColor clearColor];
    });
    return window;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _activeWindows = [NSMutableDictionary dictionary];
    }
    return self;
}

- (instancetype)initWithWindowScene:(UIWindowScene *)windowScene {
    self = [super initWithWindowScene:windowScene];
    if (self) {
        _activeWindows = [NSMutableDictionary dictionary];
    }
    return self;
}

// Pass through touches outside active floating windows/icons
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (hit == self || hit == self.rootViewController.view) {
        return nil;
    }
    return hit;
}

- (void)openAppInWindow:(NSString *)bundleID {
    if (![PSPrefsManager sharedManager].enabled || !bundleID.length) return;

    PSFloatingWindowView *existing = self.activeWindows[bundleID];
    if (existing) {
        if (existing.isMinimized) {
            [existing restoreFromMinimizedIcon];
        }
        [self bringWindowToFront:existing];
        return;
    }

    [PSSceneHelper launchBundleIDForWindow:bundleID completion:^(FBScene *scene) {
        if (!scene) return;
        PSFloatingWindowView *winView = [[PSFloatingWindowView alloc] initWithBundleIdentifier:bundleID scene:scene];
        self.activeWindows[bundleID] = winView;
        [self.rootViewController.view addSubview:winView];
        [self bringWindowToFront:winView];
    }];
}

- (void)removeWindowView:(PSFloatingWindowView *)windowView {
    if (!windowView) return;
    [self.activeWindows removeObjectForKey:windowView.bundleIdentifier];
    [windowView removeFromSuperview];
}

- (void)bringWindowToFront:(PSFloatingWindowView *)windowView {
    if (!windowView) return;
    [self.rootViewController.view bringSubviewToFront:windowView];
}

@end
