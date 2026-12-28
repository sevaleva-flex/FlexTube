#import "YTKACERootOptionsController.h"
#import "../YTKACE.h"
#import "YTKACEDownloadsController.h"
#import "YTKACESettingsPages.h"
#import "YTKACESettingsSearch.h"
#import "../Runtime/Preferences.h"
#import "../Runtime/Localization.h"
#import "../UI/Assets.h"
#import "../UI/Notice.h"
#import "../Features/Downloads/DownloadLog.h"
#import "DuoKit.h"

#import <objc/runtime.h>
#import <stdlib.h>
#import <sys/utsname.h>

static UIColor *YTKACERootBackground(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
        return YTKACEGroupedBackgroundColor(traits);
    }];
}

static UIColor *YTKACERootCellBackground(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
        return YTKACEGroupedCellBackgroundColor(traits);
    }];
}

static UIImage *YTKACETemplateImage(NSString *asset, NSString *symbol) {
    return [YTKACEAssetImage(asset, symbol)
        imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

static UIImage *YTKACESponsorIcon(void) {
    return YTKACETemplateImage(@"sponsorblock_shield_template",
                               @"play.shield");
}

static UIImage *YTKACEShortsIcon(void) {
    return [YTKACEShortsImage(NO)
        imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

static UIColor *YTKACEBadgeColorForPageID(NSString *pageID) {
    if ([pageID isEqualToString:@"player"] || [pageID isEqualToString:@"playback"] ||
        [pageID isEqualToString:@"shorts"]) {
        return UIColor.systemRedColor;
    }
    if ([pageID isEqualToString:@"quality"] || [pageID isEqualToString:@"captions"]) {
        return UIColor.systemBlueColor;
    }
    if ([pageID isEqualToString:@"gestures"] || [pageID isEqualToString:@"watch"]) {
        return UIColor.systemIndigoColor;
    }
    if ([pageID isEqualToString:@"sponsorblock"] || [pageID isEqualToString:@"downloads"]) {
        return UIColor.systemGreenColor;
    }
    if ([pageID isEqualToString:@"feed"] || [pageID isEqualToString:@"tabs"]) {
        return UIColor.systemOrangeColor;
    }
    if ([pageID isEqualToString:@"glass"] || [pageID isEqualToString:@"appearance"]) {
        return UIColor.systemTealColor;
    }
    if ([pageID isEqualToString:@"backup"]) {
        return UIColor.systemPurpleColor;
    }
    return UIColor.systemGrayColor;
}

static UIImage *YTKACERoundedIconBadge(UIImage *icon, UIColor *tint) {
    const CGFloat side = 29.0;
    UIGraphicsImageRendererFormat *format = UIGraphicsImageRendererFormat.preferredFormat;
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side) format:format];
    UIImage *badge = [renderer imageWithActions:^(__unused UIGraphicsImageRendererContext *ctx) {
        UIBezierPath *bg = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0.0, 0.0, side, side)
                                                      cornerRadius:7.0];
        [tint setFill];
        [bg fill];
        if (icon != nil) {
            UIImage *glyph = icon;
            if (glyph.isSymbolImage) {
                glyph = [glyph imageWithConfiguration:[UIImageSymbolConfiguration
                    configurationWithPointSize:15.0 weight:UIImageSymbolWeightMedium]];
            }
            glyph = [glyph imageWithTintColor:UIColor.whiteColor
                                renderingMode:UIImageRenderingModeAlwaysOriginal];
            CGSize sz = glyph.size;
            CGFloat maxGlyph = 18.0;
            CGFloat scale = MIN(1.0, MIN(maxGlyph / MAX(sz.width, 1.0), maxGlyph / MAX(sz.height, 1.0)));
            CGFloat w = sz.width * scale;
            CGFloat h = sz.height * scale;
            [glyph drawInRect:CGRectMake((side - w) * 0.5, (side - h) * 0.5, w, h)];
        }
    }];
    return [badge imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

static const void *YTKACEDismissTargetKey = &YTKACEDismissTargetKey;

@interface YTKACEDismissTarget : NSObject
@property(nonatomic, weak) UIViewController *controller;
- (void)dismiss;
- (void)pop;
@end

@implementation YTKACEDismissTarget
- (void)dismiss {
    [self.controller dismissViewControllerAnimated:YES completion:nil];
}
- (void)pop {
    [self.controller.navigationController popViewControllerAnimated:YES];
}
@end

static const void *YTKACEOwnedNavigationKey = &YTKACEOwnedNavigationKey;

BOOL YTKACEOwnsNavigationController(UINavigationController *navigation) {
    if (navigation == nil) return NO;
    return [objc_getAssociatedObject(navigation, YTKACEOwnedNavigationKey) boolValue];
}

void YTKACEApplyAppearance(UIViewController *controller) {
    controller.view.backgroundColor = YTKACERootBackground();
    controller.overrideUserInterfaceStyle = UIUserInterfaceStyleUnspecified;
    UINavigationController *navigation = controller.navigationController;
    if (!YTKACEOwnsNavigationController(navigation)) {
        if (navigation != nil &&
            controller.navigationItem.leftBarButtonItem == nil &&
            navigation.viewControllers.firstObject != controller) {
            YTKACEDismissTarget *target = [YTKACEDismissTarget new];
            target.controller = controller;
            objc_setAssociatedObject(controller, YTKACEDismissTargetKey, target,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            UIImageSymbolConfiguration *symbolConfiguration =
                [UIImageSymbolConfiguration configurationWithPointSize:17.0
                                                                  weight:UIImageSymbolWeightSemibold];
            UIImage *chevron =
                [UIImage systemImageNamed:@"chevron.backward"
                        withConfiguration:symbolConfiguration];
            UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
            UIButtonConfiguration *configuration =
                [UIButtonConfiguration plainButtonConfiguration];
            configuration.image = chevron;
            configuration.title = YTKACELocalized(@"Back");
            configuration.imagePadding = 4.0;
            configuration.contentInsets =
                NSDirectionalEdgeInsetsMake(0.0, 8.0, 0.0, 4.0);
            button.configuration = configuration;
            [button addTarget:target action:@selector(pop)
                forControlEvents:UIControlEventTouchUpInside];
            UIBarButtonItem *back =
                [[UIBarButtonItem alloc] initWithCustomView:button];
            controller.navigationItem.leftBarButtonItem = back;
            controller.navigationItem.hidesBackButton = YES;
        }
        return;
    }
    navigation.navigationBar.tintColor = YTKACEAccentColor();
    if (@available(iOS 15.0, *)) {
        UINavigationBarAppearance *standard = [UINavigationBarAppearance new];
        UINavigationBarAppearance *edge = [UINavigationBarAppearance new];
        if (YTKACEOLEDActive(controller.traitCollection)) {
            [standard configureWithOpaqueBackground];
            standard.backgroundColor = UIColor.blackColor;
            [edge configureWithOpaqueBackground];
            edge.backgroundColor = UIColor.blackColor;
            edge.shadowColor = UIColor.clearColor;
        } else {
            [standard configureWithDefaultBackground];
            [edge configureWithTransparentBackground];
            edge.backgroundColor = YTKACERootBackground();
        }
        standard.titleTextAttributes = @{NSForegroundColorAttributeName: UIColor.labelColor};
        standard.largeTitleTextAttributes = @{NSForegroundColorAttributeName: UIColor.labelColor};
        edge.titleTextAttributes = @{NSForegroundColorAttributeName: UIColor.labelColor};
        edge.largeTitleTextAttributes = @{NSForegroundColorAttributeName: UIColor.labelColor};
        navigation.navigationBar.standardAppearance = standard;
        navigation.navigationBar.scrollEdgeAppearance = edge;
        navigation.navigationBar.compactAppearance = standard;
    }
}

@interface YTKACEDownloadLogController : UIViewController
@property(nonatomic, strong) UITextView *textView;
@end

@implementation YTKACEDownloadLogController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = YTKACELocalized(@"Download Log");
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    self.textView = [[UITextView alloc] initWithFrame:self.view.bounds];
    self.textView.autoresizingMask = UIViewAutoresizingFlexibleWidth |
        UIViewAutoresizingFlexibleHeight;
    self.textView.editable = NO;
    self.textView.font = [UIFont monospacedSystemFontOfSize:13.0
        weight:UIFontWeightRegular];
    self.textView.textContainerInset = UIEdgeInsetsMake(14.0, 14.0, 14.0, 14.0);
    [self.view addSubview:self.textView];
    self.navigationItem.rightBarButtonItems = @[
        [[UIBarButtonItem alloc] initWithTitle:YTKACELocalized(@"Clear") style:UIBarButtonItemStylePlain
            target:self action:@selector(clearLog)],
        [[UIBarButtonItem alloc] initWithTitle:YTKACELocalized(@"Share") style:UIBarButtonItemStylePlain
            target:self action:@selector(shareLog)],
        [[UIBarButtonItem alloc] initWithTitle:YTKACELocalized(@"Copy") style:UIBarButtonItemStylePlain
            target:self action:@selector(copyLog)]
    ];
    self.navigationItem.leftItemsSupplementBackButton = YES;
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc]
        initWithTitle:@"" style:UIBarButtonItemStylePlain target:self action:@selector(toggleDebugLogs)];
    [self updateDebugButton];
}

