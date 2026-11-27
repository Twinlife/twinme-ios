/*
 *  Copyright (c) 2018-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 *   Stephane Carrez (Stephane.Carrez@twin.life)
 */

#import <CocoaLumberjack.h>

#import "ShowContactViewController.h"
#import "ShowGroupViewController.h"
#import "ShowRoomViewController.h"

#import <Twinme/TLSpace.h>
#import <Twinme/TLContact.h>

#import <TwinmeCommon/AbstractTwinmeViewController.h>

#import <TwinmeCommon/ApplicationDelegate.h>
#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/MainViewController.h>
#import <TwinmeCommon/TwinmeNavigationController.h>
#import <TwinmeCommon/AbstractTwinmeService.h>
#import <TwinmeCommon/Utils.h>

#import "SpaceSetting.h"
#import "UISpace.h"

#import "LastVersionManager.h"
#import <TwinmeCommon/AbstractBottomSheetView.h>
#import <TwinmeCommon/AbstractMenuView.h>
#import <TwinmeCommon/UIViewController+Utils.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_LEFT_BUTTON_WIDTH = 70.0;
static CGFloat DESIGN_LEFT_BUTTON_HEIGHT = 44.0;
static CGFloat DESIGN_AVATAR_HEIGHT = 36.0;
static CGFloat DESIGN_AVATAR_INSET = 4.0;
static CGFloat DESIGN_UPDATE_VERSION_HEIGHT = 12.0;
static CGFloat DESIGN_UPDATE_VERSION_MARGIN = 4.0;

//
// Interface: AbstractTwinmeViewController ()
//

@interface AbstractTwinmeViewController ()

@property (nonatomic) NSString *navigationBarTitle;

@property BOOL isAppear;

@end

//
// Implementation: AbstractTwinmeViewController
//

#undef LOG_TAG
#define LOG_TAG @"AbstractTwinmeViewController"

@implementation AbstractTwinmeViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _navigationBarTitle = @"";
        _isAppear = NO;
        
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
        _twinmeApplication = [delegate twinmeApplication];
        _twinmeContext = [delegate twinmeContext];
        
        [self setModalPresentationStyle:UIModalPresentationFullScreen];
    }
    return self;
}

- (instancetype)initWithNibName:(NSString *)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil {
    
    self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
    
    if (self) {
        _navigationBarTitle = @"";
        _isAppear = NO;
        
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
        _twinmeApplication = [delegate twinmeApplication];
        _twinmeContext = [delegate twinmeContext];
        
        [self setModalPresentationStyle:UIModalPresentationFullScreen];
    }
    return self;
}

- (void)viewDidLoad {
    
    [super viewDidLoad];
    
    [self initAbstractView];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    
    self.navigationController.navigationBarHidden = NO;
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    
    if (self.navigationBarTitle) {
        self.navigationItem.title = self.navigationBarTitle;
    }
    
    self.navigationItem.backBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"" style:UIBarButtonItemStylePlain target:nil action:nil];
    
    [self updateFont];
    [self updateColor];
    [self updateInCall];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    
    self.navigationItem.title = @"";
    
    BOOL isViewPopped = self.isMovingFromParentViewController;
    BOOL isViewDismissed = self.isBeingDismissed || self.navigationController.isBeingDismissed;
    BOOL isViewPushed = self.navigationController && !isViewPopped && !isViewDismissed && self.navigationController.topViewController != self;

    if (self.isAppear && (isViewPopped || isViewDismissed || isViewPushed)) {
        [self clearBottomSheetViews];
    }
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    
    self.isAppear = YES;
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    
    self.isAppear = NO;
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    
    if (self.currentSpace) {
        TLSpaceSettings *spaceSettings = self.currentSpace.settings;
        if ([self.currentSpace.settings getBooleanWithName:PROPERTY_DEFAULT_APPEARANCE_SETTINGS defaultValue:YES]) {
            spaceSettings = self.twinmeContext.defaultSpaceSettings;
        }
        
        if ([[spaceSettings getStringWithName:PROPERTY_DISPLAY_MODE defaultValue:[NSString stringWithFormat:@"%d",DisplayModeSystem]]intValue] == DisplayModeSystem) {
            [Design setupColors:DisplayModeSystem];
        }
    }
    
    [self updateColor];
    [self updateFont];
}

