/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinme/TLProfile.h>
#import <Twinme/TLContact.h>
#import <Twinme/TLCallReceiver.h>

#import <Utils/NSString+Utils.h>

#import "SideMenuViewController.h"
#import "UISideMenuItem.h"

#import "EditProfileViewController.h"
#import "ShowProfileViewController.h"
#import "FeedbackViewController.h"
#import "MessageSettingsViewController.h"
#import "WebViewController.h"
#import "TwinmeSettingsItemCell.h"
#import "DefaultProfileCell.h"
#import "AddProfileViewController.h"
#import "AccountViewController.h"
#import "SoundSettingsViewController.h"
#import "NotificationsSettingsViewController.h"
#import "PersonalizationViewController.h"
#import "SettingsAdvancedViewController.h"
#import "AddContactViewController.h"
#import "WelcomeViewController.h"
#import "HelpViewController.h"
#import "AboutViewController.h"
#import "PremiumServicesViewController.h"
#import "PrivacyViewController.h"
#import "DiagnosticsViewController.h"
#import "CoachMarkViewController.h"
#import "SubscriptionViewController.h"

#import <TwinmeCommon/ApplicationDelegate.h>
#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/MainViewController.h>
#import <TwinmeCommon/SettingsSectionHeaderView.h>
#import <TwinmeCommon/TwinmeNavigationController.h>
#import <TwinmeCommon/UIViewController+Utils.h>

#import "TabBarViewController.h"
#import "UIProfile.h"
#import "UIPremiumFeature.h"
#import "PremiumFeatureConfirmView.h"
#import "OnboardingDetailView.h"
#import "MenuAddContactView.h"

#import "LastVersionManager.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

#define DELAY_COACH_MARK 0.5

static const int SETTINGS_VIEW_SECTION_COUNT = 3;

static const int HEADER_VIEW_SECTION = 0;
static const int SETTINGS_VIEW_SECTION = 1;
static const int SUPPORT_VIEW_SECTION = 2;

static CGFloat DESIGN_SECTION_SETTING_HEIGHT = 100;
static CGFloat DESIGN_CELL_HEIGHT = 110;
static CGFloat DESIGN_PROFILES_MENU_WIDTH = 160;
static CGFloat DESIGN_PROFILE_CELL_HEIGHT = 160;
static CGFloat DESIGN_LIST_PROFILE_CELL_HEIGHT = 160;

static NSString *DEFAULT_PROFILE_CELL_IDENTIFIER = @"DefaultProfileCellIdentifier";
static NSString *TWINME_SETTINGS_CELL_IDENTIFIER = @"TwinmeSettingsCellIdentifier";
static NSString *HEADER_SETTINGS_CELL_IDENTIFIER = @"HeaderSettingsViewIdentifier";

//
// Interface: SideMenuViewController ()
//

@interface SideMenuViewController ()<UITableViewDelegate, UITableViewDataSource, CoachMarkDelegate, MenuAddContactViewDelegate, TwinmeSettingsItemDeleagte>

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *profilesTableViewWidthConstraint;
@property (weak, nonatomic) IBOutlet UITableView *profilesTableView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *separatorViewWidthConstraint;
@property (weak, nonatomic) IBOutlet UIView *separatorView;

@property (weak, nonatomic) IBOutlet UITableView *tableView;

@property (nonatomic) CoachMarkViewController *coachMarkViewController;

@property (nonatomic) NSArray *uiProfiles;
@property (nonatomic) UIProfile *uiProfile;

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

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self initViews];
}

- (void)reloadMenu {
    DDLogVerbose(@"%@ reloadMenu", LOG_TAG);
    
    [self loadMenuItems];
    [self.tableView reloadData];
    [self updateColor];
}

- (void)setProfile:(UIProfile *)profile {
    DDLogVerbose(@"%@ setProfile: %@", LOG_TAG, profile);
    
    self.uiProfile = profile;
    [self reloadMenu];
}

