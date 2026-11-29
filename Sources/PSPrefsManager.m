#import "PSPrefsManager.h"
#import <roothide.h>

static NSString *const kPrefsSuite = @"com.puresplit.tweak.prefs";
static NSString *const kPrefsChangedNotification = @"com.puresplit.tweak.prefs/ReloadPrefs";

@implementation PSPrefsManager

+ (instancetype)sharedManager {
    static PSPrefsManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

static void prefsChangedCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    [[PSPrefsManager sharedManager] reloadPreferences];
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [self reloadPreferences];
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            (__bridge const void *)self,
            prefsChangedCallback,
            (__bridge CFStringRef)kPrefsChangedNotification,
            NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately
        );
    }
    return self;
}

- (void)reloadPreferences {
    NSString *plistPath = jbroot(@"/var/mobile/Library/Preferences/com.puresplit.tweak.prefs.plist");
    NSDictionary *dict = [NSDictionary dictionaryWithContentsOfFile:plistPath];
    if (!dict) {
        dict = [[NSUserDefaults standardUserDefaults] persistentDomainForName:kPrefsSuite] ?: @{};
    }

    _enabled = dict[@"enabled"] ? [dict[@"enabled"] boolValue] : YES;
    _cornerRadius = dict[@"cornerRadius"] ? [dict[@"cornerRadius"] floatValue] : 18.0f;
    _edgeZoneSize = dict[@"edgeZoneSize"] ? [dict[@"edgeZoneSize"] floatValue] : 34.0f;
    _defaultWidthRatio = dict[@"defaultWidthRatio"] ? [dict[@"defaultWidthRatio"] floatValue] : 0.68f;
    _defaultAspectRatio = dict[@"defaultAspectRatio"] ? [dict[@"defaultAspectRatio"] floatValue] : 1.75f;
    _landscapeAspectRatio = dict[@"landscapeAspectRatio"] ? [dict[@"landscapeAspectRatio"] floatValue] : 1.7778f;
    _minimizedIconSize = dict[@"minimizedIconSize"] ? [dict[@"minimizedIconSize"] floatValue] : 56.0f;
    _hapticFeedback = dict[@"hapticFeedback"] ? [dict[@"hapticFeedback"] boolValue] : YES;
    _keepAliveInBackground = dict[@"keepAliveInBackground"] ? [dict[@"keepAliveInBackground"] boolValue] : YES;
    _killAppOnClose = dict[@"killAppOnClose"] ? [dict[@"killAppOnClose"] boolValue] : YES;
}

@end
