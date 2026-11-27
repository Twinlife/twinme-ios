/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinme/TLProfile.h>
#import <Twinme/TLSpace.h>
#import <Twinme/TLContact.h>
#import <Twinme/TLCallReceiver.h>

#import <Utils/NSString+Utils.h>

#import "SideMenuViewController.h"
#import "UISideMenuItem.h"

#import "ShowSpaceViewController.h"
#import "FeedbackViewController.h"
#import "AccountViewController.h"
#import "WelcomeViewController.h"
#import "MessageSettingsViewController.h"
#import "SoundSettingsViewController.h"
#import "NotificationsSettingsViewController.h"
#import "PersonalizationViewController.h"
#import "ShowProfileViewController.h"
#import "EditProfileViewController.h"
#import "AddProfileViewController.h"
#import "EditSpaceViewController.h"
#import "OnboardingSpaceViewController.h"
#import "TemplateSpaceViewController.h"
#import "PrivacyViewController.h"
#import "DiagnosticsViewController.h"
#import "CoachMarkViewController.h"
#import "SubscriptionViewController.h"
#import "WebViewController.h"
#import "HelpViewController.h"
#import "AboutViewController.h"
#import "AddContactViewController.h"
#import "TwinmeSettingsItemCell.h"
#import "DefaultProfileCell.h"
#import "SideSpaceCell.h"
#import "SearchSpaceView.h"

#import "SubscribeCell.h"
#import "InAppSubscriptionViewController.h"

#import <TwinmeCommon/UIViewController+Utils.h>

#import "SettingsAdvancedViewController.h"

#import "TabBarViewController.h"
#import "UIProfile.h"
#import "UIPremiumFeature.h"
#import "CreateExternalCallViewController.h"
#import "TransferCallViewController.h"
#import "PremiumFeatureConfirmView.h"
#import "OnboardingDetailView.h"

#import "LastVersionManager.h"

#import "UISpace.h"

#import <TwinmeCommon/ApplicationDelegate.h>
#import <TwinmeCommon/CoachMark.h>
#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/MainViewController.h>
#import <TwinmeCommon/SettingsSectionHeaderView.h>
#import <TwinmeCommon/TwinmeNavigationController.h>

#import "MenuAddContactView.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

#define DELAY_COACH_MARK 0.5

static const int SETTINGS_VIEW_SECTION_COUNT = 4;

static const int HEADER_VIEW_SECTION = 0;
static const int WALLET_VIEW_SECTION = 1;
static const int SETTINGS_VIEW_SECTION = 2;
static const int SUPPORT_VIEW_SECTION = 3;

static CGFloat DESIGN_SECTION_SETTING_HEIGHT = 100;
static CGFloat DESIGN_PROFILE_CELL_HEIGHT = 160;
static CGFloat DESIGN_SPACES_MENU_WIDTH = 160;
static CGFloat DESIGN_SPACE_CELL_HEIGHT = 160;
static CGFloat DESIGN_CELL_HEIGHT = 110;

static NSString *DEFAULT_PROFILE_CELL_IDENTIFIER = @"DefaultProfileCellIdentifier";
static NSString *TWINME_SETTINGS_CELL_IDENTIFIER = @"TwinmeSettingsCellIdentifier";
static NSString *SUBSCRIBE_CELL_IDENTIFIER = @"SubscribeCellIdentifier";
static NSString *HEADER_SETTINGS_CELL_IDENTIFIER = @"HeaderSettingsViewIdentifier";
static NSString *SIDE_SPACE_CELL_IDENTIFIER = @"SideSpaceCellIdentifier";
static NSString *WALLET_CELL_IDENTIFIER = @"WalletCellIdentifier";

//
// Interface: SideMenuViewController ()
//

@interface SideMenuViewController ()<UITableViewDelegate, UITableViewDataSource, SideSpaceDelegate, CoachMarkDelegate, MenuAddContactViewDelegate, TwinmeSettingsItemDeleagte>

