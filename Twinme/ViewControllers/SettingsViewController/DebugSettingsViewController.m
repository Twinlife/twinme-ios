/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinme/TLTwinmeContext.h>
#import <TwinmeCommon/Design.h>

#import <Utils/NSString+Utils.h>

#import "DebugSettingsViewController.h"
#import "MessageSettingsViewController.h"

#import "SettingsItemCell.h"
#import "ResetSettingsCell.h"

#import "SwitchView.h"

#import <TwinmeCommon/SettingsSectionHeaderView.h>


#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_RESET_HEIGHT = 160;

static NSString *SETTINGS_CELL_IDENTIFIER = @"SettingsCellIdentifier";
static NSString *HEADER_SETTINGS_CELL_IDENTIFIER = @"HeaderSettingsViewIdentifier";
static NSString *RESET_SETTINGS_CELL_IDENTIFIER = @"ResetSettingsCellIdentifier";

//
// Interface: DebugSettingsViewController ()
//

@interface DebugSettingsViewController ()<SettingsActionDelegate>

@property (weak, nonatomic) IBOutlet UITableView *tableView;

@end

//
// Implementation: DebugSettingsViewController
//

#undef LOG_TAG
#define LOG_TAG @"DebugSettingsViewController"

@implementation DebugSettingsViewController

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self initViews];
}

#pragma mark - SettingsActionDelegate

- (void)switchChangeValue:(SwitchView *)updatedSwitch {
    DDLogVerbose(@"%@ switchChangeValue: %@", LOG_TAG, updatedSwitch);
    
    [self.twinmeApplication setShowOnboardingType:(int)updatedSwitch.tag state:updatedSwitch.isOn];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    return 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath  {
    DDLogVerbose(@"%@ tableView: %@ heightForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);

    return Design.SETTING_CELL_HEIGHT;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return Design.SETTING_SECTION_HEIGHT;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForFooterInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return DESIGN_RESET_HEIGHT * Design.HEIGHT_RATIO;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ viewForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    UITableViewHeaderFooterView *headerView = [tableView dequeueReusableHeaderFooterViewWithIdentifier:HEADER_SETTINGS_CELL_IDENTIFIER];
    SettingsSectionHeaderView *settingsSectionHeaderView = nil;
    if ([headerView isKindOfClass:[SettingsSectionHeaderView class]]) {
        settingsSectionHeaderView = (SettingsSectionHeaderView *)headerView;
    } else {
        settingsSectionHeaderView = [[SettingsSectionHeaderView alloc] initWithReuseIdentifier:HEADER_SETTINGS_CELL_IDENTIFIER];
    }
    
    [settingsSectionHeaderView bindWithTitle:TwinmeLocalizedString(@"application_do_not_display", nil) backgroundColor:Design.LIGHT_GREY_BACKGROUND_COLOR hideSeparator:YES uppercaseString:YES];
    
    return settingsSectionHeaderView;
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ viewForFooterInSection: %ld", LOG_TAG, tableView, (long)section);
    
    ResetSettingsCell *resetSettingsCell = (ResetSettingsCell *)[tableView dequeueReusableCellWithIdentifier:RESET_SETTINGS_CELL_IDENTIFIER];
    if (!resetSettingsCell) {
        resetSettingsCell = [[ResetSettingsCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:RESET_SETTINGS_CELL_IDENTIFIER];
    }
    
    UITapGestureRecognizer *resetViewGestureRecognizer = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleResetTapGesture:)];
    [resetSettingsCell.contentView addGestureRecognizer:resetViewGestureRecognizer];
    
    return resetSettingsCell;
    
    return [[UIView alloc]init];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);
            
    return OnboardingTypeCount;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    SettingsItemCell *cell = [tableView dequeueReusableCellWithIdentifier:SETTINGS_CELL_IDENTIFIER];
    if (!cell) {
        cell = [[SettingsItemCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SETTINGS_CELL_IDENTIFIER];
    }
    
    cell.settingsActionDelegate = self;
                
    int onboardingType = (int)indexPath.row;
    [cell bindWithTitle:[self getOnboardingTitle:onboardingType] subTitle:nil icon:nil stateSwitch:[self.twinmeApplication startOnboarding:onboardingType] tagSwitch:onboardingType hiddenSwitch:NO disableSwitch:NO backgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR hiddenSeparator:NO];
    [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
    [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
    [cell applyContainerPositionForRow:indexPath.row firstRow:0 lastRow:OnboardingTypeCount - 1];
    
    return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    
    [self setNavigationTitle:TwinmeLocalizedString(@"settings_advanced_view_developer_settings", nil)];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = Design.SETTING_CELL_HEIGHT * Design.HEIGHT_RATIO;
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsItemCell" bundle:nil] forCellReuseIdentifier:SETTINGS_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsSectionHeaderView" bundle:nil] forHeaderFooterViewReuseIdentifier:HEADER_SETTINGS_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"ResetSettingsCell" bundle:nil] forCellReuseIdentifier:RESET_SETTINGS_CELL_IDENTIFIER];
    
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
}

