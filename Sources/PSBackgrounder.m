#import "PSBackgrounder.h"
#import "PSHeaders.h"
#import "PSPrefsManager.h"
#import <objc/runtime.h>

@interface PSBackgrounder ()
@property (nonatomic, strong) NSMutableSet<NSString *> *bundleIDs;
@property (nonatomic, strong) NSMutableSet<NSString *> *sceneIDs;
@property (nonatomic, strong) NSMutableDictionary<NSString *, id> *assertions;
@end

@implementation PSBackgrounder

+ (instancetype)sharedInstance {
    static PSBackgrounder *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _bundleIDs = [NSMutableSet set];
        _sceneIDs = [NSMutableSet set];
        _assertions = [NSMutableDictionary dictionary];
    }
    return self;
}

- (void)registerWindowedBundleID:(NSString *)bundleID sceneID:(NSString *)sceneID {
    if (!bundleID.length) return;
    @synchronized (self) {
        [self.bundleIDs addObject:bundleID];
        if (sceneID.length) {
            [self.sceneIDs addObject:sceneID];
        }
    }
    if ([PSPrefsManager sharedManager].keepAliveInBackground) {
        [self acquireAssertionForBundleID:bundleID];
    }
}

- (void)unregisterWindowedBundleID:(NSString *)bundleID {
    if (!bundleID.length) return;
    @synchronized (self) {
        [self.bundleIDs removeObject:bundleID];
        NSMutableSet *toRemove = [NSMutableSet set];
        for (NSString *sid in self.sceneIDs) {
            if ([sid containsString:bundleID]) {
                [toRemove addObject:sid];
            }
        }
        [self.sceneIDs minusSet:toRemove];
    }
    [self releaseAssertionForBundleID:bundleID];
}

- (BOOL)isBundleIDWindowed:(NSString *)bundleID {
    if (!bundleID.length) return NO;
    @synchronized (self) {
        return [self.bundleIDs containsObject:bundleID];
    }
}

- (BOOL)isSceneIDWindowed:(NSString *)sceneID {
    if (!sceneID.length) return NO;
    @synchronized (self) {
        if ([self.sceneIDs containsObject:sceneID]) return YES;
        for (NSString *bid in self.bundleIDs) {
            if ([sceneID containsString:bid]) return YES;
        }
        return NO;
    }
}

- (NSArray<NSString *> *)activeBundleIDs {
    @synchronized (self) {
        return [self.bundleIDs allObjects];
    }
}

- (void)acquireAssertionForBundleID:(NSString *)bundleID {
    if (self.assertions[bundleID]) return;

    SBApplication *app = [[NSClassFromString(@"SBApplicationController") sharedInstance] applicationWithBundleIdentifier:bundleID];
    int pid = app.processState.pid;
    if (pid <= 0) return;

    // Acquire BKSProcessAssertion dynamically to keep process active in background/windowed state
    Class bksClass = NSClassFromString(@"BKSProcessAssertion");
    if (bksClass) {
        id assertion = [bksClass alloc];
        SEL initSel = NSSelectorFromString(@"initWithPID:flags:reason:name:");
        if ([assertion respondsToSelector:initSel]) {
            // flags: 0xF (PreventTaskSuspend | PreventTaskThrottleDown | WantsForegroundResourcePriority | PreventIdleSleep)
            // reason: 10004 (Continuity / Background UI)
            NSMethodSignature *sig = [assertion methodSignatureForSelector:initSel];
            NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
            [inv setTarget:assertion];
            [inv setSelector:initSel];
            unsigned int flags = 0xF;
            unsigned int reason = 10004;
            NSString *name = [NSString stringWithFormat:@"com.puresplit.keepalive.%@", bundleID];
            [inv setArgument:&pid atIndex:2];
            [inv setArgument:&flags atIndex:3];
            [inv setArgument:&reason atIndex:4];
            [inv setArgument:&name atIndex:5];
            [inv invoke];
            id result = nil;
            [inv getReturnValue:&result];
            if (result) {
                self.assertions[bundleID] = result;
            }
        }
    }
}

- (void)releaseAssertionForBundleID:(NSString *)bundleID {
    id assertion = self.assertions[bundleID];
    if (assertion) {
        if ([assertion respondsToSelector:@selector(invalidate)]) {
            [assertion performSelector:@selector(invalidate)];
        }
        [self.assertions removeObjectForKey:bundleID];
    }
}

@end