- (BOOL)adjustStatusBarAppearance {
    
    return NO;
}

- (BOOL)darkStatusBar {
    
    if ([self adjustStatusBarAppearance]) {
        return ![self.twinmeApplication darkModeEnable:[self currentSpaceSettings]];
    }
    
    return NO;
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    
    if (@available(iOS 26.0, *)) {
        if (![self.twinmeApplication darkModeEnable:[self currentSpaceSettings]]) {
            return UIStatusBarStyleDarkContent;
        }
    }
    return UIStatusBarStyleLightContent;
}

- (BOOL)hidesBottomBarWhenPushed {
    
    return self.navigationController.viewControllers.count > 1;
}

- (void)updateFont {
    
}

- (void)updateColor {
    
}

- (void)updateCurrentSpace {
    
}

- (void)updateInCall {
    
}

- (void)setNavigationTitle:(NSString *)title {
    
    self.navigationBarTitle = title;
    
    if (self.navigationBarTitle) {
        self.navigationItem.title = self.navigationBarTitle;
    }
}

- (TLSpace *)currentSpace {
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    return delegate.mainViewController.space;
}

- (nonnull TLSpaceSettings *)currentSpaceSettings {
    DDLogVerbose(@"%@ currentSpaceSettings", LOG_TAG);
    
    TLSpaceSettings *spaceSettings;
    if (self.currentSpace) {
        spaceSettings = self.currentSpace.settings;
        if ([self.currentSpace.settings getBooleanWithName:PROPERTY_DEFAULT_APPEARANCE_SETTINGS defaultValue:YES]) {
            spaceSettings = self.twinmeContext.defaultSpaceSettings;
        }
    } else {
        spaceSettings = self.twinmeContext.defaultSpaceSettings;
    }
    
    return spaceSettings;
}

- (nonnull UISpace *)createUISpaceWithSpace:(nonnull TLSpace *)space service:(nonnull AbstractTwinmeService *)service withRefresh:(nonnull void (^)(void))block {
    DDLogVerbose(@"%@ createUISpaceWithSpace: %@", LOG_TAG, space);

    UISpace *uiSpace = [[UISpace alloc] initWithSpace:space defaultSpaceSettings:self.twinmeContext.defaultSpaceSettings];
    if (space.avatarId) {
        [service getImageWithSpace:space withBlock:^(UIImage *image) {
            uiSpace.avatarSpace = image;
            // [self.sideMenuViewController refreshTable];
            block();
        }];
    }
    if (space.profile) {
        [service getImageWithProfile:space.profile withBlock:^(UIImage *image) {
            uiSpace.avatar = image;
            // [self.sideMenuViewController refreshTable];
            block();
        }];
    }
    return uiSpace;
}

- (TLProfile *)defaultProfile {
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    return delegate.mainViewController.profile;
}

- (BOOL)hasCurrentSpaceNotification {
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    return [delegate.mainViewController hasCurrentSpaceNotification];
}

- (void)openSideMenu:(BOOL)animated {
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    [delegate.mainViewController openSideMenu:animated];
}

- (void)initAbstractView {
    DDLogVerbose(@"%@ initAbstractView", LOG_TAG);
    
    if (self.modalSettings) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage imageNamed:@"ActionClose"] style:UIBarButtonItemStylePlain target:self action:@selector(handleCloseTap:)];
    }
}

- (void)handleLeftAvatarTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleLeftAvatarTapGesture: %@", LOG_TAG, sender);
    
    [self openSideMenu:YES];
}