- (void)updateDebugButton {
    self.navigationItem.leftBarButtonItem.title = YTKACEDebugLogsEnabled()
        ? YTKACELocalized(@"Debug: On") : YTKACELocalized(@"Debug: Off");
}

- (void)toggleDebugLogs {
    BOOL enabled = !YTKACEDebugLogsEnabled();
    YTKACESetDebugLogsEnabled(enabled);
    YTKACEDownloadLog(@"debug", @"debug logs %@", enabled ? @"on" : @"off");
    [self updateDebugButton];
    YTKACEShowNotice(enabled ? YTKACELocalized(@"Debug logs on") : YTKACELocalized(@"Debug logs off"));
    self.textView.text = YTKACEDownloadLogContents();
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    YTKACEApplyAppearance(self);
    self.textView.backgroundColor = YTKACERootBackground();
    self.textView.textColor = UIColor.labelColor;
    self.textView.text = YTKACEDownloadLogContents();
    NSRange end = NSMakeRange(self.textView.text.length, 0);
    [self.textView scrollRangeToVisible:end];
}

- (void)shareLog {
    NSURL *url = [NSURL fileURLWithPath:[NSTemporaryDirectory()
        stringByAppendingPathComponent:@"flextube-download.log"]];
    NSError *error = nil;
    if (![self.textView.text writeToURL:url atomically:YES
                               encoding:NSUTF8StringEncoding error:&error]) {
        YTKACEShowNotice(YTKACELocalized(@"Could not prepare the log"));
        return;
    }
    UIActivityViewController *share = [[UIActivityViewController alloc]
        initWithActivityItems:@[url] applicationActivities:nil];
    share.popoverPresentationController.barButtonItem =
        self.navigationItem.rightBarButtonItems.count > 1
            ? self.navigationItem.rightBarButtonItems[1]
            : self.navigationItem.rightBarButtonItems.firstObject;
    [self presentViewController:share animated:YES completion:nil];
}