@property (weak, nonatomic) IBOutlet UITableView *tableView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *headerSpacesViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *headerSpacesView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *spacesTableViewWidthConstraint;
@property (weak, nonatomic) IBOutlet UITableView *spacesTableView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *separatorViewWidthConstraint;
@property (weak, nonatomic) IBOutlet UIView *separatorView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *createSpaceImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *createSpaceImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *createSpaceViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *createSpaceView;

@property (nonatomic) NSMutableArray *uiSpaces;
@property (nonatomic) UISpace *uiSpace;
@property (nonatomic) CoachMarkViewController *coachMarkViewController;
@property SearchSpaceView *searchSpaceView;

@property (nonatomic) BOOL refreshTableScheduled;

@property (nonatomic, nonnull) NSArray<UISideMenuItem *> *settingsItems;
@property (nonatomic, nonnull) NSArray<UISideMenuItem *> *supportItems;

@end

//
// Implementation: SideMenuViewController
//

#undef LOG_TAG
#define LOG_TAG @"SideMenuViewController"

@implementation SideMenuViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _uiSpaces = [[NSMutableArray alloc] init];
    }
    return self;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self initViews];
}

- (void)reloadMenu {
    DDLogVerbose(@"%@ reloadMenu", LOG_TAG);
    
    [self loadMenuItems];
    [self.spacesTableView reloadData];
    [self.tableView reloadData];
    [self updateColor];
}

- (void)setUISpaces:(NSArray *)uiSpaces {
    DDLogVerbose(@"%@ setUISpaces: %@", LOG_TAG, uiSpaces);
    
    [self.uiSpaces removeAllObjects];
    
    for (UISpace *uiSpace in uiSpaces) {
        if (!uiSpace.space.settings.isSecret || uiSpace.isCurrentSpace) {
            [self.uiSpaces addObject:uiSpace];
        }
    }
    
    if (self.uiSpaces.count > 0) {
        self.spacesTableViewWidthConstraint.constant = DESIGN_SPACES_MENU_WIDTH * Design.HEIGHT_RATIO;
    } else {
        self.spacesTableViewWidthConstraint.constant = 0;
    }
    
    [self.spacesTableView reloadData];
    [self resetContentOffset];
}

- (void)setSpace:(UISpace *)space {
    DDLogVerbose(@"%@ setSpace: %@", LOG_TAG, space);
    
    self.uiSpace = space;
}

- (void)resetContentOffset {
    DDLogVerbose(@"%@ resetContentOffset", LOG_TAG);
    
    CGFloat footerHeight = Design.DISPLAY_HEIGHT - (self.uiSpaces.count * (DESIGN_SPACE_CELL_HEIGHT * Design.HEIGHT_RATIO));
    if (footerHeight < 0) {
        footerHeight = CGFLOAT_MIN;
    }
    self.spacesTableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, Design.WIDTH_RATIO * DESIGN_SPACES_MENU_WIDTH, footerHeight)];
    
    UIWindow *window = [self currentWindow];
    CGFloat statusBarHeight = 0;
    if (window) {
        statusBarHeight = window.windowScene.statusBarManager.statusBarFrame.size.height;
    }
    
    self.headerSpacesViewHeightConstraint.constant = statusBarHeight;

    CGFloat offset = (DESIGN_SPACE_CELL_HEIGHT * Design.HEIGHT_RATIO) - statusBarHeight;
    [self.spacesTableView setContentOffset:CGPointMake(0, offset) animated:YES];
    
    if (self.coachMarkViewController) {
        [self.coachMarkViewController closeView];
        self.coachMarkViewController = nil;
    }
}

- (void)openSideMenu {
    DDLogVerbose(@"%@ openSideMenu", LOG_TAG);
    
    [self showCoachMark];
}

