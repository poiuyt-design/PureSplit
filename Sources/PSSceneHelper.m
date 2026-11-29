#import "PSSceneHelper.h"
#import "PSBackgrounder.h"

@implementation PSSceneHelper

+ (FBScene *)sceneForBundleIdentifier:(NSString *)bundleID {
    if (!bundleID.length) return nil;
    FBSceneManager *manager = [NSClassFromString(@"FBSceneManager") sharedInstance];
    for (FBScene *scene in [manager scenes]) {
        if ([scene.identifier containsString:bundleID] &&
            ![scene.identifier containsString:@"SBMainScene"] &&
            ![scene.identifier containsString:@"Banner"] &&
            ![scene.identifier containsString:@"Overlay"]) {
            return scene;
        }
    }
    return nil;
}

+ (void)launchBundleIDForWindow:(NSString *)bundleID completion:(void (^)(FBScene *scene))completion {
    FBScene *existing = [self sceneForBundleIdentifier:bundleID];
    if (existing) {
        [[PSBackgrounder sharedInstance] registerWindowedBundleID:bundleID sceneID:existing.identifier];
        if (completion) completion(existing);
        return;
    }

    // Launch app silently/quickly and poll for its FBScene
    FBSystemService *sys = [NSClassFromString(@"FBSystemService") sharedInstance];
    NSDictionary *options = @{
        @"__ActivateSuspended": @YES
    };
    [sys openApplication:bundleID withOptions:options completion:^(NSError *error) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            FBScene *scene = [self sceneForBundleIdentifier:bundleID];
            if (scene) {
                [[PSBackgrounder sharedInstance] registerWindowedBundleID:bundleID sceneID:scene.identifier];
                if (completion) completion(scene);
            } else {
                // Retry once more for cold-launching heavy apps
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.65 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    FBScene *retryScene = [self sceneForBundleIdentifier:bundleID];
                    if (retryScene) {
                        [[PSBackgrounder sharedInstance] registerWindowedBundleID:bundleID sceneID:retryScene.identifier];
                    }
                    if (completion) completion(retryScene);
                });
            }
        });
    }];
}

+ (void)updateScene:(FBScene *)scene frame:(CGRect)frame orientation:(UIInterfaceOrientation)orientation foreground:(BOOL)foreground {
    if (!scene) return;
    [scene updateSettingsWithBlock:^(FBSMutableSceneSettings *settings) {
        settings.frame = frame;
        settings.interfaceOrientation = orientation;
        settings.foreground = foreground;
        if ([settings isKindOfClass:NSClassFromString(@"UIMutableApplicationSceneSettings")]) {
            UIMutableApplicationSceneSettings *appSettings = (UIMutableApplicationSceneSettings *)settings;
            appSettings.deactivationReasons = 0;
            appSettings.deviceOrientationEventsEnabled = NO;
        }
    }];
}

+ (void)restoreBundleIDToFullscreen:(NSString *)bundleID {
    if (!bundleID.length) return;
    [[PSBackgrounder sharedInstance] unregisterWindowedBundleID:bundleID];
    FBScene *scene = [self sceneForBundleIdentifier:bundleID];
    if (scene) {
        CGRect screenBounds = [UIScreen mainScreen].bounds;
        [self updateScene:scene frame:screenBounds orientation:UIInterfaceOrientationPortrait foreground:YES];
    }
    FBSystemService *sys = [NSClassFromString(@"FBSystemService") sharedInstance];
    [sys openApplication:bundleID withOptions:nil completion:nil];
}

+ (void)closeBundleID:(NSString *)bundleID terminateApp:(BOOL)terminate {
    if (!bundleID.length) return;
    [[PSBackgrounder sharedInstance] unregisterWindowedBundleID:bundleID];
    FBScene *scene = [self sceneForBundleIdentifier:bundleID];
    if (scene) {
        [self updateScene:scene frame:[UIScreen mainScreen].bounds orientation:UIInterfaceOrientationPortrait foreground:NO];
    }
    if (terminate) {
        FBSystemService *sys = [NSClassFromString(@"FBSystemService") sharedInstance];
        [sys terminateApplication:bundleID forReason:1 andReport:NO withDescription:@"PureSplit Closed" completion:nil];
    }
}

@end