- (void)copyLog {
    UIPasteboard.generalPasteboard.string = self.textView.text;
    YTKACEShowNotice(YTKACELocalized(@"Download log copied"));
}

- (void)clearLog {
    YTKACEClearDownloadLog();
    self.textView.text = YTKACEDownloadLogContents();
}

@end

NSString *YTKACEDeviceInformationText(void) {
    struct utsname systemInfo;
    uname(&systemInfo);
    NSString *model = [NSString stringWithUTF8String:systemInfo.machine] ?: @"iOS Device";
    NSDictionary *info = NSBundle.mainBundle.infoDictionary;
    NSString *youtubeVersion = info[@"CFBundleShortVersionString"] ?: @"Unknown";
    NSString *bundleID = NSBundle.mainBundle.bundleIdentifier ?: @"com.google.ios.youtube";
    return [NSString stringWithFormat:@"FlexTube %@  •  YouTube %@\n%@\n%@  •  iOS %@",
        YTKACEVersion, youtubeVersion, bundleID, model,
        UIDevice.currentDevice.systemVersion];
}

UIViewController *YTKACEMakeDownloadLogController(void) {
    return [YTKACEDownloadLogController new];
}

@interface YTKACERootOptionsController ()
    <UITableViewDataSource, UITableViewDelegate, UISearchResultsUpdating>
