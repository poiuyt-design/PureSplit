#import "PSFloatingWindowView.h"
#import "PSPrefsManager.h"
#import "PSSceneHelper.h"
#import "PSPassthroughWindow.h"

@interface PSFloatingWindowView ()
@property (nonatomic, copy, readwrite) NSString *bundleIdentifier;
@property (nonatomic, strong) FBScene *scene;
@property (nonatomic, strong) id<UIScenePresenter> presenter;
@property (nonatomic, strong) UIView *contentContainer;
@property (nonatomic, strong) UIImageView *minimizedIconView;

// Six invisible edge/corner gesture zones (zero visible buttons)
@property (nonatomic, strong) UIView *topLeftCloseZone;
@property (nonatomic, strong) UIView *topCenterMaxZone;
@property (nonatomic, strong) UIView *topRightDragZone;
@property (nonatomic, strong) UIView *bottomLeftRotateZone;
@property (nonatomic, strong) UIView *bottomCenterMinZone;
@property (nonatomic, strong) UIView *bottomRightResizeZone;

@property (nonatomic, assign, readwrite) BOOL isMinimized;
@property (nonatomic, assign, readwrite) BOOL isLandscape;
@property (nonatomic, assign) CGRect savedExpandedFrame;

// Gesture tracking state
@property (nonatomic, assign) CGPoint dragStartPoint;
@property (nonatomic, assign) CGRect dragStartFrame;
@property (nonatomic, assign) CGFloat resizeAspectRatio;
@property (nonatomic, assign) BOOL isDraggingWindow;
@property (nonatomic, assign) BOOL isResizingWindow;
@end

@implementation PSFloatingWindowView

- (instancetype)initWithBundleIdentifier:(NSString *)bundleID scene:(FBScene *)scene {
    PSPrefsManager *prefs = [PSPrefsManager sharedManager];
    CGRect screen = [UIScreen mainScreen].bounds;
    CGFloat w = round(screen.size.width * prefs.defaultWidthRatio);
    CGFloat h = round(w * prefs.defaultAspectRatio);
    CGRect initialFrame = CGRectMake(
        round((screen.size.width - w) * 0.5),
        round((screen.size.height - h) * 0.45),
        w,
        h
    );

    self = [super initWithFrame:initialFrame];
    if (self) {
        _bundleIdentifier = [bundleID copy];
        _scene = scene;
        _savedExpandedFrame = initialFrame;
        _isMinimized = NO;
        _isLandscape = NO;

        self.backgroundColor = [UIColor blackColor];
        self.layer.cornerRadius = prefs.cornerRadius;
        self.layer.masksToBounds = NO;
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.35f;
        self.layer.shadowRadius = 16.0f;
        self.layer.shadowOffset = CGSizeMake(0, 8);

        [self setupContentContainer];
        [self setupScenePresenter];
        [self setupGestureZones];
        [self setupMinimizedIconView];
        [self syncSceneToCurrentFrame];
    }
    return self;
}

- (void)setupContentContainer {
    PSPrefsManager *prefs = [PSPrefsManager sharedManager];
    _contentContainer = [[UIView alloc] initWithFrame:self.bounds];
    _contentContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _contentContainer.layer.cornerRadius = prefs.cornerRadius;
    _contentContainer.clipsToBounds = YES;
    [self addSubview:_contentContainer];
}

- (void)setupScenePresenter {
    if (!self.scene) return;
    self.presenter = [self.scene.uiPresentationManager createPresenterWithIdentifier:
        [NSString stringWithFormat:@"PureSplit-%@", self.bundleIdentifier]];
    [self.presenter activate];

    UIView *presentationView = self.presenter.presentationView;
    presentationView.frame = self.contentContainer.bounds;
    presentationView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.contentContainer addSubview:presentationView];
}

- (void)setupMinimizedIconView {
    CGFloat iconSize = [PSPrefsManager sharedManager].minimizedIconSize;
    _minimizedIconView = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, iconSize, iconSize)];
    _minimizedIconView.contentMode = UIViewContentModeScaleAspectFill;
    _minimizedIconView.layer.cornerRadius = iconSize * 0.225f;
    _minimizedIconView.clipsToBounds = YES;
    _minimizedIconView.userInteractionEnabled = YES;
    _minimizedIconView.hidden = YES;

    UIImage *appIcon = [UIImage _applicationIconImageForBundleIdentifier:self.bundleIdentifier
                                                                  format:2
                                                                   scale:[UIScreen mainScreen].scale];
    _minimizedIconView.image = appIcon;

    UITapGestureRecognizer *restoreTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(restoreFromMinimizedIcon)];
    [_minimizedIconView addGestureRecognizer:restoreTap];

    UIPanGestureRecognizer *iconPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleMinimizedIconPan:)];
    [_minimizedIconView addGestureRecognizer:iconPan];

    [self addSubview:_minimizedIconView];
}

