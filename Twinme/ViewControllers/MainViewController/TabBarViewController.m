/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Utils/NSString+Utils.h>

#import "TabBarViewController.h"

#import "EditProfileViewController.h"
#import "SpacesViewController.h"

#import "HistoryViewController.h"
#import "ContactsViewController.h"
#import "ConversationsViewController.h"
#import "NotificationViewController.h"
#import "UIGroupConversation.h"
#import "OnboardingSpaceViewController.h"
#import <TwinmeCommon/MainViewController.h>

#import <TwinmeCommon/ApplicationDelegate.h>
#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/TwinmeApplication.h>
#import <TwinmeCommon/TwinmeNavigationController.h>
#import <TwinmeCommon/Utils.h>

#import "UIView+Toast.h"
#import <TwinmeCommon/UIColor+Hex.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_TAB_ICON_INSET;

//
// Interface: TabBarViewController ()
//

@interface TabBarViewController ()<UITabBarControllerDelegate>

@property (nonatomic) SpacesViewController *spacesViewController;
@property (nonatomic) HistoryViewController *historyViewController;
@property (nonatomic) ContactsViewController *contactsViewController;
@property (nonatomic) ConversationsViewController *conversationsViewController;
@property (nonatomic) NotificationViewController *notificationsViewController;

@property (nonatomic) BOOL hasPendingNotifications;

@end

//
// Implementation: TabBarViewController
//

#undef LOG_TAG
#define LOG_TAG @"TabBarViewController"

@implementation TabBarViewController

#pragma mark - UIViewController

+ (void)initialize {
    DDLogVerbose(@"%@ initialize", LOG_TAG);
    
    DESIGN_TAB_ICON_INSET = 6.f;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self initViewsController];
}

- (void)viewDidAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewDidAppear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
    [super viewDidAppear:animated];
    
    [self updateColor];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
    [super viewWillDisappear:animated];
}

- (void)updateNotifications:(BOOL)hasPendingNotifications {
    DDLogVerbose(@"%@ updateNotifications: %@", LOG_TAG, hasPendingNotifications ? @"YES" : @"NO");
    
    self.hasPendingNotifications = hasPendingNotifications;
    
    UIImage *badgeImage;
    if (@available(iOS 26.0, *)) {
        badgeImage = [self notificationBadgeImage:Design.BLACK_COLOR];
    } else {
        badgeImage = [UIImage imageNamed:@"TabBarNotificationBadgeGrey"];
    }
    
    UIImage *image = self.hasPendingNotifications ? badgeImage : [UIImage imageNamed:@"TabBarNotificationGrey"];
    UIImage *selectedImage = self.hasPendingNotifications ? [self notificationBadgeImage:Design.MAIN_COLOR] : [UIImage imageNamed:@"TabBarNotificationBlue"];
    
    self.notificationsViewController.tabBarItem.image = image;
    self.notificationsViewController.tabBarItem.selectedImage = selectedImage;
}

- (void)updateSpace {
    DDLogVerbose(@"%@ updateSpace", LOG_TAG);
    
    if (self.selectedIndex == 0) {
        [self.spacesViewController updateCurrentSpace];
    }
}

- (void)setCurrentSpace {
    DDLogVerbose(@"%@ setCurrentSpace", LOG_TAG);
    
    [self.spacesViewController updateCurrentSpace];
    [self.historyViewController updateCurrentSpace];
    [self.contactsViewController updateCurrentSpace];
    [self.conversationsViewController updateCurrentSpace];
    [self.notificationsViewController updateCurrentSpace];
}

- (void)tabBar:(UITabBar *)tabBar didSelectItem:(UITabBarItem *)item {
    DDLogVerbose(@"%@ tabBar: %@ didSelectItem: %@", LOG_TAG, tabBar, item);
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    TwinmeApplication *twinmeApplication = [delegate twinmeApplication];
    [Utils hapticFeedback:UIImpactFeedbackStyleLight];
    
    if (item.tag == 0) {
        MainViewController *mainViewController = delegate.mainViewController;
        if (mainViewController.space && [twinmeApplication showSpaceOnboarding]) {
            OnboardingSpaceViewController *onboardingSpaceViewController = [[UIStoryboard storyboardWithName:@"Space" bundle:nil] instantiateViewControllerWithIdentifier:@"OnboardingSpaceViewController"];
            [onboardingSpaceViewController showInView:mainViewController hideFirstPart:NO];
        }
        [twinmeApplication hideSpaceOnboarding];
    }
}

#pragma mark - Private methods