@property(nonatomic, strong) UITableView *tableView;
@property(nonatomic, assign) BOOL listUsesBarColumn;
@property(nonatomic, strong) UISearchController *searchController;
@property(nonatomic, strong) NSArray<NSDictionary *> *searchResults;
@property(nonatomic, strong) UIViewController *searchChild;
@end

@implementation YTKACERootOptionsController

- (instancetype)init {
    return [super initWithNibName:nil bundle:nil];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"FlexTube";
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemClose
                             target:self
                             action:@selector(closeSettings)];
    UIBarButtonItem *apply = [[UIBarButtonItem alloc]
        initWithTitle:YTKACELocalized(@"Apply")
                style:UIBarButtonItemStyleDone
               target:self
               action:@selector(applySettings)];
    apply.accessibilityLabel = YTKACELocalized(@"Apply Settings");
    self.navigationItem.rightBarButtonItem = apply;

    self.searchController = [[UISearchController alloc] initWithSearchResultsController:nil];
    self.searchController.searchResultsUpdater = self;
    self.searchController.obscuresBackgroundDuringPresentation = NO;
    self.searchController.searchBar.placeholder = YTKACELocalized(@"Search settings");
    self.searchController.searchBar.autocorrectionType = UITextAutocorrectionTypeNo;
    self.searchController.searchBar.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.searchController.searchBar.tintColor = YTKACEAccentColor();
    self.navigationItem.searchController = self.searchController;
    self.navigationItem.hidesSearchBarWhenScrolling = NO;
    self.definesPresentationContext = YES;

    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds
                                                  style:UITableViewStyleInsetGrouped];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.cellLayoutMarginsFollowReadableWidth = NO;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleSingleLine;
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 56.0;
    [self.view addSubview:self.tableView];

    UILongPressGestureRecognizer *developerHold =
        [[UILongPressGestureRecognizer alloc]
            initWithTarget:self action:@selector(handleDeveloperHold:)];
    developerHold.minimumPressDuration = 3.0;
    developerHold.cancelsTouchesInView = YES;
    [self.tableView addGestureRecognizer:developerHold];
}

- (void)showDownloadLog {
    [self.navigationController pushViewController:
        [YTKACEDownloadLogController new] animated:YES];
}

- (void)handleDeveloperHold:(UILongPressGestureRecognizer *)recognizer {
    if (recognizer.state != UIGestureRecognizerStateBegan) return;
    NSIndexPath *indexPath = [self.tableView indexPathForRowAtPoint:
        [recognizer locationInView:self.tableView]];
    if (indexPath.section == (NSInteger)YTKACESettingsMenu().count && indexPath.row == 0) {
        [self showDownloadLog];
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:animated];
    self.navigationController.navigationBar.prefersLargeTitles = YES;
    YTKACEApplyAppearance(self);
    self.tableView.backgroundColor = YTKACERootBackground();
    [self.tableView reloadData];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    const CGFloat width = CGRectGetWidth(self.view.bounds);
    const CGFloat height = CGRectGetHeight(self.view.bounds);
    if (width <= 0.0) return;
    const BOOL duo = DUOIsDuo();
    const CGFloat listTrailing = duo
        ? DUOListTrailingInsetBesideVerticalBar(self.view, self.view.safeAreaInsets.top) : 0.0;
    self.tableView.frame = CGRectMake(0.0, 0.0, width - listTrailing, height);
    const BOOL usesColumn = listTrailing > 0.0;
    if (usesColumn != self.listUsesBarColumn) {
        self.listUsesBarColumn = usesColumn;
        self.tableView.insetsContentViewsToSafeArea = !usesColumn;
        self.tableView.insetsLayoutMarginsFromSafeArea = !usesColumn;
        for (UITableViewCell *cell in self.tableView.visibleCells) {
            cell.insetsLayoutMarginsFromSafeArea = !usesColumn;
        }
    }
    [self layoutSearchResults];
}

