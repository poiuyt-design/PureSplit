#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

@interface UIImage (PrivateIcon)
+ (UIImage *)_applicationIconImageForBundleIdentifier:(NSString *)bundleIdentifier format:(int)format scale:(CGFloat)scale;
@end

@interface FBSSceneSettings : NSObject <NSCopying, NSMutableCopying>
@property (nonatomic, assign, readonly) CGRect frame;
@property (nonatomic, assign, readonly) UIInterfaceOrientation interfaceOrientation;
@property (nonatomic, assign, readonly, getter=isForeground) BOOL foreground;
@end

@interface FBSMutableSceneSettings : FBSSceneSettings
@property (nonatomic, assign) CGRect frame;
@property (nonatomic, assign) UIInterfaceOrientation interfaceOrientation;
@property (nonatomic, assign, getter=isForeground) BOOL foreground;
@end

@interface UIMutableApplicationSceneSettings : FBSMutableSceneSettings
@property (nonatomic, assign) NSUInteger deactivationReasons;
@property (nonatomic, assign) BOOL deviceOrientationEventsEnabled;
@property (nonatomic, assign) NSInteger userInterfaceStyle;
@end

@protocol UIScenePresenter <NSObject>
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly) UIView *presentationView;
@property (nonatomic, readonly, getter=isActive) BOOL active;
- (void)activate;
- (void)deactivate;
- (void)invalidate;
@end

@interface UIScenePresentationManager : NSObject
- (id<UIScenePresenter>)createPresenterWithIdentifier:(NSString *)identifier;
- (id<UIScenePresenter>)createPresenterWithIdentifier:(NSString *)identifier priority:(NSInteger)priority;
@end

@interface FBScene : NSObject
@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, strong, readonly) FBSSceneSettings *settings;
@property (nonatomic, strong, readonly) UIScenePresentationManager *uiPresentationManager;
- (void)updateSettingsWithBlock:(void (^)(FBSMutableSceneSettings *settings))block;
- (void)updateSettingsWithTransitionBlock:(id (^)(FBSMutableSceneSettings *settings))block;
@end

@interface FBSceneManager : NSObject
+ (instancetype)sharedInstance;
- (NSArray<FBScene *> *)scenes;
- (FBScene *)sceneWithIdentifier:(NSString *)identifier;
@end

@interface SBApplicationInfo : NSObject
@property (nonatomic, copy, readonly) NSString *bundleIdentifier;
@property (nonatomic, copy, readonly) NSString *displayName;
@end

@interface SBApplicationProcessState : NSObject
@property (nonatomic, readonly) int pid;
@property (nonatomic, readonly, getter=isRunning) BOOL running;
@end

@interface SBApplication : NSObject
@property (nonatomic, copy, readonly) NSString *bundleIdentifier;
@property (nonatomic, copy, readonly) NSString *displayName;
@property (nonatomic, strong, readonly) SBApplicationInfo *info;
@property (nonatomic, strong, readonly) SBApplicationProcessState *processState;
@end

@interface SBApplicationController : NSObject
+ (instancetype)sharedInstance;
- (SBApplication *)applicationWithBundleIdentifier:(NSString *)bundleIdentifier;
@end

@interface SBMainWorkspace : NSObject
+ (instancetype)sharedInstance;
- (BOOL)requestTransitionWithOptions:(NSUInteger)options builder:(void (^)(id builder))builder validator:(id)validator;
@end

@interface FBSystemService : NSObject
+ (instancetype)sharedInstance;
- (void)openApplication:(NSString *)bundleID withOptions:(NSDictionary *)options completion:(void (^)(NSError *error))completion;
- (void)terminateApplication:(NSString *)bundleID forReason:(NSInteger)reason andReport:(BOOL)report withDescription:(NSString *)description completion:(void (^)(BOOL success))completion;
@end

@interface SBIcon : NSObject
- (NSString *)applicationBundleID;
- (BOOL)isApplicationIcon;
@end

@interface SBIconView : UIView
@property (nonatomic, strong) SBIcon *icon;
- (NSArray<UIApplicationShortcutItem *> *)applicationShortcutItems;
@end

@interface SpringBoard : UIApplication
- (void)_relaunchSpringBoardNow;
@end