- (void)initViewsController {
    DDLogVerbose(@"%@ initViewsController", LOG_TAG);
    
    self.delegate = self;
    
    [self updateTabBarAppearance];
    
    UIEdgeInsets iconInset = UIEdgeInsetsMake(DESIGN_TAB_ICON_INSET, 0, -DESIGN_TAB_ICON_INSET, 0);
    self.spacesViewController = [[UIStoryboard storyboardWithName:@"Space" bundle:nil] instantiateViewControllerWithIdentifier:@"SpacesViewController"];
    self.spacesViewController.tabBarItem = [[UITabBarItem alloc] initWithTitle:nil image:[UIImage imageNamed:@"TabBarSpacesGrey"] tag:TabBarTypeSpaces];
    self.spacesViewController.tabBarItem.imageInsets = iconInset;
    self.spacesViewController.tabBarItem.accessibilityLabel = TwinmeLocalizedString(@"settings_space_view_space_category_title", nil);
    
    TwinmeNavigationController *spacesNavigationController = [[TwinmeNavigationController alloc]initWithRootViewController:self.spacesViewController];
    
    self.historyViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"HistoryViewController"];
    self.historyViewController.tabBarItem = [[UITabBarItem alloc] initWithTitle:nil image:[UIImage imageNamed:@"TabBarCallGrey"] tag:TabBarTypeRecents];
    self.historyViewController.tabBarItem.imageInsets = iconInset;
    self.historyViewController.tabBarItem.accessibilityLabel = TwinmeLocalizedString(@"calls_view_title", nil);
    
    TwinmeNavigationController *historyNavigationController = [[TwinmeNavigationController alloc] initWithRootViewController:self.historyViewController];
    
    self.contactsViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"ContactsViewController"];
    self.contactsViewController.tabBarItem = [[UITabBarItem alloc] initWithTitle:nil image:[UIImage imageNamed:@"TabBarContactsGrey"] tag:TabBarTypeContacts];
    self.contactsViewController.tabBarItem.imageInsets = iconInset;
    self.contactsViewController.tabBarItem.accessibilityLabel = TwinmeLocalizedString(@"contacts_view_title", nil);
    
    TwinmeNavigationController *contactsNavigationController = [[TwinmeNavigationController alloc] initWithRootViewController:self.contactsViewController];
    
    self.conversationsViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"ConversationsViewController"];
    self.conversationsViewController.tabBarItem = [[UITabBarItem alloc] initWithTitle:nil image:[UIImage imageNamed:@"TabBarChatGrey"] tag:TabBarTypeConversations];
    self.conversationsViewController.tabBarItem.imageInsets = iconInset;
    self.conversationsViewController.tabBarItem.accessibilityLabel = TwinmeLocalizedString(@"conversations_view_title", nil);
    
    TwinmeNavigationController *conversationsNavigationController = [[TwinmeNavigationController alloc] initWithRootViewController:self.conversationsViewController];
    
    self.notificationsViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"NotificationViewController"];
    self.notificationsViewController.tabBarItem = [[UITabBarItem alloc] initWithTitle:nil image:[UIImage imageNamed:@"TabBarNotificationGrey"] tag:TabBarTypeNotifications];
    self.notificationsViewController.tabBarItem.imageInsets = iconInset;
    self.notificationsViewController.tabBarItem.accessibilityLabel = TwinmeLocalizedString(@"application_notifications", nil);
    
    TwinmeNavigationController *notificationsNavigationController = [[TwinmeNavigationController alloc] initWithRootViewController:self.notificationsViewController];
    
    NSArray *viewControllers = [NSArray arrayWithObjects:spacesNavigationController, historyNavigationController, contactsNavigationController, conversationsNavigationController, notificationsNavigationController,  nil];
    
    [self setViewControllers:viewControllers animated:YES];
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    TwinmeApplication *twinmeApplication = [delegate twinmeApplication];
    
    self.selectedIndex = twinmeApplication.defaultTab;
    
    [self updateColor];
}

- (UIImage *)tintImageWithColor:(UIImage *)image color:(UIColor *)color {
    DDLogVerbose(@"%@ tintImageWithColor: %@ color: %@", LOG_TAG, image, color);
    
    UIGraphicsBeginImageContextWithOptions(image.size, NO, image.scale);
    
    CGContextRef context = UIGraphicsGetCurrentContext();
    [color setFill];
    CGContextTranslateCTM(context, 0, image.size.height);
    CGContextScaleCTM(context, 1.0, -1.0);
    CGContextClipToMask(context, CGRectMake(0, 0, image.size.width, image.size.height), [image CGImage]);
    CGContextFillRect(context, CGRectMake(0, 0, image.size.width, image.size.height));
    
    UIImage *tintedImage = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    
    return tintedImage;
}

