#import "../../YTKACE.h"
#import "../../Runtime/Localization.h"
#import "../../Runtime/Preferences.h"
#import "../../Settings/YTKACERootOptionsController.h"
#import "../../Settings/YTKACESettingsPages.h"
#import "../../UI/Assets.h"
#import "../Downloads/DownloadLog.h"

#import <UIKit/UIKit.h>
#import <UIKit/UIGestureRecognizerSubclass.h>

static NSString * const YTKACEOnboardingKey = @"YTKACE.Preference.Onboarding.Shown";
// How long the home screen has to be up before the welcome opens.
static const CFTimeInterval YTKACEFirstLaunchHomeSeconds = 1.5;
// How long after the last touch, since a tap can open sign-in a moment later.
static const CFTimeInterval YTKACEFirstLaunchQuietSeconds = 3.0;

// Watches touches on a window without taking part in them.
@interface YTKACETouchWatcher : UIGestureRecognizer
@property(nonatomic, assign) CFTimeInterval lastTouch;
@property(nonatomic, assign) BOOL touching;
@end

@implementation YTKACETouchWatcher

- (instancetype)init {
    self = [super initWithTarget:nil action:NULL];
    if (self != nil) {
        self.cancelsTouchesInView = NO;
        self.delaysTouchesEnded = NO;
    }
    return self;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)touches;
    (void)event;
    self.touching = YES;
    self.lastTouch = CACurrentMediaTime();
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)touches;
    (void)event;
    self.lastTouch = CACurrentMediaTime();
}

- (void)finishWithEvent:(UIEvent *)event {
    self.lastTouch = CACurrentMediaTime();
    for (UITouch *touch in [event touchesForGestureRecognizer:self]) {
        if (touch.phase != UITouchPhaseEnded && touch.phase != UITouchPhaseCancelled) return;
    }
    self.touching = NO;
    self.state = UIGestureRecognizerStateFailed;
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)touches;
    [self finishWithEvent:event];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    (void)touches;
    [self finishWithEvent:event];
}

- (void)reset {
    [super reset];
    self.touching = NO;
}

- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)recognizer {
    (void)recognizer;
    return NO;
}

- (BOOL)canBePreventedByGestureRecognizer:(UIGestureRecognizer *)recognizer {
    (void)recognizer;
    return NO;
}

@end

// The first screen of a new install: what FlexTube does, then Quick Setup.
@interface YTKACEWelcomeController : UIViewController
@property(nonatomic, copy) void (^onContinue)(BOOL setup);
@end

@implementation YTKACEWelcomeController