- (void)closeSideMenu {
    DDLogVerbose(@"%@ closeSideMenu", LOG_TAG);
    
    if (self.coachMarkViewController) {
        [self.coachMarkViewController closeView];
        self.coachMarkViewController = nil;
    }
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    if (tableView == self.tableView) {
        return SETTINGS_VIEW_SECTION_COUNT;
    }
    
    return 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath  {
    
    if (tableView == self.tableView) {
        if (indexPath.section == HEADER_VIEW_SECTION && indexPath.row == 0 && self.uiSpace.space.profile) {
            return round(DESIGN_PROFILE_CELL_HEIGHT * Design.HEIGHT_RATIO);
        }
        return round(DESIGN_CELL_HEIGHT * Design.HEIGHT_RATIO);
    }
    
    return round(DESIGN_SPACE_CELL_HEIGHT * Design.HEIGHT_RATIO);
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (tableView == self.spacesTableView || section == HEADER_VIEW_SECTION) {
        return CGFLOAT_MIN;
    }

    if (section == WALLET_VIEW_SECTION) {
        return [self.twinmeApplication showWallet] ?
            round(DESIGN_SECTION_SETTING_HEIGHT * Design.HEIGHT_RATIO) : CGFLOAT_MIN;
    }
    
    return round(DESIGN_SECTION_SETTING_HEIGHT * Design.HEIGHT_RATIO);
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForFooterInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return CGFLOAT_MIN;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ viewForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (tableView == self.spacesTableView || section == HEADER_VIEW_SECTION || (section == WALLET_VIEW_SECTION && ![self.twinmeApplication showWallet])) {
        return [[UITableViewCell alloc]init];
    }
    
    UITableViewHeaderFooterView *headerView = [tableView dequeueReusableHeaderFooterViewWithIdentifier:HEADER_SETTINGS_CELL_IDENTIFIER];
    SettingsSectionHeaderView *settingsSectionHeaderView = nil;
    if ([headerView isKindOfClass:[SettingsSectionHeaderView class]]) {
        settingsSectionHeaderView = (SettingsSectionHeaderView *)headerView;
    } else {
        settingsSectionHeaderView = [[SettingsSectionHeaderView alloc] initWithReuseIdentifier:HEADER_SETTINGS_CELL_IDENTIFIER];
    }
    
    NSString *sectionName = @"";
    
    switch (section) {
        case HEADER_VIEW_SECTION:
            sectionName = @"";
            break;
            
        case SETTINGS_VIEW_SECTION:
            sectionName = TwinmeLocalizedString(@"navigation_view_application_settings", nil);
            break;
            
        case SUPPORT_VIEW_SECTION:
            sectionName = TwinmeLocalizedString(@"navigation_view_support", nil);
            break;

        default:
            sectionName = @"";
            break;
    }
    
    [settingsSectionHeaderView bindWithTitle:sectionName backgroundColor:Design.LIGHT_GREY_BACKGROUND_COLOR hideSeparator:YES uppercaseString:YES];
    
    return settingsSectionHeaderView;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (tableView == self.spacesTableView) {
        return self.uiSpaces.count;
    }
    
    NSInteger numberOfRowsInSection;
    switch (section) {
        case HEADER_VIEW_SECTION:
            numberOfRowsInSection = self.uiSpace.space.profile ? 2 : 1;
            break;
            
        case SETTINGS_VIEW_SECTION:
            numberOfRowsInSection = self.settingsItems.count;
            break;
            
        case SUPPORT_VIEW_SECTION:
            numberOfRowsInSection = self.supportItems.count;
            break;
            
        case WALLET_VIEW_SECTION:
            numberOfRowsInSection = [self.twinmeApplication showWallet] ? 1 : 0;
            break;
            
        default:
            numberOfRowsInSection = 0;
            break;
    }
    return numberOfRowsInSection;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if (tableView == self.tableView) {
        if (indexPath.section == HEADER_VIEW_SECTION) {
            if (indexPath.row == 0 && self.uiSpace.space.profile) {
                DefaultProfileCell *cell = (DefaultProfileCell *)[tableView dequeueReusableCellWithIdentifier:DEFAULT_PROFILE_CELL_IDENTIFIER];
                if (!cell) {
                    cell = [[DefaultProfileCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:DEFAULT_PROFILE_CELL_IDENTIFIER];
                }
                
                [cell bindWithName:self.uiSpace.space.profile.name avatar:self.uiSpace.avatar];
                [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
                [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
                
                return cell;
            } else {
                TwinmeSettingsItemCell *cell = [tableView dequeueReusableCellWithIdentifier:TWINME_SETTINGS_CELL_IDENTIFIER];
                if (!cell) {
                    cell = [[TwinmeSettingsItemCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:TWINME_SETTINGS_CELL_IDENTIFIER];
                }
                
                NSString *title = self.uiSpace.space.profile ? TwinmeLocalizedString(@"main_view_add_contact", nil) : TwinmeLocalizedString(@"profile_view_add_profile", nil);
                [cell bindWithTitle:title hiddenAccessory:NO disableSetting:NO color:Design.FONT_COLOR_DEFAULT];
                [cell bindWithIcon:[UIImage imageNamed:@"ActionBarAddContact"]];
                [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
                [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
                cell.separatorView.hidden = YES;

                return cell;
            }
        } else if (indexPath.section == SUPPORT_VIEW_SECTION && indexPath.row == 0) {
            SubscribeCell *cell = [tableView dequeueReusableCellWithIdentifier:SUBSCRIBE_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[SubscribeCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SUBSCRIBE_CELL_IDENTIFIER];
            }
            
            ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
            [cell bind:[delegate.twinmeApplication isSubscribedWithFeature:TLTwinmeApplicationFeatureGroupCall] hideSeparator:NO];
            [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
            cell.separatorView.hidden = NO;
            
            return cell;
        } else {
            TwinmeSettingsItemCell *cell = [tableView dequeueReusableCellWithIdentifier:TWINME_SETTINGS_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[TwinmeSettingsItemCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:TWINME_SETTINGS_CELL_IDENTIFIER];
            }
            
            UISideMenuItem *item = nil;
            if (indexPath.section == SETTINGS_VIEW_SECTION) {
                item = self.settingsItems[indexPath.row];
            } else if (indexPath.section == SUPPORT_VIEW_SECTION) {
                item = self.supportItems[indexPath.row];
            }

            NSString *title = item.title;

            if (item.sideMenuItemType == SideMenuItemTypeAccount && indexPath.section == SUPPORT_VIEW_SECTION) {
                cell.delegate = self;
                [cell bindWithTitle:title hiddenAccessory:NO disableSetting:NO color:Design.FONT_COLOR_DEFAULT badgeTitle:TwinmeLocalizedString(@"application_new", nil) showNotification:[self.twinmeApplication showBackupWarning]];
            } else if (item.sideMenuItemType == SideMenuItemTypeAbout && indexPath.section == SUPPORT_VIEW_SECTION) {
                [cell bindWithTitle:title hiddenAccessory:NO disableSetting:NO updateAvailable:[self.twinmeApplication.lastVersionManager isNewVersionAvailable] color:Design.FONT_COLOR_DEFAULT];
            } else {
                [cell bindWithTitle:title hiddenAccessory:NO disableSetting:NO color:Design.FONT_COLOR_DEFAULT];
            }
            
            if (item.image) {
                [cell bindWithIcon:item.image];
            }
            
            [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
            cell.separatorView.hidden = indexPath.row == [tableView numberOfRowsInSection:indexPath.section] - 1;

            return cell;
        }
    } else {
        SideSpaceCell *cell = (SideSpaceCell *)[tableView dequeueReusableCellWithIdentifier:SIDE_SPACE_CELL_IDENTIFIER];
        if (!cell) {
            cell = [[SideSpaceCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SIDE_SPACE_CELL_IDENTIFIER];
        }
        
        cell.sideSpaceDelegate = self;
        UISpace *uiSpace = [self.uiSpaces objectAtIndex:indexPath.row];
        [cell bindWithSpace:uiSpace isCurrentSpace:uiSpace.isCurrentSpace isSecretSpace:NO];
    
        return cell;
    }
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    BOOL closeSideMenu = NO;
    
    if (tableView == self.tableView) {
        if (indexPath.section == SETTINGS_VIEW_SECTION || indexPath.section == SUPPORT_VIEW_SECTION) {
            UISideMenuItem *item = indexPath.section == SETTINGS_VIEW_SECTION ? self.settingsItems[indexPath.row] : self.supportItems[indexPath.row];
            switch (item.sideMenuItemType) {
                    
                case SideMenuItemTypeAppearance: {
                    PersonalizationViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"PersonalizationViewController"];
                    [self startSettings:controller];
                    break;
                }
                    
                case SideMenuItemTypeMessages: {
                    MessageSettingsViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"MessageSettingsViewController"];
                    [self startSettings:controller];
                    break;
                }
                    
                case SideMenuItemTypeSoundsEffects: {
                    SoundSettingsViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"SoundSettingsViewController"];
                    [self startSettings:controller];
                    break;
                }
                    
                case SideMenuItemTypeNotifications: {
                    NotificationsSettingsViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"NotificationsSettingsViewController"];
                    [self startSettings:controller];
                    break;
                }
                    
                case SideMenuItemTypePrivacy: {
                    PrivacyViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"PrivacyViewController"];
                    [self startSettings:controller];
                    break;
                }
                    
                case SideMenuItemTypeAdvanced: {
                    SettingsAdvancedViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"SettingsAdvancedViewController"];
                    [self startSettings:controller];
                    break;
                }
                    
                case SideMenuItemTypeSubscription: {
                    
                    if ([self.twinmeApplication isSubscribedWithFeature:TLTwinmeApplicationFeatureGroupCall]) {
                        SubscriptionViewController *subscriptionViewController = [[SubscriptionViewController alloc]initWithNibName:@"SubscriptionViewController" bundle:nil];
                        [self startSettings:subscriptionViewController];
                    } else {
                        InAppSubscriptionViewController *inAppSubscriptionViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"InAppSubscriptionViewController"];
                        [self startSettings:inAppSubscriptionViewController];
                    }
                    
                    break;
                }
                    
                case SideMenuItemTypeHelp: {
                    HelpViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"HelpViewController"];
                    [self startSettings:controller];
                    break;
                }
                    
                case SideMenuItemTypeAccount: {
                    AccountViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"AccountViewController"];
                    [self startSettings:controller];
                    break;
                }
                    
                case SideMenuItemTypeDiagnostics: {
                    DiagnosticsViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"DiagnosticsViewController"];
                    [self startSettings:controller];
                    break;
                }
                    
                case SideMenuItemTypeAbout: {
                    AboutViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"AboutViewController"];
                    [self startSettings:controller];
                    break;
                }
                    
                default:
                    break;
            }
            
        } else if (indexPath.section == HEADER_VIEW_SECTION) {
            if (indexPath.row == 1 || (indexPath.row == 0 && !self.uiSpace.space.profile)) {
                closeSideMenu = YES;
                [self addContact];
            } else if (indexPath.row == 0 && self.uiSpace.space.profile) {
                closeSideMenu = YES;
                [self showProfile];
            }
        }
    }
    
    if (closeSideMenu) {
        [self openSideMenu:NO];
    }
}