- (UIView *)createInvisibleZone {
    UIView *zone = [[UIView alloc] initWithFrame:CGRectZero];
    zone.backgroundColor = [UIColor clearColor];
    zone.userInteractionEnabled = YES;
    return zone;
}

- (void)setupGestureZones {
    // 1. Top-Left: Tap to Close App
    _topLeftCloseZone = [self createInvisibleZone];
    UITapGestureRecognizer *closeTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTopLeftClose)];
    [_topLeftCloseZone addGestureRecognizer:closeTap];
    [self addSubview:_topLeftCloseZone];

    // 2. Top-Center: Tap to Maximize / Restore Fullscreen
    _topCenterMaxZone = [self createInvisibleZone];
    UITapGestureRecognizer *maxTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTopMaximize)];
    [_topCenterMaxZone addGestureRecognizer:maxTap];
    [self addSubview:_topCenterMaxZone];

    // 3. Top-Right: Long-Press + Drag to Move Window
    _topRightDragZone = [self createInvisibleZone];
    UILongPressGestureRecognizer *dragLongPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleTopRightLongPressDrag:)];
    dragLongPress.minimumPressDuration = 0.22;
    dragLongPress.allowableMovement = 1000.0;
    [_topRightDragZone addGestureRecognizer:dragLongPress];
    [self addSubview:_topRightDragZone];

    // 4. Bottom-Left: Tap to Toggle Landscape Window
    _bottomLeftRotateZone = [self createInvisibleZone];
    UITapGestureRecognizer *rotateTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBottomLeftLandscapeToggle)];
    [_bottomLeftRotateZone addGestureRecognizer:rotateTap];
    [self addSubview:_bottomLeftRotateZone];

    // 5. Bottom-Center: Tap to Minimize into App Icon
    _bottomCenterMinZone = [self createInvisibleZone];
    UITapGestureRecognizer *minTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBottomMinimize)];
    [_bottomCenterMinZone addGestureRecognizer:minTap];
    [self addSubview:_bottomCenterMinZone];

    // 6. Bottom-Right: Long-Press + Drag for Proportional Resize
    _bottomRightResizeZone = [self createInvisibleZone];
    UILongPressGestureRecognizer *resizeLongPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleBottomRightLongPressResize:)];
    resizeLongPress.minimumPressDuration = 0.22;
    resizeLongPress.allowableMovement = 1000.0;
    [_bottomRightResizeZone addGestureRecognizer:resizeLongPress];
    [self addSubview:_bottomRightResizeZone];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.isMinimized) {
        self.minimizedIconView.frame = self.bounds;
        return;
    }

    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    CGFloat z = [PSPrefsManager sharedManager].edgeZoneSize;
    CGFloat cornerW = MIN(z * 1.4f, w * 0.28f);

    self.topLeftCloseZone.frame = CGRectMake(0, 0, cornerW, z);
    self.topCenterMaxZone.frame = CGRectMake(cornerW, 0, MAX(0, w - 2 * cornerW), z);
    self.topRightDragZone.frame = CGRectMake(w - cornerW, 0, cornerW, z);

    self.bottomLeftRotateZone.frame = CGRectMake(0, h - z, cornerW, z);
    self.bottomCenterMinZone.frame = CGRectMake(cornerW, h - z, MAX(0, w - 2 * cornerW), z);
    self.bottomRightResizeZone.frame = CGRectMake(w - cornerW, h - z, cornerW, z);

    if (self.presenter.presentationView) {
        self.presenter.presentationView.frame = self.contentContainer.bounds;
    }
}

#pragma mark - Haptics

- (void)triggerHaptic:(UIImpactFeedbackStyle)style {
    if (![PSPrefsManager sharedManager].hapticFeedback) return;
    UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:style];
    [gen prepare];
    [gen impactOccurred];
}

#pragma mark - Gesture Actions

// 1. Top-Left: Close App
- (void)handleTopLeftClose {
    [self triggerHaptic:UIImpactFeedbackStyleMedium];
    BOOL kill = [PSPrefsManager sharedManager].killAppOnClose;
    [self.presenter deactivate];
    [self.presenter invalidate];
    [PSSceneHelper closeBundleID:self.bundleIdentifier terminateApp:kill];
    [[PSPassthroughWindow sharedWindow] removeWindowView:self];
}