- (UIView *)rowWithImage:(UIImage *)image
                   color:(UIColor *)tint
                   title:(NSString *)title
                  detail:(NSString *)detail {
    UIView *row = [UIView new];

    if (image.isSymbolImage) {
        image = [image imageWithConfiguration:[UIImageSymbolConfiguration
            configurationWithPointSize:19.0 weight:UIImageSymbolWeightMedium]];
    }
    UIImageView *icon = [[UIImageView alloc] initWithImage:
        [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]];
    icon.tintColor = tint;
    icon.contentMode = UIViewContentModeScaleAspectFit;

    UIView *badge = [UIView new];
    badge.backgroundColor = [tint colorWithAlphaComponent:0.14];
    badge.layer.cornerRadius = 10.0;
    badge.layer.cornerCurve = kCACornerCurveContinuous;
    [badge addSubview:icon];

    UILabel *titleLabel = [UILabel new];
    titleLabel.text = title;
    titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
    titleLabel.textColor = UIColor.labelColor;
    UILabel *detailLabel = [UILabel new];
    detailLabel.text = detail;
    detailLabel.font = [UIFont systemFontOfSize:14.0];
    detailLabel.textColor = UIColor.secondaryLabelColor;
    detailLabel.numberOfLines = 0;
    UIStackView *text = [[UIStackView alloc] initWithArrangedSubviews:@[titleLabel, detailLabel]];
    text.axis = UILayoutConstraintAxisVertical;
    text.spacing = 2.0;

    for (UIView *view in @[icon, badge, text]) view.translatesAutoresizingMaskIntoConstraints = NO;
    [row addSubview:badge];
    [row addSubview:text];
    [NSLayoutConstraint activateConstraints:@[
        [badge.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [badge.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [badge.widthAnchor constraintEqualToConstant:40.0],
        [badge.heightAnchor constraintEqualToConstant:40.0],
        [icon.centerXAnchor constraintEqualToAnchor:badge.centerXAnchor],
        [icon.centerYAnchor constraintEqualToAnchor:badge.centerYAnchor],
        [icon.widthAnchor constraintEqualToConstant:22.0],
        [icon.heightAnchor constraintEqualToConstant:22.0],
        [text.leadingAnchor constraintEqualToAnchor:badge.trailingAnchor constant:14.0],
        [text.trailingAnchor constraintEqualToAnchor:row.trailingAnchor],
        [text.topAnchor constraintEqualToAnchor:row.topAnchor constant:4.0],
        [text.bottomAnchor constraintEqualToAnchor:row.bottomAnchor constant:-4.0],
        [row.heightAnchor constraintGreaterThanOrEqualToConstant:48.0],
    ]];
    return row;
}

- (UIButton *)linkWithImage:(NSString *)image title:(NSString *)title action:(SEL)action {
    UIButton *link = [UIButton buttonWithType:UIButtonTypeSystem];
    UIImage *logo = [YTKACEAssetImage(image, nil) imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [link setImage:logo forState:UIControlStateNormal];
    [link setTitle:[@"  " stringByAppendingString:title] forState:UIControlStateNormal];
    link.tintColor = UIColor.secondaryLabelColor;
    link.titleLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightMedium];
    [link addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return link;
}

- (void)openGitHub {
    [UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://github.com/sevaleva-flex/FlexTube"]
                                     options:@{}
                           completionHandler:nil];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    UIView *view = self.view;
    view.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
        return YTKACEOLEDActive(traits) ? UIColor.blackColor : UIColor.systemBackgroundColor;
    }];

    UIColor *accent = YTKACEAccentColor();

    UILabel *title = [UILabel new];
    title.text = @"FlexTube";
    title.font = [UIFont systemFontOfSize:34.0 weight:UIFontWeightBold];
    title.textColor = UIColor.labelColor;
    title.textAlignment = NSTextAlignmentCenter;

    UILabel *subtitle = [UILabel new];
    subtitle.text = YTKACELocalized(@"YouTube, your way.");
    subtitle.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightRegular];
    subtitle.textColor = UIColor.secondaryLabelColor;
    subtitle.textAlignment = NSTextAlignmentCenter;

    NSArray<UIView *> *rows = @[
        [self rowWithImage:YTKACEDownloadTabImage(NO)
                     color:UIColor.systemBlueColor
                     title:YTKACELocalized(@"Downloads")
                    detail:YTKACELocalized(@"Videos, audio, Shorts and playlists.")],
        [self rowWithImage:YTKACEAssetImage(@"sponsorblock_shield_template", @"forward.end")
                     color:UIColor.systemGreenColor
                     title:YTKACELocalized(@"SponsorBlock")
                    detail:YTKACELocalized(@"Skip sponsors and other segments.")],
        [self rowWithImage:[UIImage systemImageNamed:@"play.rectangle"]
                     color:accent
                     title:YTKACELocalized(@"Playback")
                    detail:YTKACELocalized(@"Background play, PiP, speed and gestures.")],
        [self rowWithImage:YTKACEYouTubeIconImage(333) ?: YTKACEYouTubeImage(@[@"yt_outline_list_queue_24pt"], @"list.bullet")
                     color:UIColor.systemIndigoColor
                     title:YTKACELocalized(@"Queue")
                    detail:YTKACELocalized(@"Play next and play last without Premium, locally or when casting.")],
        [self rowWithImage:[UIImage systemImageNamed:@"paintbrush"]
                     color:UIColor.systemOrangeColor
                     title:YTKACELocalized(@"Interface")
                    detail:YTKACELocalized(@"OLED mode, tabs and Liquid Glass.")],
    ];

    UIStackView *header = [[UIStackView alloc] initWithArrangedSubviews:@[title, subtitle]];
    header.axis = UILayoutConstraintAxisVertical;
    header.spacing = 6.0;
    UIStackView *list = [[UIStackView alloc] initWithArrangedSubviews:rows];
    list.axis = UILayoutConstraintAxisVertical;
    list.spacing = 18.0;

    UILabel *notes = [UILabel new];
    notes.text = [NSString stringWithFormat:@"%@\n%@",
        YTKACELocalized(@"Find settings behind the gear in the FlexTube tab, or in YouTube Settings."),
        YTKACELocalized(@"SponsorBlock data: CC BY-NC-SA 4.0")];
    notes.font = [UIFont systemFontOfSize:12.0];
    notes.textColor = UIColor.tertiaryLabelColor;
    notes.textAlignment = NSTextAlignmentCenter;
    notes.numberOfLines = 0;

    UIStackView *content = [[UIStackView alloc] initWithArrangedSubviews:@[header, list, notes]];
    content.axis = UILayoutConstraintAxisVertical;
    content.spacing = 28.0;

    UIScrollView *scroll = [UIScrollView new];
    scroll.alwaysBounceVertical = NO;
    scroll.showsVerticalScrollIndicator = NO;
    [scroll addSubview:content];

    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:YTKACELocalized(@"Quick Setup") forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightSemibold];
    button.backgroundColor = accent;
    button.layer.cornerRadius = 14.0;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    [button addTarget:self action:@selector(continueTapped) forControlEvents:UIControlEventTouchUpInside];

    UIButton *skip = [UIButton buttonWithType:UIButtonTypeSystem];
    [skip setTitle:YTKACELocalized(@"Skip") forState:UIControlStateNormal];
    [skip setTitleColor:UIColor.secondaryLabelColor forState:UIControlStateNormal];
    skip.titleLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightMedium];
    [skip addTarget:self action:@selector(skipTapped) forControlEvents:UIControlEventTouchUpInside];

    UIButton *github = [self linkWithImage:@"welcome_github" title:@"GitHub" action:@selector(openGitHub)];

    for (UIView *item in @[scroll, content, button, skip, github]) item.translatesAutoresizingMaskIntoConstraints = NO;
    [view addSubview:scroll];
    [view addSubview:button];
    [view addSubview:skip];
    [view addSubview:github];
    UILayoutGuide *safe = view.safeAreaLayoutGuide;
    UILayoutGuide *readable = view.readableContentGuide;
    NSLayoutConstraint *center = [content.centerYAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.centerYAnchor];
    center.priority = UILayoutPriorityDefaultLow;
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:skip.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:view.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:button.topAnchor constant:-12.0],
        [content.topAnchor constraintGreaterThanOrEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:20.0],
        [content.bottomAnchor constraintLessThanOrEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-12.0],
        [scroll.contentLayoutGuide.heightAnchor constraintGreaterThanOrEqualToAnchor:scroll.frameLayoutGuide.heightAnchor],
        center,
        [content.leadingAnchor constraintEqualToAnchor:readable.leadingAnchor constant:12.0],
        [content.trailingAnchor constraintEqualToAnchor:readable.trailingAnchor constant:-12.0],
        [content.widthAnchor constraintLessThanOrEqualToConstant:460.0],
        [button.leadingAnchor constraintEqualToAnchor:content.leadingAnchor],
        [button.trailingAnchor constraintEqualToAnchor:content.trailingAnchor],
        [button.heightAnchor constraintEqualToConstant:50.0],
        [button.bottomAnchor constraintEqualToAnchor:github.topAnchor constant:-8.0],
        [github.centerXAnchor constraintEqualToAnchor:view.centerXAnchor],
        [github.heightAnchor constraintEqualToConstant:36.0],
        [github.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-6.0],
        [skip.topAnchor constraintEqualToAnchor:safe.topAnchor constant:8.0],
        [skip.trailingAnchor constraintEqualToAnchor:readable.trailingAnchor],
        [skip.heightAnchor constraintEqualToConstant:36.0],
    ]];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:YES animated:animated];
    UISheetPresentationController *sheet = self.navigationController.sheetPresentationController;
    if (sheet != nil && sheet.detents.count > 1) {
        [sheet animateChanges:^{
            sheet.detents = @[UISheetPresentationControllerDetent.largeDetent];
        }];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:animated];
}