- (void)startSettings:(AbstractTwinmeViewController *)viewController {
    DDLogVerbose(@"%@ startSettings: %@", LOG_TAG, viewController);
    
    viewController.modalSettings = YES;
    TwinmeNavigationController *navigationController = [[TwinmeNavigationController alloc] initWithRootViewController:viewController];
    [self presentViewController:navigationController animated:YES completion:nil];
}

#pragma mark - TwinmeSettingsItemDeleagte

- (void)didTapSettingsBadge {
    DDLogVerbose(@"%@ didTapSettingsBadge", LOG_TAG);
    
    [self openSideMenu:NO];
    
    TwinmeNavigationController *twinmeNavigationController = [self mainNavigationController];
    AccountViewController *accountViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"AccountViewController"];
    [accountViewController startOnboarding];
    [twinmeNavigationController pushViewController:accountViewController animated:YES];
}

#pragma mark - DefaultProfileDelegate

- (void)addContact {
    DDLogVerbose(@"%@ addContact", LOG_TAG);
        
    TwinmeNavigationController *twinmeNavigationController = [self mainNavigationController];
    
    if (!self.currentSpace.profile) {
        AddProfileViewController *addProfileViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"AddProfileViewController"];
        addProfileViewController.firstProfile = YES;
        [twinmeNavigationController pushViewController:addProfileViewController animated:YES];
    } else {
        MenuAddContactView *menuAddContactView = [[MenuAddContactView alloc]init];
        menuAddContactView.menuAddContactViewDelegate = self;
        [twinmeNavigationController.tabBarController.view addSubview:menuAddContactView];
        [menuAddContactView openMenu];
    }
}