- (void)handleResetTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleResetTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self hapticFeedBack:UIImpactFeedbackStyleMedium];
        
        [self.twinmeApplication resetOnboarding];
        [self.tableView reloadData];
    }
}

- (NSString *)getOnboardingTitle:(int)onboardingType {
    
    switch (onboardingType) {
        case OnboardingTypeCertifiedRelation:
            return TwinmeLocalizedString(@"authentified_relation_view_title", nil);
            
        case OnboardingTypeExternalCall:
            return TwinmeLocalizedString(@"premium_services_view_click_to_call_title", nil);
            
        case OnboardingTypeProfile:
            return TwinmeLocalizedString(@"application_profile", nil);
            
        case OnboardingTypeSpace:
            return TwinmeLocalizedString(@"premium_services_view_space_title", nil);
            
        case OnboardingTypeTransfer:
            return TwinmeLocalizedString(@"account_view_transfer_between_devices", nil);
            
        case OnboardingTypeEnterMiniCode:
            return TwinmeLocalizedString(@"enter_invitation_code_view_enter_code", nil);
            
        case OnboardingTypeMiniCode:
            return TwinmeLocalizedString(@"invitation_code_view_create_code", nil);
            
        case OnboardingTypeRemoteCamera:
            return TwinmeLocalizedString(@"call_view_camera_control", nil);
            
        case OnboardingTypeRemoteCameraSettings:
            return [NSString stringWithFormat:@"%@ - %@", TwinmeLocalizedString(@"call_view_camera_control", nil), TwinmeLocalizedString(@"navigation_view_settings", nil)];
            
        case OnboardingTypeTransferCall:
            return TwinmeLocalizedString(@"premium_services_view_transfert_title", nil);
            
        case OnboardingTypeProxy:
            return TwinmeLocalizedString(@"proxy_view_title", nil);

        case OnboardingTypeBackup:
            return TwinmeLocalizedStringFromTable(@"account_view_backup", @"LocalizableBackup", nil);
            
        case OnboardingTypeRestore:
            return TwinmeLocalizedStringFromTable(@"account_view_restore", @"LocalizableBackup", nil);
            
        case OnboardingTypeVerifyBackup:
            return TwinmeLocalizedStringFromTable(@"account_view_backup_verify",  @"LocalizableBackup", nil);
            
        case OnboardingTypeBackupBeta:
            return [NSString stringWithFormat:@"%@ - %@", TwinmeLocalizedStringFromTable(@"account_view_backup_restore", @"LocalizableBackup", nil), TwinmeLocalizedString(@"application_beta", nil)];
            
        case OnboardingTypeShareContact:
            return TwinmeLocalizedString(@"privacy_view_share_invitation_title", nil);
            
        default:
            return @"";
    }
}
    
- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    [self.tableView reloadData];
}

@end
