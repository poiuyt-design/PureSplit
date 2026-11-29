#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@interface PSPrefsManager : NSObject
@property (nonatomic, assign, readonly) BOOL enabled;
@property (nonatomic, assign, readonly) CGFloat cornerRadius;
@property (nonatomic, assign, readonly) CGFloat edgeZoneSize;
@property (nonatomic, assign, readonly) CGFloat defaultWidthRatio;
@property (nonatomic, assign, readonly) CGFloat defaultAspectRatio;
@property (nonatomic, assign, readonly) CGFloat landscapeAspectRatio;
@property (nonatomic, assign, readonly) CGFloat minimizedIconSize;
@property (nonatomic, assign, readonly) BOOL hapticFeedback;
@property (nonatomic, assign, readonly) BOOL keepAliveInBackground;
@property (nonatomic, assign, readonly) BOOL killAppOnClose;

+ (instancetype)sharedManager;
- (void)reloadPreferences;
@end