- (void)showProfile {
    DDLogVerbose(@"%@ showProfile", LOG_TAG);
        
    TwinmeNavigationController *twinmeNavigationController = [self mainNavigationController];
    
    if (self.currentSpace.profile) {
        ShowProfileViewController *showProfileViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"ShowProfileViewController"];
        [showProfileViewController initWithProfile:self.currentSpace.profile];
        [twinmeNavigationController pushViewController:showProfileViewController animated:YES];
    } else {
        AddProfileViewController *addProfileViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"AddProfileViewController"];
        addProfileViewController.firstProfile = YES;
        [twinmeNavigationController pushViewController:addProfileViewController animated:YES];
    }
}

#pragma mark - SideSpaceDelegate

- (void)showSpace:(UISpace *)uiSpace {
    DDLogVerbose(@"%@ showSpace: %@", LOG_TAG, uiSpace);
    
    [self openSideMenu:NO];
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    MainViewController *mainViewController = delegate.mainViewController;
    TwinmeNavigationController *twinmeNavigationController = [mainViewController selectedViewController];
    
    ShowSpaceViewController *showSpaceViewController = [[UIStoryboard storyboardWithName:@"Space" bundle:nil] instantiateViewControllerWithIdentifier:@"ShowSpaceViewController"];
    [showSpaceViewController initWithSpace:uiSpace.space];
    [twinmeNavigationController pushViewController:showSpaceViewController animated:YES];
}