// 2. Top-Center: Maximize / Restore App to Fullscreen
- (void)handleTopMaximize {
    [self triggerHaptic:UIImpactFeedbackStyleLight];
    [self.presenter deactivate];
    [self.presenter invalidate];
    [PSSceneHelper restoreBundleIDToFullscreen:self.bundleIdentifier];
    [[PSPassthroughWindow sharedWindow] removeWindowView:self];
}

// 3. Top-Right Long-Press: Drag Window
- (void)handleTopRightLongPressDrag:(UILongPressGestureRecognizer *)gesture {
    UIView *superview = self.superview;
    if (!superview) return;
    CGPoint locationInSuper = [gesture locationInView:superview];

    if (gesture.state == UIGestureRecognizerStateBegan) {
        [[PSPassthroughWindow sharedWindow] bringWindowToFront:self];
        [self triggerHaptic:UIImpactFeedbackStyleMedium];
        self.isDraggingWindow = YES;
        self.dragStartPoint = locationInSuper;
        self.dragStartFrame = self.frame;
    } else if (gesture.state == UIGestureRecognizerStateChanged && self.isDraggingWindow) {
        CGFloat dx = locationInSuper.x - self.dragStartPoint.x;
        CGFloat dy = locationInSuper.y - self.dragStartPoint.y;

        CGRect screen = [UIScreen mainScreen].bounds;
        CGFloat newX = self.dragStartFrame.origin.x + dx;
        CGFloat newY = self.dragStartFrame.origin.y + dy;

        newX = MAX(8.0, MIN(screen.size.width - self.frame.size.width - 8.0, newX));
        newY = MAX(44.0, MIN(screen.size.height - self.frame.size.height - 20.0, newY));

        self.frame = CGRectMake(newX, newY, self.frame.size.width, self.frame.size.height);
        self.savedExpandedFrame = self.frame;
    } else if (gesture.state == UIGestureRecognizerStateEnded || gesture.state == UIGestureRecognizerStateCancelled) {
        self.isDraggingWindow = NO;
        [self syncSceneToCurrentFrame];
    }
}

// 4. Bottom-Left: Toggle Landscape Window
- (void)handleBottomLeftLandscapeToggle {
    [self triggerHaptic:UIImpactFeedbackStyleLight];
    self.isLandscape = !self.isLandscape;

    CGRect screen = [UIScreen mainScreen].bounds;
    CGFloat ratio = [PSPrefsManager sharedManager].landscapeAspectRatio;
    CGFloat newW, newH;

    if (self.isLandscape) {
        newW = MIN(screen.size.width - 24.0, MAX(self.frame.size.width, screen.size.width * 0.88));
        newH = round(newW / ratio);
    } else {
        newW = round(screen.size.width * [PSPrefsManager sharedManager].defaultWidthRatio);
        newH = round(newW * [PSPrefsManager sharedManager].defaultAspectRatio);
    }

    CGFloat newX = MAX(8.0, MIN(screen.size.width - newW - 8.0, self.frame.origin.x));
    CGFloat newY = MAX(44.0, MIN(screen.size.height - newH - 20.0, self.frame.origin.y));

    [UIView animateWithDuration:0.25 animations:^{
        self.frame = CGRectMake(newX, newY, newW, newH);
        self.savedExpandedFrame = self.frame;
        [self layoutIfNeeded];
    } completion:^(BOOL finished) {
        [self syncSceneToCurrentFrame];
    }];
}

// 5. Bottom-Center: Minimize to App Icon
- (void)handleBottomMinimize {
    if (self.isMinimized) return;
    [self triggerHaptic:UIImpactFeedbackStyleLight];
    self.savedExpandedFrame = self.frame;
    self.isMinimized = YES;

    CGFloat iconSize = [PSPrefsManager sharedManager].minimizedIconSize;
    CGRect screen = [UIScreen mainScreen].bounds;
    CGFloat iconX = MAX(12.0, MIN(screen.size.width - iconSize - 12.0, CGRectGetMidX(self.frame) - iconSize * 0.5));
    CGFloat iconY = MAX(52.0, MIN(screen.size.height - iconSize - 34.0, CGRectGetMaxY(self.frame) - iconSize));

    [self setZonesHidden:YES];
    self.contentContainer.hidden = YES;
    self.minimizedIconView.hidden = NO;
    self.backgroundColor = [UIColor clearColor];

    [UIView animateWithDuration:0.22 animations:^{
        self.frame = CGRectMake(iconX, iconY, iconSize, iconSize);
        self.layer.cornerRadius = iconSize * 0.225f;
    }];
}

