#import "Headers/PSHeaders.h"
#import "Sources/PSPrefsManager.h"
#import "Sources/PSBackgrounder.h"
#import "Sources/PSPassthroughWindow.h"

#pragma mark - Keep Windowed Scenes Foregrounded

%hook FBScene

- (void)updateSettingsWithBlock:(void (^)(FBSMutableSceneSettings *settings))block {
    if ([PSPrefsManager sharedManager].enabled &&
        [[PSBackgrounder sharedInstance] isSceneIDWindowed:self.identifier]) {
        void (^wrappedBlock)(FBSMutableSceneSettings *) = ^(FBSMutableSceneSettings *settings) {
            if (block) block(settings);
            settings.foreground = YES;
            if ([settings isKindOfClass:NSClassFromString(@"UIMutableApplicationSceneSettings")]) {
                ((UIMutableApplicationSceneSettings *)settings).deactivationReasons = 0;
            }
        };
        %orig(wrappedBlock);
        return;
    }
    %orig;
}

%end

#pragma mark - Add "小窗打开" to Home Screen App Icon 3D Touch Menu

%hook SBIconView

- (NSArray<UIApplicationShortcutItem *> *)applicationShortcutItems {
    NSArray *origItems = %orig;
    if (![PSPrefsManager sharedManager].enabled) return origItems;

    SBIcon *icon = self.icon;
    if (!icon || ![icon isApplicationIcon]) return origItems;

    NSString *bundleID = [icon applicationBundleID];
    if (!bundleID.length) return origItems;

    UIApplicationShortcutIcon *shortcutIcon = [UIApplicationShortcutIcon iconWithSystemImageName:@"rectangle.inset.filled.and.person.filled"];
    UIApplicationShortcutItem *splitItem = [[UIApplicationShortcutItem alloc]
        initWithType:@"com.puresplit.openwindow"
        localizedTitle:@"小窗分屏打开"
        localizedSubtitle:nil
        icon:shortcutIcon
        userInfo:@{@"bundleIdentifier": bundleID}];

    NSMutableArray *items = origItems ? [origItems mutableCopy] : [NSMutableArray array];
    [items insertObject:splitItem atIndex:0];
    return items;
}

+ (void)activateShortcut:(UIApplicationShortcutItem *)item withBundleIdentifier:(NSString *)bundleID forIconView:(SBIconView *)iconView {
    if ([PSPrefsManager sharedManager].enabled && [item.type isEqualToString:@"com.puresplit.openwindow"]) {
        id rawID = item.userInfo[@"bundleIdentifier"];
        NSString *targetID = [(NSString *)rawID length] ? (NSString *)rawID : bundleID;
        if (targetID.length) {
            [[PSPassthroughWindow sharedWindow] openAppInWindow:targetID];
            return;
        }
    }
    %orig;
}

%end

%ctor {
    @autoreleasepool {
        [PSPrefsManager sharedManager];
    }
}