- (void)setCurrentSpace:(UISpace *)uiSpace {
    DDLogVerbose(@"%@ editSpace: %@", LOG_TAG, uiSpace);
    
    [self openSideMenu:NO];
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    MainViewController *mainViewController = delegate.mainViewController;
    [mainViewController setCurrentSpace:uiSpace.space];
}

#pragma mark - CoachMarkDelegate

- (void)didTapCoachMarkOverlay:(CoachMarkViewController *)coachMarkViewController {
    DDLogVerbose(@"%@ didTapCoachMarkOverlay: %@", LOG_TAG, coachMarkViewController);
    
    [coachMarkViewController closeView];
    self.coachMarkViewController = nil;
}

- (void)didTapCoachMarkFeature:(CoachMarkViewController *)coachMarkViewController {
    DDLogVerbose(@"%@ didTapCoachMarkFeature: %@", LOG_TAG, coachMarkViewController);
    
    [self.twinmeApplication hideCoachMark:[[coachMarkViewController getCoachMark] coachMarkTag]];
    [coachMarkViewController closeView];
    self.coachMarkViewController = nil;
    
    [self openSideMenu:NO];
    
    TwinmeNavigationController *twinmeNavigationController = [self mainNavigationController];
    PrivacyViewController *privacyViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"PrivacyViewController"];
    [twinmeNavigationController pushViewController:privacyViewController animated:YES];
}

- (void)didLongPressCoachMarkFeature:(CoachMarkViewController *)coachMarkViewController {
    DDLogVerbose(@"%@ didLongPressCoachMarkFeature: %@", LOG_TAG, coachMarkViewController);
    
}

#pragma mark - MenuAddContactViewDelegate

- (void)menuAddContactDidSelectScan:(MenuAddContactView *)menuAddContactView {
    DDLogVerbose(@"%@ menuAddContactDidSelectScan: %@", LOG_TAG, menuAddContactView);
    
    [menuAddContactView removeFromSuperview];
    
    TwinmeNavigationController *twinmeNavigationController = [self mainNavigationController];
    
    AddContactViewController *addContactViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"AddContactViewController"];
    [addContactViewController initWithProfile:self.currentSpace.profile invitationMode:InvitationModeScan];
    [twinmeNavigationController pushViewController:addContactViewController animated:YES];
}