- (UIImage *)notificationBadgeImage:(UIColor *)color {
    DDLogVerbose(@"%@ notificationBadgeImage", LOG_TAG);
    
    UIImage *imageNotitification = [self tintImageWithColor:[UIImage imageNamed:@"TabBarNotification"] color:color];
    UIImage *imageBadge = [UIImage imageNamed:@"TabBarNotificationBadge"];
    CGSize size = CGSizeMake(imageNotitification.size.width, imageNotitification.size.height);
    
    UIGraphicsBeginImageContextWithOptions(size, NO, imageNotitification.scale);
    
    [imageNotitification drawInRect:CGRectMake(0, 0, size.width, size.height)];
    [imageBadge drawInRect:CGRectMake(0, 0, size.width, size.height)];
    
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    [self updateTabBarAppearance];
    
    UIEdgeInsets iconInset = UIEdgeInsetsMake(DESIGN_TAB_ICON_INSET, 0, -DESIGN_TAB_ICON_INSET, 0);
    self.spacesViewController.tabBarItem = [[UITabBarItem alloc] initWithTitle:nil image:[UIImage imageNamed:@"TabBarSpacesGrey"] tag:TabBarTypeSpaces];
    self.spacesViewController.tabBarItem.imageInsets = iconInset;
    self.spacesViewController.tabBarItem.accessibilityLabel = TwinmeLocalizedString(@"settings_space_view_space_category_title", nil);
    
    self.historyViewController.tabBarItem = [[UITabBarItem alloc] initWithTitle:nil image:[UIImage imageNamed:@"TabBarCallGrey"] tag:TabBarTypeRecents];
    self.historyViewController.tabBarItem.imageInsets = iconInset;
    self.historyViewController.tabBarItem.accessibilityLabel = TwinmeLocalizedString(@"calls_view_title", nil);
    
    self.contactsViewController.tabBarItem = [[UITabBarItem alloc] initWithTitle:nil image:[UIImage imageNamed:@"TabBarContactsGrey"] tag:TabBarTypeContacts];
    self.contactsViewController.tabBarItem.imageInsets = iconInset;
    self.contactsViewController.tabBarItem.accessibilityLabel = TwinmeLocalizedString(@"contacts_view_title", nil);
    
    self.conversationsViewController.tabBarItem = [[UITabBarItem alloc] initWithTitle:nil image:[UIImage imageNamed:@"TabBarChatGrey"] tag:TabBarTypeConversations];
    self.conversationsViewController.tabBarItem.imageInsets = iconInset;
    self.conversationsViewController.tabBarItem.accessibilityLabel = TwinmeLocalizedString(@"conversations_view_title", nil);
    
    UIImage *badgeImage;
    if (@available(iOS 26.0, *)) {
        badgeImage = [self notificationBadgeImage:Design.BLACK_COLOR];
    } else {
        badgeImage = [UIImage imageNamed:@"TabBarNotificationBadgeGrey"];
    }
    
    UIImage *image = self.hasPendingNotifications ? badgeImage : [UIImage imageNamed:@"TabBarNotificationGrey"];
    UIImage *selectedImage = self.hasPendingNotifications ? [self notificationBadgeImage:Design.MAIN_COLOR] : [UIImage imageNamed:@"TabBarNotificationBlue"];
    
    self.notificationsViewController.tabBarItem.image = image;
    self.notificationsViewController.tabBarItem.selectedImage = selectedImage;
    self.notificationsViewController.tabBarItem.accessibilityLabel = TwinmeLocalizedString(@"application_notifications", nil);
}

- (void)updateTabBarAppearance {
    DDLogVerbose(@"%@ updateTabBarAppearance", LOG_TAG);
    
    [self.tabBar setTintColor:Design.MAIN_COLOR];
    [self.tabBar setUnselectedItemTintColor:Design.BLACK_COLOR];
    
    UITabBarAppearance *tabBarAppearance = [self.tabBar standardAppearance];
    
    if (@available(iOS 26.0, *)) {
        [tabBarAppearance configureWithTransparentBackground];
        [self.tabBar setTranslucent:YES];
    } else {
        [tabBarAppearance configureWithOpaqueBackground];
        [self.tabBar setTranslucent:NO];
    }
    
    tabBarAppearance.backgroundColor = Design.WHITE_COLOR;
    
    UITabBarItemAppearance *tabBarItemAppearance = [tabBarAppearance compactInlineLayoutAppearance];
    tabBarItemAppearance.selected.iconColor = Design.MAIN_COLOR;
    tabBarItemAppearance.normal.iconColor = Design.BLACK_COLOR;
    
    UITabBarItemAppearance *tabBarItemInlineAppearance = [tabBarAppearance inlineLayoutAppearance];
    tabBarItemInlineAppearance.selected.iconColor = Design.MAIN_COLOR;
    tabBarItemInlineAppearance.normal.iconColor = Design.BLACK_COLOR;
    
    UITabBarItemAppearance *tabBarItemStackedAppearance = [tabBarAppearance stackedLayoutAppearance];
    tabBarItemStackedAppearance.selected.iconColor = Design.MAIN_COLOR;
    tabBarItemStackedAppearance.normal.iconColor = Design.BLACK_COLOR;
    
    self.tabBar.standardAppearance = tabBarAppearance;
    self.tabBar.scrollEdgeAppearance = tabBarAppearance;
    self.tabBar.barTintColor = Design.WHITE_COLOR;
}

@end