- (void)handleCloseTap:(UIBarButtonItem *)sender {
    DDLogVerbose(@"%@ handleCloseTap: %@", LOG_TAG, sender);

    [self.navigationController dismissViewControllerAnimated:YES completion:nil];
}

- (void)setLeftBarButtonItem:(nonnull AbstractTwinmeService *)service profile:(nonnull TLProfile *)profile {
    DDLogVerbose(@"%@ setLeftBarButtonItem: %@", LOG_TAG, profile);

    [service getImageWithProfile:profile withBlock:^(UIImage *image) {
        [self setLeftBarButtonItem:image];
    }];
}

- (void)getImageWithService:(nonnull AbstractTwinmeService *)service space:(nonnull TLSpace *)space withBlock:(nonnull void (^)(UIImage *_Nonnull image))block {
    DDLogVerbose(@"%@ getImageWithService: %@", LOG_TAG, space);

    if (space.avatarId) {
        [service getImageWithSpace:space withBlock:block];
    } else {
        [service getImageWithProfile:space.profile withBlock:block];
    }
}

- (void)setLeftBarButtonItem:(UIImage *)avatar {
    DDLogVerbose(@"%@ setLeftBarButtonItem: %@", LOG_TAG, avatar);

    BOOL showNotification = [self.twinmeApplication.lastVersionManager isNewVersionAvailable] || [self.twinmeApplication showBackupWarning];

    CGFloat customLeftViewWidth = DESIGN_LEFT_BUTTON_WIDTH * Design.WIDTH_RATIO;
    CGFloat avatarHeight = DESIGN_AVATAR_HEIGHT;
    if (@available(iOS 26.0, *)) {
        customLeftViewWidth = DESIGN_LEFT_BUTTON_HEIGHT;
        avatarHeight = DESIGN_LEFT_BUTTON_HEIGHT - DESIGN_AVATAR_INSET;
    }

    UIView *customLeftView = [[UIView alloc]initWithFrame:CGRectMake(0, 0, customLeftViewWidth, DESIGN_LEFT_BUTTON_HEIGHT)];
    customLeftView.userInteractionEnabled = YES;
    
    if (@available(iOS 26.0, *)) {
        UIVisualEffect *leftEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *leftEffectView = [[UIVisualEffectView alloc] initWithEffect:leftEffect];
        leftEffectView.frame = customLeftView.bounds;
        leftEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        leftEffectView.userInteractionEnabled = NO;
        leftEffectView.layer.cornerRadius = DESIGN_LEFT_BUTTON_HEIGHT * 0.5;
        leftEffectView.clipsToBounds = YES;
        [customLeftView insertSubview:leftEffectView atIndex:0];
    }
    
    UITapGestureRecognizer *leftAvatarGestureRecognizer = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleLeftAvatarTapGesture:)];
    [customLeftView addGestureRecognizer:leftAvatarGestureRecognizer];
    customLeftView.isAccessibilityElement = YES;
    
    UIImageView *avatarImageView = [[UIImageView alloc]initWithFrame:CGRectMake(0, 0, avatarHeight, avatarHeight)];
    avatarImageView.clipsToBounds = YES;
    avatarImageView.userInteractionEnabled = YES;
    avatarImageView.layer.cornerRadius = avatarHeight * 0.5;
    avatarImageView.contentMode = UIViewContentModeScaleAspectFill;
    avatarImageView.image = avatar;
    [customLeftView addSubview:avatarImageView];
    avatarImageView.center = CGPointMake(customLeftView.frame.size.width * 0.5, customLeftView.frame.size.height * 0.5);
    
    if (showNotification) {
        UIView *updateVersionView = [[UIView alloc]initWithFrame:CGRectMake(customLeftViewWidth - DESIGN_UPDATE_VERSION_HEIGHT, DESIGN_UPDATE_VERSION_MARGIN, DESIGN_UPDATE_VERSION_HEIGHT, DESIGN_UPDATE_VERSION_HEIGHT)];
        updateVersionView.backgroundColor = Design.DELETE_COLOR_RED;
        updateVersionView.clipsToBounds = YES;
        updateVersionView.layer.cornerRadius = DESIGN_UPDATE_VERSION_HEIGHT * 0.5;
        updateVersionView.layer.borderColor = Design.WHITE_COLOR.CGColor;
        updateVersionView.layer.borderWidth = 1;
        [customLeftView addSubview:updateVersionView];
    }
    
    UIBarButtonItem *leftBarButtonItem = [[UIBarButtonItem alloc]initWithCustomView:customLeftView];
    if (@available(iOS 26.0, *)) {
        leftBarButtonItem.hidesSharedBackground = YES;
    }
    
    self.navigationItem.leftBarButtonItem = leftBarButtonItem;
}