- (void)menuAddContactDidSelectInvite:(MenuAddContactView *)menuAddContactView {
    DDLogVerbose(@"%@ menuAddContactDidSelectInvite: %@", LOG_TAG, menuAddContactView);
    
    [menuAddContactView removeFromSuperview];
    
    TwinmeNavigationController *twinmeNavigationController = [self mainNavigationController];
    
    AddContactViewController *addContactViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"AddContactViewController"];
    [addContactViewController initWithProfile:self.currentSpace.profile invitationMode:InvitationModeInvite];
    [twinmeNavigationController pushViewController:addContactViewController animated:YES];
}

- (void)cancelMenuAddContactView:(MenuAddContactView *)menuAddContactView {
    DDLogVerbose(@"%@ cancelMenuAddContactView: %@", LOG_TAG, menuAddContactView);
    
    [menuAddContactView removeFromSuperview];
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
        
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    self.tableView.tableHeaderView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, Design.DISPLAY_WIDTH, CGFLOAT_MIN)];
    self.tableView.tableFooterView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, Design.DISPLAY_WIDTH, CGFLOAT_MIN)];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.sectionHeaderHeight = 0;
    self.tableView.sectionFooterHeight = 0;
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    [self.tableView registerNib:[UINib nibWithNibName:@"TwinmeSettingsItemCell" bundle:nil] forCellReuseIdentifier:TWINME_SETTINGS_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsSectionHeaderView" bundle:nil] forHeaderFooterViewReuseIdentifier:HEADER_SETTINGS_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"DefaultProfileCell" bundle:nil] forCellReuseIdentifier:DEFAULT_PROFILE_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SubscribeCell" bundle:nil] forCellReuseIdentifier:SUBSCRIBE_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"WalletCell" bundle:nil] forCellReuseIdentifier:WALLET_CELL_IDENTIFIER];
    
    self.searchSpaceView = [[SearchSpaceView alloc]init];
    UITapGestureRecognizer *tapSearchGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleSearchTapGesture:)];
    [self.searchSpaceView addGestureRecognizer:tapSearchGesture];
    
    self.spacesTableViewWidthConstraint.constant = DESIGN_SPACES_MENU_WIDTH * Design.HEIGHT_RATIO;
    self.spacesTableView.tableHeaderView = self.searchSpaceView;
    self.spacesTableView.delegate = self;
    self.spacesTableView.dataSource = self;
    self.spacesTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.spacesTableView.sectionHeaderHeight = 0;
    self.spacesTableView.sectionFooterHeight = 0;
    self.spacesTableView.showsVerticalScrollIndicator = NO;
    self.spacesTableView.backgroundColor = Design.WHITE_COLOR;
    [self.spacesTableView registerNib:[UINib nibWithNibName:@"SideSpaceCell" bundle:nil] forCellReuseIdentifier:SIDE_SPACE_CELL_IDENTIFIER];
    
    self.separatorView.backgroundColor = Design.SEPARATOR_COLOR_GREY;
    self.separatorViewWidthConstraint.constant = Design.SEPARATOR_HEIGHT;
    
    UIWindow *window = [self currentWindow];
    CGFloat statusBarHeight = 0;
    if (window) {
        statusBarHeight = window.windowScene.statusBarManager.statusBarFrame.size.height;
    }
    
    self.headerSpacesViewHeightConstraint.constant = statusBarHeight;
    self.headerSpacesView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    
    self.createSpaceImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.createSpaceImageView.tintColor = Design.BLACK_COLOR;
    
    self.createSpaceViewHeightConstraint.constant *= Design.HEIGHT_RATIO;

    self.createSpaceView.userInteractionEnabled = YES;
    self.createSpaceView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    
    UITapGestureRecognizer *tapCreateSpaceGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleCreateSpaceTapGesture:)];
    [self.createSpaceView addGestureRecognizer:tapCreateSpaceGesture];

    [self loadMenuItems];
}

