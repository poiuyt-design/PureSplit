#import <Foundation/Foundation.h>

@interface PSBackgrounder : NSObject
+ (instancetype)sharedInstance;
- (void)registerWindowedBundleID:(NSString *)bundleID sceneID:(NSString *)sceneID;
- (void)unregisterWindowedBundleID:(NSString *)bundleID;
- (BOOL)isBundleIDWindowed:(NSString *)bundleID;
- (BOOL)isSceneIDWindowed:(NSString *)sceneID;
- (NSArray<NSString *> *)activeBundleIDs;
@end
