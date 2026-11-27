/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinme/TLSpace.h>

#import <Utils/NSString+Utils.h>

#import "PersonalizationViewController.h"
#import "PersonalizationCell.h"
#import "ColorsCell.h"
#import "DefaultTabCell.h"
#import "SettingsItemCell.h"
#import "SettingsInformationCell.h"
#import "MessageSettingsViewController.h"
#import "ConversationAppearanceViewController.h"
#import "DisplayModeCell.h"
#import "AppearanceColorCell.h"
#import "TwinmeSettingsItemCell.h"

#import "SpaceSetting.h"
#import "ConversationSettingsViewController.h"
#import "MenuSelectColorView.h"

#import "SwitchView.h"

#import <TwinmeCommon/MainViewController.h>
#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/SpaceSettingsService.h>
#import <TwinmeCommon/TwinmeNavigationController.h>
#import <TwinmeCommon/SettingsSectionHeaderView.h>
#import <TwinmeCommon/UIColor+Hex.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_DISPLAY_CELL_HEIGHT = 540;

static const int PERSONALIZATION_SECTION_COUNT = 5;

static const int INFO_SECTION = 0;
static const int DEFAULT_TAB_SECTION = 1;
static const int MODE_SECTION = 2;
static const int APPEARANCE_SECTION = 3;
static const int FONT_SECTION = 4;
static const int SOUND_VIBRATION_SECTION = 5;

static const int DISPLAY_MODE_SWITCH_TAG = 0;
static const int HAPTIC_FEEDBACK_SWITCH_TAG = 1;
static const int SOUND_EFFECTS_SWITCH_TAG = 2;

static NSString *PERSONALIZATION_CELL_IDENTIFIER = @"PersonalizationCellIdentifier";
static NSString *HEADER_SETTINGS_CELL_IDENTIFIER = @"HeaderSettingsViewIdentifier";
static NSString *SETTINGS_INFORMATION_CELL_IDENTIFIER = @"SettingsInformationCellIdentifier";
static NSString *DEFAULT_TAB_CELL_IDENTIFIER = @"DefaultTabCellIdentifier";
static NSString *DISPLAY_MODE_CELL_IDENTIFIER = @"DisplayModeCellIdentifier";
static NSString *SETTINGS_CELL_IDENTIFIER = @"SettingsCellIdentifier";
static NSString *APPEARANCE_COLOR_CELL_IDENTIFIER = @"AppearanceColorCellIdentifier";
static NSString *TWINME_SETTINGS_CELL_IDENTIFIER = @"TwinmeSettingsCellIdentifier";

//
// Interface: PersonalizationViewController ()
//

@interface PersonalizationViewController () <PersonalizationDelegate, SettingsActionDelegate, DisplayModeDelegate, MenuSelectColorDelegate, SpaceSettingsServiceDelegate>

@property (weak, nonatomic) IBOutlet UITableView *tableView;

@property (nonatomic) MenuSelectColorView *menuSelectColorView;

@property (nonatomic) BOOL keyboardHidden;

@property (nonatomic) SpaceSettingsService *spaceSettingsService;
@property (nonatomic) TLSpaceSettings *defaultSpaceSettings;

@property (nonatomic) DisplayMode displayMode;
@property (nonatomic) FontSize fontSize;

@end

//
// Implementation: PersonalizationViewController
//

#undef LOG_TAG
#define LOG_TAG @"PersonalizationViewController"

@implementation PersonalizationViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _keyboardHidden = YES;
    }
    return self;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    self.spaceSettingsService = [[SpaceSettingsService alloc]initWithTwinmeContext:self.twinmeContext delegate:self];
    self.defaultSpaceSettings = [self.twinmeContext defaultSpaceSettings];
    
    [self initViews];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
    [super viewWillAppear:animated];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillShow:) name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
    
    [self.tableView deselectRowAtIndexPath:[self.tableView indexPathForSelectedRow] animated:YES];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
    [super viewWillDisappear:animated];
    
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillHideNotification object:nil];
}