- (void)layoutSearchResults {
    if (self.searchChild == nil) return;
    self.searchChild.view.frame = self.tableView.frame;
}

- (void)updateSearchResultsForSearchController:(UISearchController *)searchController {
    NSString *query = [searchController.searchBar.text stringByTrimmingCharactersInSet:
        NSCharacterSet.whitespaceCharacterSet];
    if (query.length == 0) {
        self.searchResults = nil;
        [self.searchChild willMoveToParentViewController:nil];
        [self.searchChild.view removeFromSuperview];
        [self.searchChild removeFromParentViewController];
        self.searchChild = nil;
        self.tableView.hidden = NO;
        [self.tableView reloadData];
        return;
    }
    self.searchResults = YTKACEFilterSettings(query);
    NSArray<NSString *> *titles = @[];
    NSArray *sections = YTKACESearchResultSections(query, &titles);
    if (self.searchChild == nil) {
        UIViewController *child =
            YTKACEMakeSettingsResultsController(sections, titles);
        [self addChildViewController:child];
        [self.view addSubview:child.view];
        [child didMoveToParentViewController:self];
        self.searchChild = child;
        if ([child isKindOfClass:UITableViewController.class]) {
            UITableView *inner = ((UITableViewController *)child).tableView;
            inner.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
        }
        self.tableView.hidden = YES;
        [self.tableView reloadData];
    } else {
        YTKACEUpdateSettingsResultsController(self.searchChild, sections, titles);
    }
    [self layoutSearchResults];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    (void)tableView;
    return self.searchResults != nil ? 0 : (NSInteger)YTKACESettingsMenu().count + 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    (void)tableView;
    if (self.searchResults != nil) {
        return self.searchResults.count == 0 ? 1 : (NSInteger)self.searchResults.count;
    }
    NSArray *menu = YTKACESettingsMenu();
    if (section < (NSInteger)menu.count) return (NSInteger)[menu[(NSUInteger)section][@"rows"] count];
    return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    (void)tableView;
    if (self.searchResults != nil) {
        return self.searchResults.count == 0 ? @"" : YTKACELocalized(@"RESULTS");
    }
    NSArray *menu = YTKACESettingsMenu();
    if (section < (NSInteger)menu.count) return YTKACELocalized(menu[(NSUInteger)section][@"header"]);
    return YTKACELocalized(@"ABOUT");
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    (void)tableView;
    (void)section;
    return nil;
}

- (NSString *)deviceInformationText {
    struct utsname systemInfo;
    uname(&systemInfo);
    NSString *model = [NSString stringWithUTF8String:systemInfo.machine] ?: YTKACELocalized(@"iOS Device");
    NSDictionary *info = NSBundle.mainBundle.infoDictionary;
    NSString *youtubeVersion = info[@"CFBundleShortVersionString"] ?: YTKACELocalized(@"Unknown");
    NSString *bundleID = NSBundle.mainBundle.bundleIdentifier ?: @"com.google.ios.youtube";
    return [NSString stringWithFormat:YTKACELocalized(@"FlexTube %@  •  YouTube %@\n%@\n%@  •  iOS %@"),
        YTKACEVersion, youtubeVersion, bundleID, model,
        UIDevice.currentDevice.systemVersion];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    (void)tableView;
    if (self.searchResults != nil) return 56.0;
    if (indexPath.section == (NSInteger)YTKACESettingsMenu().count && indexPath.row == 1) {
        return 82.0;
    }
    return 56.0;
}