- (void)finishOpeningSetup:(BOOL)setup {
    if (self.onContinue != nil) self.onContinue(setup);
}

- (void)continueTapped {
    [self finishOpeningSetup:YES];
}

- (void)skipTapped {
    [self finishOpeningSetup:NO];
}

@end

@interface YTKACEFirstLaunchFlow : NSObject
    <NSNetServiceBrowserDelegate, UIAdaptivePresentationControllerDelegate>
@property(nonatomic, strong) NSNetServiceBrowser *browser;
@property(nonatomic, strong) UIViewController *setup;
@property(nonatomic, strong) YTKACETouchWatcher *watcher;
@property(nonatomic, assign) NSInteger attempts;
@property(nonatomic, assign) CFTimeInterval homeShown;
@end

static YTKACEFirstLaunchFlow *YTKACEFirstLaunchInstance;

// The tab bar is on screen once YouTube is past its logo and on the home screen.
static BOOL YTKACEHomeScreenShowing(UIView *view) {
    if (YTKACEIsPivotBarView(view)) return !view.hidden && view.alpha > 0.01;
    for (UIView *subview in view.subviews) {
        if (YTKACEHomeScreenShowing(subview)) return YES;
    }
    return NO;
}

static UIWindow *YTKACEFirstLaunchWindow(void) {
    UIWindow *window = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] ||
            scene.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *candidate in ((UIWindowScene *)scene).windows) {
            if (candidate.isKeyWindow) {
                window = candidate;
                break;
            }
        }
    }
    return window;
}