- (void)keyboardWillShow:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillShow: %@", LOG_TAG, notification);
    
    if (!self.keyboardHidden) {
        return;
    }
    
    self.keyboardHidden = NO;
    NSDictionary *info = [notification userInfo];
    CGSize keyboardSize = [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].size;
    
    if ([self.twinmeApplication getDefaultKeyboardHeight] != keyboardSize.height) {
        [self.twinmeApplication setDefaultKeyboardHeight:keyboardSize.height];
    }
    
    if (self.menuSelectColorView) {
        [self.menuSelectColorView updateKeyboard:keyboardSize.height];
    }
}

- (void)keyboardWillHide:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillHide: %@", LOG_TAG, notification);
    
    self.keyboardHidden = YES;
    
    if (self.menuSelectColorView) {
        [self.menuSelectColorView updateKeyboard:0];
    }
}

#pragma mark - SpaceSettingsServiceDelegate

- (void)onUpdateSpaceDefaultSettings:(TLSpaceSettings *)spaceSettings {
    DDLogVerbose(@"%@ onUpdateSpaceDefaultSettings: %@", LOG_TAG, spaceSettings);
    
    self.defaultSpaceSettings = spaceSettings;
    [self updateColor];
    [self.tableView reloadData];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    return PERSONALIZATION_SECTION_COUNT;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath  {
    DDLogVerbose(@"%@ tableView: %@ heightForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if ([self isInformationPath:indexPath]) {
        return UITableViewAutomaticDimension;
    } else if (indexPath.section == MODE_SECTION && indexPath.row == 1) {
        return DESIGN_DISPLAY_CELL_HEIGHT * Design.HEIGHT_RATIO;
    }
    return Design.SETTING_CELL_HEIGHT;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (section == INFO_SECTION) {
        return CGFLOAT_MIN;
    }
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
    
    NSString *sectionName = @"";
    switch (section) {
        case DEFAULT_TAB_SECTION:
            sectionName = TwinmeLocalizedString(@"personalization_view_start_tab_title", nil);
            break;
            
        case MODE_SECTION:
            sectionName = TwinmeLocalizedString(@"personalization_view_mode", nil);
            break;
            
        case APPEARANCE_SECTION:
            sectionName = TwinmeLocalizedString(@"application_appearance", nil);
            break;

        case SOUND_VIBRATION_SECTION:
            sectionName = TwinmeLocalizedString(@"settings_view_sound_vibrations_title", nil);
            break;
            
        case FONT_SECTION:
            sectionName = TwinmeLocalizedString(@"personalization_view_font", nil);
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
    
    NSInteger numberOfRowsInSection;
    switch (section) {
        case INFO_SECTION:
            numberOfRowsInSection = 1;
            break;
            
        case DEFAULT_TAB_SECTION:
        case MODE_SECTION:
        case APPEARANCE_SECTION:
            numberOfRowsInSection = 2;
            break;
            
        case SOUND_VIBRATION_SECTION:
            numberOfRowsInSection = 2;
            break;
            
        case FONT_SECTION:
            numberOfRowsInSection = 4;
            break;
            
        default:
            numberOfRowsInSection = 0;
            break;
    }
    return numberOfRowsInSection;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if ([self isInformationPath:indexPath]) {
        SettingsInformationCell *cell = [tableView dequeueReusableCellWithIdentifier:SETTINGS_INFORMATION_CELL_IDENTIFIER];
        if (!cell) {
            cell = [[SettingsInformationCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SETTINGS_INFORMATION_CELL_IDENTIFIER];
        }
        
        NSString *text = @"";
        if (indexPath.section == INFO_SECTION) {
            text = TwinmeLocalizedString(@"settings_view_default_value_message", nil);
        } else if (indexPath.section == DEFAULT_TAB_SECTION) {
            text = TwinmeLocalizedString(@"personalization_view_start_tab_information", nil);
        } else {
            text = TwinmeLocalizedString(@"personalization_view_haptic_feedback_message", nil);
        }
        [cell bindWithText:text];
        
        return cell;
    } else if (indexPath.section == DEFAULT_TAB_SECTION) {
        DefaultTabCell *cell = [tableView dequeueReusableCellWithIdentifier:DEFAULT_TAB_CELL_IDENTIFIER];
        if (!cell) {
            cell = [[DefaultTabCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:DEFAULT_TAB_CELL_IDENTIFIER];
        }
                
        [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
        [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
        [cell applyContainerPositionForRow:indexPath.row firstRow:1 lastRow:1];
        UIColor *color = Design.MAIN_COLOR;
        if (self.defaultSpaceSettings.style) {
            color = [UIColor colorWithHexString:self.defaultSpaceSettings.style alpha:1.0];
        }
        [cell bind:color];

        return cell;
    } else if (indexPath.section == FONT_SECTION) {
        PersonalizationCell *cell = [tableView dequeueReusableCellWithIdentifier:PERSONALIZATION_CELL_IDENTIFIER];
        if (!cell) {
            cell = [[PersonalizationCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:PERSONALIZATION_CELL_IDENTIFIER];
        }
        
        NSString *title = @"";
        BOOL checked = NO;
        if (indexPath.row == 0) {
            checked = self.twinmeApplication.fontSize == FontSizeSystem;
            title = TwinmeLocalizedString(@"personalization_view_system", nil);
        } else if (indexPath.row == 1) {
            checked = self.twinmeApplication.fontSize == FontSizeSmall;
            title = TwinmeLocalizedString(@"personalization_view_font_small", nil);
        } else if (indexPath.row == 2) {
            checked = self.twinmeApplication.fontSize == FontSizeLarge;
            title = TwinmeLocalizedString(@"personalization_view_font_large", nil);
        } else if (indexPath.row == 3) {
            checked = self.twinmeApplication.fontSize == FontSizeExtraLarge;
            title = TwinmeLocalizedString(@"personalization_view_font_extra_large", nil);
        }
        
        UIColor *color = Design.MAIN_COLOR;
        if (self.defaultSpaceSettings.style) {
            color = [UIColor colorWithHexString:self.defaultSpaceSettings.style alpha:1.0];
        }
        [cell bindWithTitle:title checked:checked defaultColor:color];
        
        [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
        [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
        [cell applyContainerPositionForRow:indexPath.row firstRow:0 lastRow:[tableView numberOfRowsInSection:indexPath.section] - 1];
        return cell;
    } else if (indexPath.section == MODE_SECTION) {
        
        if (indexPath.row == 1) {
            DisplayModeCell *cell = [tableView dequeueReusableCellWithIdentifier:DISPLAY_MODE_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[DisplayModeCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:DISPLAY_MODE_CELL_IDENTIFIER];
            }
            
            cell.delegate = self;
            
            DisplayMode displayMode = [[self.defaultSpaceSettings getStringWithName:PROPERTY_DISPLAY_MODE defaultValue:[NSString stringWithFormat:@"%d",DisplayModeSystem]] intValue];
            
            UIColor *color = Design.MAIN_COLOR;
            if (self.defaultSpaceSettings.style) {
                color = [UIColor colorWithHexString:self.defaultSpaceSettings.style alpha:1.0];
            }
            
            [cell bind:displayMode defaultColor:color];
            
            [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
            [cell applyContainerPositionForRow:indexPath.row firstRow:0 lastRow:[tableView numberOfRowsInSection:indexPath.section] - 1];
            return cell;
        } else {
            SettingsItemCell *cell = [tableView dequeueReusableCellWithIdentifier:SETTINGS_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[SettingsItemCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SETTINGS_CELL_IDENTIFIER];
            }
            
            cell.settingsActionDelegate = self;
            
            DisplayMode displayMode = [[self.defaultSpaceSettings getStringWithName:PROPERTY_DISPLAY_MODE defaultValue:[NSString stringWithFormat:@"%d",DisplayModeSystem]] intValue];
            
            [cell bindWithTitle:TwinmeLocalizedString(@"personalization_view_system", nil) subTitle:nil icon:nil stateSwitch:displayMode == DisplayModeSystem tagSwitch:DISPLAY_MODE_SWITCH_TAG hiddenSwitch:NO disableSwitch:NO backgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR hiddenSeparator:NO];
            [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
            [cell applyContainerPositionForRow:indexPath.row firstRow:0 lastRow:[tableView numberOfRowsInSection:indexPath.section] - 1];
            return cell;
        }
    } else if (indexPath.section == APPEARANCE_SECTION) {
        if (indexPath.row == 0) {
            AppearanceColorCell *cell = [tableView dequeueReusableCellWithIdentifier:APPEARANCE_COLOR_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[AppearanceColorCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:APPEARANCE_COLOR_CELL_IDENTIFIER];
            }
            UIColor *color = Design.MAIN_COLOR;
            if (self.defaultSpaceSettings.style) {
                color = [UIColor colorWithHexString:self.defaultSpaceSettings.style alpha:1.0];
            }
            [cell bindWithColor:color nameColor:TwinmeLocalizedString(@"application_theme", nil) image:nil];
            [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
            [cell applyContainerPositionForRow:indexPath.row firstRow:0 lastRow:[tableView numberOfRowsInSection:indexPath.section] - 1];
            
            return cell;
        } else {
            TwinmeSettingsItemCell *cell = [tableView dequeueReusableCellWithIdentifier:TWINME_SETTINGS_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[TwinmeSettingsItemCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:TWINME_SETTINGS_CELL_IDENTIFIER];
            }
            
            [cell bindWithTitle:TwinmeLocalizedString(@"conversations_view_title", nil) hiddenAccessory:NO disableSetting:NO color:Design.FONT_COLOR_DEFAULT];
            [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
            [cell applyContainerPositionForRow:indexPath.row firstRow:0 lastRow:[tableView numberOfRowsInSection:indexPath.section] - 1];
            return cell;
        }
    } else {
        SettingsItemCell *cell = [tableView dequeueReusableCellWithIdentifier:SETTINGS_CELL_IDENTIFIER];
        if (!cell) {
            cell = [[SettingsItemCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SETTINGS_CELL_IDENTIFIER];
        }
        
        cell.settingsActionDelegate = self;

        NSString *title = @"";
        NSString *subTitle = @"";
        BOOL state = NO;
        int tag = 0;
        
        if (indexPath.row == 0) {
            title = TwinmeLocalizedString(@"personalization_view_haptic_feedback", nil);
            subTitle = TwinmeLocalizedString(@"personalization_view_haptic_feedback_message", nil);
            state = [self.twinmeApplication allowHapticFeedback];
            tag = HAPTIC_FEEDBACK_SWITCH_TAG;
        } else {
            title = TwinmeLocalizedString(@"settings_view_sound_effects_title", nil);
            subTitle = TwinmeLocalizedString(@"settings_view_sound_effects_info", nil);
            state = [self.twinmeApplication allowSoundEffects];
            tag = SOUND_EFFECTS_SWITCH_TAG;
        }
        
        [cell bindWithTitle:title subTitle:subTitle icon:nil stateSwitch:state tagSwitch:tag hiddenSwitch:NO disableSwitch:NO backgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR hiddenSeparator:NO];
        [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
        [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
        [cell applyContainerPositionForRow:indexPath.row firstRow:0 lastRow:[tableView numberOfRowsInSection:indexPath.section] - 1];
        return cell;
    }
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if (indexPath.section == FONT_SECTION) {
        [self.twinmeApplication setFontSizeWithSize:(int)indexPath.row];
        [Design setupFont];
        [self.tableView reloadData];
    } else if (indexPath.section == APPEARANCE_SECTION) {
        if (indexPath.row == 0) {
            [self openMenuColor:TwinmeLocalizedString(@"application_theme", nil)];
        } else {
            ConversationSettingsViewController *conversationSettingsViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"ConversationSettingsViewController"];
            [self.navigationController pushViewController:conversationSettingsViewController animated:YES];
        }
    }
}

#pragma mark - PersonalizationDelegate

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    TwinmeNavigationController *twinmeNavigationController = (TwinmeNavigationController *)self.navigationController;
    [twinmeNavigationController setNavigationBarStyle];
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    MainViewController *mainViewController = delegate.mainViewController;
    [mainViewController updateColor];
    
    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
}

#pragma mark - SettingsActionDelegate

- (void)switchChangeValue:(SwitchView *)updatedSwitch {
    DDLogVerbose(@"%@ switchChangeValue: %@", LOG_TAG, updatedSwitch);
        
    if (updatedSwitch.tag == DISPLAY_MODE_SWITCH_TAG) {
        DisplayMode displayMode;
        if (updatedSwitch.isOn) {
            displayMode = DisplayModeSystem;
        } else {
            if ([UIScreen mainScreen].traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark){
                displayMode = DisplayModeDark;
            } else {
                displayMode = DisplayModeLight;
            }
        }

        if (!self.currentSpace || [self.currentSpace.settings getBooleanWithName:PROPERTY_DEFAULT_APPEARANCE_SETTINGS defaultValue:YES]) {
            [Design setupColors:displayMode];
        }
        
        [self.defaultSpaceSettings setStringWithName:PROPERTY_DISPLAY_MODE value:[NSString stringWithFormat:@"%d", displayMode]];
        
        [self updateColor];
        [self saveDefaultSpaceSettings];
    } else if (updatedSwitch.tag == HAPTIC_FEEDBACK_SWITCH_TAG) {
        [self.twinmeApplication setHapticFeedbackEnableWithState:updatedSwitch.isOn];
    } else if (updatedSwitch.tag == SOUND_EFFECTS_SWITCH_TAG) {
        [self.twinmeApplication setSoundEffectsEnableWithState:updatedSwitch.isOn];
    }
    
    [self.tableView reloadData];
}

- (void)switchLongPress:(SwitchView *)switchView {
    DDLogVerbose(@"%@ switchLongPress: %@", LOG_TAG, switchView);
    
}

#pragma mark - DisplayModeDelegate

- (void)didSelectMode:(DisplayMode)displayMode {
    DDLogVerbose(@"%@ didSelectMode: %u", LOG_TAG, displayMode);
    
    [self.defaultSpaceSettings setStringWithName:PROPERTY_DISPLAY_MODE value:[NSString stringWithFormat:@"%d", displayMode]];

    if (!self.currentSpace || [self.currentSpace.settings getBooleanWithName:PROPERTY_DEFAULT_APPEARANCE_SETTINGS defaultValue:YES]) {
        [Design setupColors:displayMode];
    }
    
    [self saveDefaultSpaceSettings];
}

#pragma mark - MenuSelectColorDelegate

- (void)cancelMenuSelectColor:(MenuSelectColorView *)menuSelectColorView {
    DDLogVerbose(@"%@ cancelMenuSelectColor", LOG_TAG);
    
    [menuSelectColorView removeFromSuperview];
    self.menuSelectColorView = nil;
}

- (void)selectColor:(MenuSelectColorView *)menuSelectColorView color:(NSString *)color {
    DDLogVerbose(@"%@ selectColor", LOG_TAG);
    
    [menuSelectColorView removeFromSuperview];
    self.menuSelectColorView = nil;
    
    [self.defaultSpaceSettings setStyle:color];
    
    if (!self.currentSpace || [self.currentSpace.settings getBooleanWithName:PROPERTY_DEFAULT_APPEARANCE_SETTINGS defaultValue:YES]) {
        if (![Design.MAIN_STYLE isEqualToString:self.defaultSpaceSettings.style]) {
            [Design setMainColor:self.defaultSpaceSettings.style];
        }
    }
    
    TLSpaceSettings *spaceSettings = self.currentSpace.settings;
    if ([self.currentSpace.settings getBooleanWithName:PROPERTY_DEFAULT_APPEARANCE_SETTINGS defaultValue:YES]) {
        spaceSettings = self.defaultSpaceSettings;
    }
    
    DisplayMode displayMode = [[spaceSettings getStringWithName:PROPERTY_DISPLAY_MODE defaultValue:[NSString stringWithFormat:@"%d",DisplayModeSystem]] intValue];
    [Design setupColors:displayMode];
    
    [self updateColor];
    [self saveDefaultSpaceSettings];
    [self.tableView reloadData];
}

- (void)resetColor:(MenuSelectColorView *)menuSelectColorView {
    DDLogVerbose(@"%@ resetColor", LOG_TAG);
    
    [self selectColor:menuSelectColorView color:Design.DEFAULT_COLOR];
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    
    [self setNavigationTitle:TwinmeLocalizedString(@"application_appearance", nil)];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = Design.SETTING_CELL_HEIGHT;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.tableView registerNib:[UINib nibWithNibName:@"PersonalizationCell" bundle:nil] forCellReuseIdentifier:PERSONALIZATION_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsSectionHeaderView" bundle:nil] forHeaderFooterViewReuseIdentifier:HEADER_SETTINGS_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"DefaultTabCell" bundle:nil] forCellReuseIdentifier:DEFAULT_TAB_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsInformationCell" bundle:nil] forCellReuseIdentifier:SETTINGS_INFORMATION_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"DisplayModeCell" bundle:nil] forCellReuseIdentifier:DISPLAY_MODE_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsItemCell" bundle:nil] forCellReuseIdentifier:SETTINGS_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"AppearanceColorCell" bundle:nil] forCellReuseIdentifier:APPEARANCE_COLOR_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"TwinmeSettingsItemCell" bundle:nil] forCellReuseIdentifier:TWINME_SETTINGS_CELL_IDENTIFIER];
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
}

- (void)finish {
    DDLogVerbose(@"%@ finish", LOG_TAG);
    
    [self.spaceSettingsService dispose];
}

- (void)saveDefaultSpaceSettings {
    DDLogVerbose(@"%@ saveDefaultSpaceSettings", LOG_TAG);
    
    [self.spaceSettingsService updateDefaultSpaceSettings:self.defaultSpaceSettings];
}

- (void)openMenuColor:(NSString *)color {
    DDLogVerbose(@"%@ openMenuColor: %@", LOG_TAG, color);
        
    if (!self.menuSelectColorView) {
        self.menuSelectColorView = [[MenuSelectColorView alloc]init];
        self.menuSelectColorView.menuSelectColorDelegate = self;
        [self.navigationController.view addSubview:self.menuSelectColorView];
        
        UIColor *mainColor = Design.MAIN_COLOR;
        if (self.defaultSpaceSettings.style) {
            mainColor = [UIColor colorWithHexString:self.defaultSpaceSettings.style alpha:1.0];
        }
        
        [self.menuSelectColorView openMenu:mainColor title:color defaultColor:Design.DEFAULT_COLOR spaceSettings:self.currentSpaceSettings];
    }
}

- (void)closeMenu {
    DDLogVerbose(@"%@ closeMenu", LOG_TAG);
    
    self.menuSelectColorView.hidden = YES;
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    [self.tableView reloadData];
}

- (BOOL)isInformationPath:(NSIndexPath *)indexPath {
    
    if (indexPath.section == INFO_SECTION || ((indexPath.section == DEFAULT_TAB_SECTION) && indexPath.row == 0)) {
        return YES;
    }
    
    return NO;
}

@end