- (void)updateUIProfiles:(NSArray<UIProfile *> *)uiProfiles {
    DDLogVerbose(@"%@ updateUIProfiles: %@", LOG_TAG, uiProfiles);
    
    self.uiProfiles = uiProfiles;

    if (self.uiProfiles.count > 1) {
        self.profilesTableViewWidthConstraint.constant = DESIGN_PROFILES_MENU_WIDTH * Design.HEIGHT_RATIO;
        self.separatorView.hidden = NO;
        self.separatorViewWidthConstraint.constant = Design.SEPARATOR_HEIGHT;
    } else {
        self.profilesTableViewWidthConstraint.constant = 0;
        self.separatorView.hidden = YES;
        self.separatorViewWidthConstraint.constant = 0;
    }
    
    [self.profilesTableView reloadData];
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

- (void)refreshTable {
    DDLogVerbose(@"%@ refreshTable", LOG_TAG);

    // Schedule only one table reload for possibly several asynchronous fetch of images.
    if (!self.refreshTableScheduled) {
        self.refreshTableScheduled = YES;
        dispatch_async(dispatch_get_main_queue(), ^{
            self.refreshTableScheduled = NO;
            [self.profilesTableView reloadData];
        });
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
        if (indexPath.section == HEADER_VIEW_SECTION && indexPath.row == 0 && self.uiProfile) {
            return round(DESIGN_PROFILE_CELL_HEIGHT * Design.HEIGHT_RATIO);
        }
        return round(DESIGN_CELL_HEIGHT * Design.HEIGHT_RATIO);
    }
    
    return round(DESIGN_LIST_PROFILE_CELL_HEIGHT * Design.HEIGHT_RATIO);
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (tableView == self.profilesTableView || section == HEADER_VIEW_SECTION) {
        return CGFLOAT_MIN;
    }

    return round(DESIGN_SECTION_SETTING_HEIGHT * Design.HEIGHT_RATIO);
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForFooterInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return CGFLOAT_MIN;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ viewForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (tableView == self.profilesTableView || section == HEADER_VIEW_SECTION) {
        return nil;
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
    
    if (tableView == self.profilesTableView) {
        if (self.uiProfiles.count > 1) {
            return self.uiProfiles.count;
        }
        
        return 0;
    }
    
    NSInteger numberOfRowsInSection;
    switch (section) {
        case HEADER_VIEW_SECTION:
            numberOfRowsInSection = self.uiProfile ? 2 : 1;
            break;
            
        case SETTINGS_VIEW_SECTION:
            numberOfRowsInSection = self.settingsItems.count;
            break;
            
        case SUPPORT_VIEW_SECTION:
            numberOfRowsInSection = self.supportItems.count;
            break;
            
        default:
            numberOfRowsInSection = 0;
            break;
    }
    return numberOfRowsInSection;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if (indexPath.section == HEADER_VIEW_SECTION) {
        if (indexPath.row == 0 && self.uiProfile) {
            DefaultProfileCell *cell = (DefaultProfileCell *)[tableView dequeueReusableCellWithIdentifier:DEFAULT_PROFILE_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[DefaultProfileCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:DEFAULT_PROFILE_CELL_IDENTIFIER];
            }
            
            [cell bindWithName:self.uiProfile.name avatar:self.uiProfile.avatar];
            
            [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
            
            return cell;
        } else {
            TwinmeSettingsItemCell *cell = [tableView dequeueReusableCellWithIdentifier:TWINME_SETTINGS_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[TwinmeSettingsItemCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:TWINME_SETTINGS_CELL_IDENTIFIER];
            }
                        
            NSString *title = self.uiProfile ? TwinmeLocalizedString(@"main_view_add_contact", nil) : TwinmeLocalizedString(@"profile_view_add_profile", nil);
            [cell bindWithTitle:title hiddenAccessory:NO disableSetting:NO color:Design.FONT_COLOR_DEFAULT];
            [cell bindWithIcon:[UIImage imageNamed:@"ActionBarAddContact"]];
            [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
            cell.separatorView.hidden = YES;

            return cell;
        }
        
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
                    
                case SideMenuItemTypePremium: {
                    PremiumServicesViewController *controller = [self.storyboard instantiateViewControllerWithIdentifier:@"PremiumServicesViewController"];
                    controller.hideDoNotShow = YES;
                    TwinmeNavigationController *navigationController = [[TwinmeNavigationController alloc] initWithRootViewController:controller];
                    [self presentViewController:navigationController animated:YES completion:nil];
                    break;
                }
                    
                default:
                    break;
            }
            
        } else if (indexPath.section == HEADER_VIEW_SECTION) {
            if (indexPath.row == 1 || (indexPath.row == 0 && !self.uiProfile)) {
                closeSideMenu = YES;
                [self addContact];
            } else if (indexPath.row == 0 && self.uiProfile) {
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
    
    if (!self.defaultProfile) {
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
    
    if (self.defaultProfile) {
        ShowProfileViewController *showProfileViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"ShowProfileViewController"];
        [showProfileViewController initWithProfile:self.defaultProfile isActive:YES];
        [twinmeNavigationController pushViewController:showProfileViewController animated:YES];
    } else {
        AddProfileViewController *addProfileViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"AddProfileViewController"];
        addProfileViewController.firstProfile = YES;
        [twinmeNavigationController pushViewController:addProfileViewController animated:YES];
    }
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
    [addContactViewController initWithProfile:self.defaultProfile invitationMode:InvitationModeScan];
    [twinmeNavigationController pushViewController:addContactViewController animated:YES];
}

- (void)menuAddContactDidSelectInvite:(MenuAddContactView *)menuAddContactView {
    DDLogVerbose(@"%@ menuAddContactDidSelectInvite: %@", LOG_TAG, menuAddContactView);
    
    [menuAddContactView removeFromSuperview];
    
    TwinmeNavigationController *twinmeNavigationController = [self mainNavigationController];
    
    AddContactViewController *addContactViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"AddContactViewController"];
    [addContactViewController initWithProfile:self.defaultProfile invitationMode:InvitationModeInvite];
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
    
    self.profilesTableViewWidthConstraint.constant = DESIGN_PROFILES_MENU_WIDTH * Design.HEIGHT_RATIO;
    self.profilesTableView.delegate = self;
    self.profilesTableView.dataSource = self;
    self.profilesTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.profilesTableView.sectionHeaderHeight = 0;
    self.profilesTableView.sectionFooterHeight = 0;
    self.profilesTableView.showsVerticalScrollIndicator = NO;
    self.profilesTableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    
    self.separatorView.backgroundColor = Design.SEPARATOR_COLOR_GREY;
    self.separatorViewWidthConstraint.constant = Design.SEPARATOR_HEIGHT;
    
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
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeHelp],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeAccount],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeDiagnostics],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypeAbout],
        [[UISideMenuItem alloc] initWithType:SideMenuItemTypePremium]
    ];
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
            
            UIWindow *window = [self currentWindow];
            CGFloat safeAreaInset;
            if (window) {
                safeAreaInset = window.safeAreaInsets.top;
            } else {
                safeAreaInset = self.view.safeAreaInsets.top;
            }
            
            CGRect clipRect = CGRectMake(self.tableView.frame.origin.x + rectCell.origin.x, self.tableView.frame.origin.y + rectCell.origin.y + safeAreaInset, rectCell.size.width, rectCell.size.height);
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
}

@end