@implementation YTKACEFirstLaunchFlow

- (void)startCastRequest {
    self.browser = [NSNetServiceBrowser new];
    self.browser.delegate = self;
    [self.browser searchForServicesOfType:@"_googlecast._tcp." inDomain:@"local."];
    YTKACEStartCastDiscovery();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 15 * NSEC_PER_SEC),
        dispatch_get_main_queue(), ^{
            [self.browser stop];
            self.browser = nil;
        });
}

// Whether the user is in the middle of something. A new install usually
// starts with signing in: the tap lands first and YouTube's sign-in screen
// follows a moment later, so a recent touch counts as busy too.
- (BOOL)busyInWindow:(UIWindow *)window {
    if (self.watcher == nil) self.watcher = [YTKACETouchWatcher new];
    if (self.watcher.view != window) {
        [self.watcher.view removeGestureRecognizer:self.watcher];
        [window addGestureRecognizer:self.watcher];
    }
    // Wait for the home screen, then give it a moment to settle.
    if (!YTKACEHomeScreenShowing(window)) {
        self.homeShown = 0;
        return YES;
    }
    if (self.homeShown == 0) self.homeShown = CACurrentMediaTime();
    if (CACurrentMediaTime() - self.homeShown < YTKACEFirstLaunchHomeSeconds) return YES;
    if (window.rootViewController.presentedViewController != nil) {
        // Whatever is showing has to close and the app settle again.
        self.watcher.lastTouch = CACurrentMediaTime();
        return YES;
    }
    return self.watcher.touching ||
        CACurrentMediaTime() - self.watcher.lastTouch < YTKACEFirstLaunchQuietSeconds;
}

- (void)showLater {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 500 * NSEC_PER_MSEC),
        dispatch_get_main_queue(), ^{ [self show]; });
}

- (void)show {
    // A system prompt, such as the one sign-in raises, leaves the app inactive.
    if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive) {
        self.watcher.lastTouch = CACurrentMediaTime();
        [self showLater];
        return;
    }
    UIWindow *window = YTKACEFirstLaunchWindow();
    UIViewController *presenter = window.rootViewController;
    if (presenter == nil || presenter.view.window == nil) {
        self.attempts += 1;
        if (self.attempts < 20) [self showLater];
        return;
    }
    if ([self busyInWindow:window]) {
        [self showLater];
        return;
    }
    [self.watcher.view removeGestureRecognizer:self.watcher];
    self.watcher = nil;
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:YTKACEOnboardingKey];
    // One sheet: welcome first (it carries the settings and SponsorBlock notes),
    // then Quick Setup pushed inside it.
    YTKACEWelcomeController *welcome = [YTKACEWelcomeController new];
    __weak YTKACEFirstLaunchFlow *weakSelf = self;
    welcome.onContinue = ^(BOOL wantsSetup) {
        YTKACEDebugLog(@"onboarding", @"welcome closed setup=%d", wantsSetup);
        if (wantsSetup) [weakSelf pushSetup];
        else [weakSelf closeSetup];
    };
    UINavigationController *sheet = [[UINavigationController alloc] initWithRootViewController:welcome];
    // A card on iPhone, a centered card on iPad.
    sheet.modalPresentationStyle = UIModalPresentationFormSheet;
    sheet.preferredContentSize = CGSizeMake(500, 760);
    sheet.sheetPresentationController.prefersGrabberVisible = YES;
    // Swiping down counts as Skip.
    sheet.presentationController.delegate = self;
    self.setup = sheet;
    YTKACEDebugLog(@"onboarding", @"welcome shown %.1fs after home", CACurrentMediaTime() - self.homeShown);
    [presenter presentViewController:sheet animated:YES completion:nil];
}

