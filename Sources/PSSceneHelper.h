#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "PSHeaders.h"

@interface PSSceneHelper : NSObject
+ (FBScene *)sceneForBundleIdentifier:(NSString *)bundleID;
+ (void)launchBundleIDForWindow:(NSString *)bundleID completion:(void (^)(FBScene *scene))completion;
+ (void)updateScene:(FBScene *)scene frame:(CGRect)frame orientation:(UIInterfaceOrientation)orientation foreground:(BOOL)foreground;
+ (void)restoreBundleIDToFullscreen:(NSString *)bundleID;
+ (void)closeBundleID:(NSString *)bundleID terminateApp:(BOOL)terminate;
@end
