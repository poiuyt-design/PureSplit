#import <UIKit/UIKit.h>

@class PSFloatingWindowView;

@interface PSPassthroughWindow : UIWindow
+ (instancetype)sharedWindow;
- (void)openAppInWindow:(NSString *)bundleID;
- (void)removeWindowView:(PSFloatingWindowView *)windowView;
- (void)bringWindowToFront:(PSFloatingWindowView *)windowView;
@end