- (UITableViewCell *)baseCellForTableView:(UITableView *)tableView
                                    style:(UITableViewCellStyle)style {
    NSString *identifier = [NSString stringWithFormat:@"YTKACERoot-%ld", (long)style];
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (cell == nil) {
        cell = [[UITableViewCell alloc] initWithStyle:style reuseIdentifier:identifier];
    }
    cell.backgroundColor = YTKACERootCellBackground();
    cell.insetsLayoutMarginsFromSafeArea = !self.listUsesBarColumn;
    cell.textLabel.text = nil;
    cell.detailTextLabel.text = nil;
    cell.textLabel.font = [UIFont systemFontOfSize:16.5 weight:UIFontWeightRegular];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12.5];
    cell.textLabel.textColor = UIColor.labelColor;
    cell.detailTextLabel.textColor = UIColor.secondaryLabelColor;
    cell.imageView.tintColor = UIColor.labelColor;
    cell.imageView.image = nil;
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
         cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (self.searchResults != nil) {
        UITableViewCell *cell = [self baseCellForTableView:tableView
                                                     style:UITableViewCellStyleSubtitle];
        if (self.searchResults.count == 0) {
            cell.textLabel.text = YTKACELocalized(@"No matching settings");
            cell.textLabel.font = [UIFont systemFontOfSize:16.0];
            cell.textLabel.textColor = UIColor.secondaryLabelColor;
            cell.detailTextLabel.text = nil;
            cell.imageView.image = nil;
            cell.accessoryType = UITableViewCellAccessoryNone;
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            return cell;
        }
        NSDictionary *record = self.searchResults[(NSUInteger)indexPath.row];
        cell.textLabel.text = record[@"title"];
        NSString *header = record[@"header"];
        cell.detailTextLabel.text = header.length != 0
            ? [NSString stringWithFormat:@"%@ › %@", record[@"pageTitle"], header]
            : record[@"pageTitle"];
        cell.imageView.image = nil;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        return cell;
    }
    NSArray *menu = YTKACESettingsMenu();
    if (indexPath.section < (NSInteger)menu.count) {
        NSDictionary *row = menu[(NSUInteger)indexPath.section][@"rows"][(NSUInteger)indexPath.row];
        UITableViewCell *cell = [self baseCellForTableView:tableView style:UITableViewCellStyleSubtitle];
        cell.textLabel.text = YTKACELocalized(row[@"title"]);
        cell.detailTextLabel.text = YTKACELocalized(row[@"detail"]);
        UIImage *icon = nil;
        if ([row[@"symbol"] isEqualToString:@"sponsor"]) {
            icon = YTKACESponsorIcon();
        } else if ([row[@"symbol"] isEqualToString:@"shorts"]) {
            icon = YTKACEShortsIcon();
        } else {
            icon = YTKACETemplateImage(@"", row[@"symbol"]);
        }
        cell.imageView.image = YTKACERoundedIconBadge(icon, YTKACEBadgeColorForPageID(row[@"id"]));
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }

    if (indexPath.row == 1) {
        UITableViewCell *cell = [self baseCellForTableView:tableView style:UITableViewCellStyleDefault];
        cell.textLabel.text = [self deviceInformationText];
        cell.textLabel.textColor = UIColor.secondaryLabelColor;
        cell.textLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightRegular];
        cell.textLabel.numberOfLines = 3;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        return cell;
    }

    UITableViewCell *cell = [self baseCellForTableView:tableView style:UITableViewCellStyleValue1];
    cell.textLabel.text = YTKACELocalized(@"sevaleva-flex");
    cell.detailTextLabel.text = [NSString stringWithFormat:@"FlexTube v%@", YTKACEVersion];
    cell.imageView.image = YTKACERoundedIconBadge(
        [UIImage systemImageNamed:@"person.crop.circle"], UIColor.systemGrayColor);
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (self.searchResults != nil) {
        if (self.searchResults.count == 0) return;
        self.searchController.active = NO;
        YTKACEOpenSettingsRecord(self.searchResults[(NSUInteger)indexPath.row], self);
        return;
    }
    NSArray *menu = YTKACESettingsMenu();
    if (indexPath.section >= (NSInteger)menu.count) {
        if (indexPath.row != 0) return;
        NSURL *URL = [NSURL URLWithString:@"https://github.com/sevaleva-flex/FlexTube"];
        [UIApplication.sharedApplication openURL:URL options:@{}
                               completionHandler:nil];
        return;
    }
    NSDictionary *row = menu[(NSUInteger)indexPath.section][@"rows"][(NSUInteger)indexPath.row];
    UIViewController *controller = YTKACEMakeSettingsPage(row[@"id"]);
    if (controller != nil) {
        [self.navigationController pushViewController:controller animated:YES];
    }
}