- (void)restoreFromMinimizedIcon {
    if (!self.isMinimized) return;
    [self triggerHaptic:UIImpactFeedbackStyleLight];
    self.isMinimized = NO;

    self.minimizedIconView.hidden = YES;
    self.contentContainer.hidden = NO;
    self.backgroundColor = [UIColor blackColor];
    [self setZonesHidden:NO];

    [UIView animateWithDuration:0.22 animations:^{
        self.frame = self.savedExpandedFrame;
        self.layer.cornerRadius = [PSPrefsManager sharedManager].cornerRadius;
    } completion:^(BOOL finished) {
        [self syncSceneToCurrentFrame];
    }];
}

- (void)handleMinimizedIconPan:(UIPanGestureRecognizer *)pan {
    UIView *superview = self.superview;
    if (!superview) return;
    CGPoint translation = [pan translationInView:superview];
    CGRect screen = [UIScreen mainScreen].bounds;
    CGFloat iconSize = self.frame.size.width;

    CGFloat newX = MAX(8.0, MIN(screen.size.width - iconSize - 8.0, self.frame.origin.x + translation.x));
    CGFloat newY = MAX(44.0, MIN(screen.size.height - iconSize - 24.0, self.frame.origin.y + translation.y));
    self.frame = CGRectMake(newX, newY, iconSize, iconSize);
    [pan setTranslation:CGPointZero inView:superview];
}

// 6. Bottom-Right Long-Press: Proportional Resize
- (void)handleBottomRightLongPressResize:(UILongPressGestureRecognizer *)gesture {
    UIView *superview = self.superview;
    if (!superview) return;
    CGPoint locationInSuper = [gesture locationInView:superview];

    if (gesture.state == UIGestureRecognizerStateBegan) {
        [[PSPassthroughWindow sharedWindow] bringWindowToFront:self];
        [self triggerHaptic:UIImpactFeedbackStyleMedium];
        self.isResizingWindow = YES;
        self.dragStartPoint = locationInSuper;
        self.dragStartFrame = self.frame;
        self.resizeAspectRatio = self.frame.size.height / MAX(1.0, self.frame.size.width);
    } else if (gesture.state == UIGestureRecognizerStateChanged && self.isResizingWindow) {
        CGFloat dx = locationInSuper.x - self.dragStartPoint.x;
        CGRect screen = [UIScreen mainScreen].bounds;

        CGFloat minW = 140.0;
        CGFloat maxW = screen.size.width - self.dragStartFrame.origin.x - 8.0;
        CGFloat newW = MAX(minW, MIN(maxW, self.dragStartFrame.size.width + dx));
        CGFloat newH = round(newW * self.resizeAspectRatio);

        CGFloat maxH = screen.size.height - self.dragStartFrame.origin.y - 20.0;
        if (newH > maxH) {
            newH = maxH;
            newW = round(newH / self.resizeAspectRatio);
        }

        self.frame = CGRectMake(self.dragStartFrame.origin.x, self.dragStartFrame.origin.y, newW, newH);
        self.savedExpandedFrame = self.frame;
    } else if (gesture.state == UIGestureRecognizerStateEnded || gesture.state == UIGestureRecognizerStateCancelled) {
        self.isResizingWindow = NO;
        [self syncSceneToCurrentFrame];
    }
}

#pragma mark - Helpers

- (void)setZonesHidden:(BOOL)hidden {
    self.topLeftCloseZone.hidden = hidden;
    self.topCenterMaxZone.hidden = hidden;
    self.topRightDragZone.hidden = hidden;
    self.bottomLeftRotateZone.hidden = hidden;
    self.bottomCenterMinZone.hidden = hidden;
    self.bottomRightResizeZone.hidden = hidden;
}

- (void)syncSceneToCurrentFrame {
    if (!self.scene || self.isMinimized) return;
    UIInterfaceOrientation orient = self.isLandscape ? UIInterfaceOrientationLandscapeRight : UIInterfaceOrientationPortrait;
    CGRect sceneFrame = CGRectMake(0, 0, self.bounds.size.width, self.bounds.size.height);
    [PSSceneHelper updateScene:self.scene frame:sceneFrame orientation:orient foreground:YES];
}

@end
