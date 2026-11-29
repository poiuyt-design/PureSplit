#import <UIKit/UIKit.h>
#import "PSHeaders.h"

@interface PSFloatingWindowView : UIView
@property (nonatomic, copy, readonly) NSString *bundleIdentifier;
@property (nonatomic, assign, readonly) BOOL isMinimized;
@property (nonatomic, assign, readonly) BOOL isLandscape;

- (instancetype)initWithBundleIdentifier:(NSString *)bundleID scene:(FBScene *)scene;
- (void)restoreFromMinimizedIcon;
@end