- (void)masterChanged:(UISwitch *)sender {
    (void)sender;
    YTKACESetPreference(YTKACEMasterEnabledKey, YES);
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:0]
                 withRowAnimation:UITableViewRowAnimationNone];
}

- (void)applySettings {
    [NSUserDefaults.standardUserDefaults synchronize];
    [NSNotificationCenter.defaultCenter postNotificationName:@"YTKACEPreferencesDidChange"
                                                      object:nil];
    [NSNotificationCenter.defaultCenter postNotificationName:@"YTKACETabConfigDidChange"
                                                      object:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        exit(0);
    });
}

- (void)closeSettings {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

UINavigationController *YTKACEMakeSettingsNavigationController(void) {
    YTKACERootOptionsController *root = [YTKACERootOptionsController new];
    UINavigationController *navigation = [[UINavigationController alloc]
        initWithRootViewController:root];
    navigation.navigationBar.prefersLargeTitles = YES;
    navigation.modalPresentationStyle = UIModalPresentationPageSheet;
    navigation.sheetPresentationController.prefersGrabberVisible = NO;
    objc_setAssociatedObject(navigation, YTKACEOwnedNavigationKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return navigation;
}

UINavigationController *YTKACEMakeSetupNavigationController(void) {
    UIViewController *setup = YTKACEMakeSettingsPage(@"setup");
    if (setup == nil) return nil;
    UINavigationController *navigation = [[UINavigationController alloc]
        initWithRootViewController:setup];
    objc_setAssociatedObject(navigation, YTKACEOwnedNavigationKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // A sheet as tall as its rows (More Options grows it to full height).
    navigation.modalPresentationStyle = UIModalPresentationPageSheet;
    UISheetPresentationController *sheet = navigation.sheetPresentationController;
    sheet.detents = @[UISheetPresentationControllerDetent.mediumDetent,
                      UISheetPresentationControllerDetent.largeDetent];
    if (@available(iOS 16.0, *)) {
        __weak UIViewController *weakSetup = setup;
        __weak UINavigationController *weakNavigation = navigation;
        UISheetPresentationControllerDetent *fit = [UISheetPresentationControllerDetent
            customDetentWithIdentifier:@"ytkace.setup"
            resolver:^CGFloat(id<UISheetPresentationControllerDetentResolutionContext> context) {
                UITableView *table = [weakSetup isKindOfClass:UITableViewController.class] ?
                    ((UITableViewController *)weakSetup).tableView : nil;
                [table layoutIfNeeded];
                CGFloat height = table.contentSize.height + CGRectGetHeight(weakNavigation.navigationBar.frame) + 24.0;
                return table == nil || height < 200.0 ? context.maximumDetentValue * 0.5 :
                    MIN(height, context.maximumDetentValue);
            }];
        sheet.detents = @[fit, UISheetPresentationControllerDetent.largeDetent];
    }
    sheet.prefersGrabberVisible = YES;
    return navigation;
}
