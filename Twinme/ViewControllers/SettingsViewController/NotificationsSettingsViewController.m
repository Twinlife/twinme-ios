/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "NotificationsSettingsViewController.h"
#import "MessageSettingsViewController.h"
#import "SettingsItemCell.h"

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/SettingsSectionHeaderView.h>

#import "SwitchView.h"

#import <Utils/NSString+Utils.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static NSString *SETTINGS_CELL_IDENTIFIER = @"SettingsCellIdentifier";
static NSString *HEADER_SETTINGS_CELL_IDENTIFIER = @"HeaderSettingsViewIdentifier";

//
// Interface: NotificationsSettingsViewController ()
//

@interface NotificationsSettingsViewController () <SettingsActionDelegate>

@property (weak, nonatomic) IBOutlet UITableView *tableView;

@end

typedef enum {
    TAG_DISPLAY_NOTIFICATION_SENDER,
    TAG_DISPLAY_NOTIFICATION_CONTENT,
    TAG_DISPLAY_NOTIFICATION_LIKE,
    TAG_COUNT
} TLNotificationsSettingTag;

//
// Implementation: NotificationsSettingsViewController
//

#undef LOG_TAG
#define LOG_TAG @"NotificationsSettingsViewController"

@implementation NotificationsSettingsViewController

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);

    [super viewDidLoad];

    [self initViews];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear: %@", LOG_TAG, animated ? @"YES" : @"NO");

    [super viewWillAppear:animated];

    [self.tableView deselectRowAtIndexPath:[self.tableView indexPathForSelectedRow] animated:YES];
}

#pragma mark - SettingsActionDelegate

- (void)switchChangeValue:(SwitchView *)updatedSwitch {
    DDLogVerbose(@"%@ switchChangeValue: %@", LOG_TAG, updatedSwitch);

    switch (updatedSwitch.tag) {
        case TAG_DISPLAY_NOTIFICATION_SENDER:
            [self.twinmeApplication setDisplayNotificationSenderWithState:updatedSwitch.isOn];
            break;

        case TAG_DISPLAY_NOTIFICATION_CONTENT:
            [self.twinmeApplication setDisplayNotificationContentWithState:updatedSwitch.isOn];
            break;

        case TAG_DISPLAY_NOTIFICATION_LIKE:
            [self.twinmeApplication setDisplayNotificationLikeWithState:updatedSwitch.isOn];
            break;

        default:
            break;
    }
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);

    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);

    return TAG_COUNT;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ heightForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);

    return Design.SETTING_CELL_HEIGHT;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);

    return Design.SETTING_SECTION_HEIGHT;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForFooterInSection: %ld", LOG_TAG, tableView, (long)section);

    return CGFLOAT_MIN;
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

    NSString *sectionName = TwinmeLocalizedString(@"settings_view_system_notifications_title", nil);
    [settingsSectionHeaderView bindWithTitle:sectionName backgroundColor:Design.LIGHT_GREY_BACKGROUND_COLOR
                               hideSeparator:YES uppercaseString:YES];

    return settingsSectionHeaderView;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);

    SettingsItemCell *cell = [tableView dequeueReusableCellWithIdentifier:SETTINGS_CELL_IDENTIFIER];
    if (!cell) {
        cell = [[SettingsItemCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SETTINGS_CELL_IDENTIFIER];
    }

    cell.settingsActionDelegate = self;

    NSString *title = @"";
    BOOL switchState = NO;
    int tag = 0;
    switch (indexPath.row) {
        case 0:
            switchState = [self.twinmeApplication hasDisplayNotificationSender];
            tag = TAG_DISPLAY_NOTIFICATION_SENDER;
            title = TwinmeLocalizedString(@"settings_view_display_notification_sender_title", nil);
            break;

        case 1:
            switchState = [self.twinmeApplication hasDisplayNotificationContent];
            tag = TAG_DISPLAY_NOTIFICATION_CONTENT;
            title = TwinmeLocalizedString(@"settings_view_display_notification_content_title", nil);
            break;

        case 2:
            switchState = [self.twinmeApplication hasDisplayNotificationLike];
            tag = TAG_DISPLAY_NOTIFICATION_LIKE;
            title = TwinmeLocalizedString(@"settings_view_display_notification_like_title", nil);
            break;

        default:
            break;
    }

    [cell bindWithTitle:title subTitle:nil icon:nil stateSwitch:switchState tagSwitch:tag hiddenSwitch:NO
          disableSwitch:NO backgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR hiddenSeparator:NO];
    [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
    [cell applyContainerPositionForRow:indexPath.row firstRow:TAG_DISPLAY_NOTIFICATION_SENDER lastRow:TAG_DISPLAY_NOTIFICATION_LIKE];
    
    return cell;
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);

    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;

    [self setNavigationTitle:TwinmeLocalizedString(@"application_notifications", nil)];
    
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsItemCell" bundle:nil] forCellReuseIdentifier:SETTINGS_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsSectionHeaderView" bundle:nil] forHeaderFooterViewReuseIdentifier:HEADER_SETTINGS_CELL_IDENTIFIER];
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);

    [self.tableView reloadData];
}

@end