- (void)showContactWithContact:(nonnull TLContact *)contact popToRoot:(BOOL)popToRoot {
    DDLogVerbose(@"%@ showContactWithContact: %@", LOG_TAG, contact);
    
    UIViewController* viewController;
    if (contact.isTwinroom) {
        ShowRoomViewController *showRoomViewController = [[UIStoryboard storyboardWithName:@"Room" bundle:nil] instantiateViewControllerWithIdentifier:@"ShowRoomViewController"];
        [showRoomViewController initWithRoom:contact];
        viewController = showRoomViewController;
    } else {
        ShowContactViewController *showContactViewController = [[UIStoryboard storyboardWithName:@"Contact" bundle:nil] instantiateViewControllerWithIdentifier:@"ShowContactViewController"];
        [showContactViewController initWithContact:contact];
        viewController = showContactViewController;
    }
        
    if (self.navigationController && !popToRoot) {
        [self.navigationController pushViewController:viewController animated:YES];
    } else {
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
        MainViewController *mainViewController = delegate.mainViewController;
        TwinmeNavigationController *selectedNavigationController = mainViewController.selectedViewController;
        
        [CATransaction begin];
        [CATransaction setCompletionBlock:^{
            [selectedNavigationController pushViewController:viewController animated:YES];
        }];
        [selectedNavigationController popToRootViewControllerAnimated:YES];
        [CATransaction commit];
    }
}

- (void)showGroupWithGroup:(nonnull TLGroup *)group{
    DDLogVerbose(@"%@ showGroupWithGroup: %@", LOG_TAG, group);
    
    ShowGroupViewController *showGroupViewController = [[UIStoryboard storyboardWithName:@"Group" bundle:nil] instantiateViewControllerWithIdentifier:@"ShowGroupViewController"];
    [showGroupViewController initWithGroup:group];
    
    if (self.navigationController) {
        [self.navigationController pushViewController:showGroupViewController animated:YES];
    } else {
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
        MainViewController *mainViewController = delegate.mainViewController;
        TwinmeNavigationController *selectedNavigationController = mainViewController.selectedViewController;
        
        [CATransaction begin];
        [CATransaction setCompletionBlock:^{
            [selectedNavigationController pushViewController:showGroupViewController animated:YES];
        }];
        [selectedNavigationController popToRootViewControllerAnimated:YES];
        [CATransaction commit];
    }
}

- (void)hapticFeedBack:(UIImpactFeedbackStyle)style {
    DDLogVerbose(@"%@ hapticFeedBack: %ld", LOG_TAG, style);

    [Utils hapticFeedback:style];
}

- (void)finish {
    
}

- (nullable UIWindow *)currentWindow {
    DDLogVerbose(@"%@ currentWindow", LOG_TAG);
    
    UIWindow *window = self.view.window;
    
    if (window == nil) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *windowScene = (UIWindowScene *)scene;
                for (UIWindow *w in windowScene.windows) {
                    if (w.isKeyWindow) {
                        window = w;
                        break;
                    }
                }
            }
        }
    }
    
    return window;
}

@end