- (void)pushSetup {
    UINavigationController *sheet = (UINavigationController *)self.setup;
    UIViewController *setup = YTKACEMakeSettingsPage(@"setup");
    if (setup == nil || sheet == nil) {
        [self closeSetup];
        return;
    }
    UIBarButtonItem *done = [[UIBarButtonItem alloc] initWithTitle:YTKACELocalized(@"Done")
                                                             style:UIBarButtonItemStyleDone
                                                            target:self
                                                            action:@selector(closeSetup)];
    done.tintColor = YTKACEAccentColor();
    setup.navigationItem.rightBarButtonItem = done;
    // Lay the rows out first, so the card shrinks straight to the right height.
    setup.view.frame = sheet.view.bounds;
    [setup.view setNeedsLayout];
    [setup.view layoutIfNeeded];
    if ([setup isKindOfClass:UITableViewController.class]) {
        UITableView *table = ((UITableViewController *)setup).tableView;
        [table reloadData];
        [table layoutIfNeeded];
    }
    [sheet pushViewController:setup animated:YES];
    [self fitSheetToSetup:setup];
}

// The welcome needs the full card; Quick Setup only needs its rows.
- (void)fitSheetToSetup:(UIViewController *)setup {
    UISheetPresentationController *controller = self.setup.sheetPresentationController;
    if (controller == nil) return;
    if (@available(iOS 16.0, *)) {
        __weak UIViewController *weakSetup = setup;
        __weak UIViewController *weakSheet = self.setup;
        UISheetPresentationControllerDetent *fit = [UISheetPresentationControllerDetent
            customDetentWithIdentifier:@"ytkace.setup"
            resolver:^CGFloat(id<UISheetPresentationControllerDetentResolutionContext> context) {
                UITableView *table = [weakSetup isKindOfClass:UITableViewController.class] ?
                    ((UITableViewController *)weakSetup).tableView : nil;
                [table layoutIfNeeded];
                // The bar can still be hidden from the welcome page here, so use its usual height.
                CGFloat bar = MAX(CGRectGetHeight(((UINavigationController *)weakSheet).navigationBar.frame), 56.0);
                CGFloat bottom = weakSheet.view.window.safeAreaInsets.bottom;
                CGFloat height = table.contentSize.height + bar + bottom + 16.0;
                return table == nil || height < 200.0 ? context.maximumDetentValue :
                    MIN(height, context.maximumDetentValue);
            }];
        [controller animateChanges:^{
            controller.detents = @[fit, UISheetPresentationControllerDetent.largeDetent];
            controller.selectedDetentIdentifier = @"ytkace.setup";
        }];

    }
}

- (void)closeSetup {
    UIViewController *setup = self.setup;
    self.setup = nil;
    [setup dismissViewControllerAnimated:YES completion:^{ [self finish]; }];
}

// Swiping the sheet away skips closeSetup.
- (void)presentationControllerDidDismiss:(UIPresentationController *)controller {
    (void)controller;
    self.setup = nil;
    [self finish];
}

// The local network prompt that Cast needs, asked once onboarding is out of the way.
- (void)finish {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 600 * NSEC_PER_MSEC),
        dispatch_get_main_queue(), ^{ [self startCastRequest]; });
}

@end

void YTKACEScheduleFirstLaunch(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        if ([NSUserDefaults.standardUserDefaults boolForKey:YTKACEOnboardingKey]) return;
        YTKACEFirstLaunchInstance = [YTKACEFirstLaunchFlow new];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 500 * NSEC_PER_MSEC),
            dispatch_get_main_queue(), ^{ [YTKACEFirstLaunchInstance show]; });
    });
}