- (void)loadMenuItems {
    DDLogVerbose(@"%@ loadMenuItems", LOG_TAG);
    
    self.settingsItems = @[
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeAppearance],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeMessages],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeNotifications],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeSoundsEffects],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypePrivacy],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeAdvanced]
    ];
    
    self.supportItems = @[
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeSubscription],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeHelp],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeAccount],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeDiagnostics],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeAbout]
    ];
}

- (void)handleSearchTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleHiddenModeTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self openSideMenu:NO];
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
        MainViewController *mainViewController = delegate.mainViewController;
        [mainViewController searchSecretSpace];
    }
}

- (void)handleCreateSpaceTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleCreateSpaceTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self openSideMenu:NO];
        
        ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
       
        if ([self.twinmeApplication startOnboarding:OnboardingTypeSpace]) {
            MainViewController *mainViewController = delegate.mainViewController;
            OnboardingSpaceViewController *onboardingSpaceViewController = [[UIStoryboard storyboardWithName:@"Space" bundle:nil] instantiateViewControllerWithIdentifier:@"OnboardingSpaceViewController"];
            [onboardingSpaceViewController showInView:mainViewController hideFirstPart:NO];
        } else {
            MainViewController *mainViewController = delegate.mainViewController;
            TwinmeNavigationController *selectedNavigationController = mainViewController.selectedViewController;
            TemplateSpaceViewController *templateSpaceViewController = [[UIStoryboard storyboardWithName:@"Space" bundle:nil] instantiateViewControllerWithIdentifier:@"TemplateSpaceViewController"];
            [selectedNavigationController pushViewController:templateSpaceViewController animated:YES];
        }
    }
}

- (void)showCoachMark {
    DDLogVerbose(@"%@ showCoachMark", LOG_TAG);
    
    if ([self.twinmeApplication showCoachMark:TAG_COACH_MARK_PRIVACY]) {
        dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, (int64_t)(DELAY_COACH_MARK * NSEC_PER_SEC));
        dispatch_after(popTime, dispatch_get_main_queue(), ^(void){
            NSUInteger row = [self.settingsItems indexOfObjectPassingTest:^BOOL(UISideMenuItem *item, NSUInteger idx, BOOL *stop) {
                return item.sideMenuItemType == SideMenuItemTypePrivacy;
            }];
            if (row == NSNotFound) {
                return;
            }
            CGRect rectCell = [self.tableView rectForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:SETTINGS_VIEW_SECTION]];
            self.coachMarkViewController = (CoachMarkViewController *)[self.storyboard instantiateViewControllerWithIdentifier:@"CoachMarkViewController"];
            CGRect clipRect = CGRectMake(self.tableView.frame.origin.x + rectCell.origin.x, self.tableView.frame.origin.y + rectCell.origin.y, rectCell.size.width, rectCell.size.height);
            CoachMark *coachMark = [[CoachMark alloc]initWithMessage:TwinmeLocalizedString(@"privacy_view_coach_mark", nil) tag:TAG_COACH_MARK_PRIVACY alignLeft:YES onTop:NO featureRect:clipRect featureRadius:0];
            [self.coachMarkViewController initWithCoachMark:coachMark];
            self.coachMarkViewController.delegate = self;
            [self.coachMarkViewController showInView:self];
        });
    }
}

- (nullable TwinmeNavigationController *)mainNavigationController {
    DDLogVerbose(@"%@ mainNavigationController", LOG_TAG);
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    return [delegate.mainViewController selectedViewController];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    self.spacesTableView.backgroundColor = Design.WHITE_COLOR;
    self.headerSpacesView.backgroundColor = Design.WHITE_COLOR;
    self.separatorView.backgroundColor = Design.SEPARATOR_COLOR_GREY;
    self.createSpaceImageView.tintColor = Design.BLACK_COLOR;
    self.createSpaceView.backgroundColor = Design.WHITE_COLOR;
    [self.searchSpaceView updateColor];
}

- (void)refreshTable {
    DDLogVerbose(@"%@ refreshTable", LOG_TAG);

    // Schedule only one table reload for possibly several asynchronous fetch of images.
    if (!self.refreshTableScheduled) {
        self.refreshTableScheduled = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.refreshTableScheduled = NO;
            [self.tableView reloadData];
        });
    }
}

@end
