/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinme/TLAuthenticator.h>

#import <Utils/NSString+Utils.h>

#import "AuthenticatorViewController.h"
#import "AuthenticatorCell.h"

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/AuthenticateService.h>
#import <TwinmeCommon/SettingsSectionHeaderView.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static NSString *HEADER_SETTINGS_CELL_IDENTIFIER = @"HeaderSettingsViewIdentifier";
static NSString *AUTHENTICATOR_CELL_IDENTIFIER = @"AuthenticatorCellIdentifier";

//
// Interface: AuthenticatorViewController
//

@interface AuthenticatorViewController () <UITableViewDataSource, UITableViewDelegate, AuthenticateServiceDelegate>

@property (weak, nonatomic) IBOutlet UITableView *tableView;

@property (nonatomic) NSMutableArray<TLAuthenticator *> *authenticators;

@property (nonatomic) AuthenticateService *authenticateService;

@end

//
// Implementation: AuthenticatorViewController
//

#undef LOG_TAG
#define LOG_TAG @"AuthenticatorViewController"

@implementation AuthenticatorViewController

#pragma mark - UIViewController

+ (void)initialize {
    DDLogVerbose(@"%@ initialize", LOG_TAG);
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _authenticateService = [[AuthenticateService alloc] initWithTwinmeContext:self.twinmeContext delegate:self authRequestId:nil];
    }
    return self;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self initViews];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear", LOG_TAG);
    
    [super viewWillAppear:animated];
    
    [self.authenticateService listAuthenticatorsWithBlock:^(TLBaseServiceErrorCode errorCode, NSArray<TLAuthenticator *> *authenticators) {
        if (errorCode == TLBaseServiceErrorCodeSuccess && authenticators != nil) {
            self.authenticators = [NSMutableArray arrayWithArray:authenticators];
            [self.tableView reloadData];
        }
    }];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %d", LOG_TAG, animated);
    
    [super viewWillDisappear:animated];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    return self.authenticators && self.authenticators.count > 0 ? 1 : 0;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return self.authenticators.count;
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
    
    NSString *sectionTitle = TwinmeLocalizedString(@"authenticator_view_paired_sites", nil);
    [settingsSectionHeaderView bindWithTitle:sectionTitle backgroundColor:Design.LIGHT_GREY_BACKGROUND_COLOR hideSeparator:YES uppercaseString:YES];
    
    return settingsSectionHeaderView;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath  {
    
    return Design.CELL_HEIGHT;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    AuthenticatorCell *authenticatorCell = (AuthenticatorCell *)[tableView dequeueReusableCellWithIdentifier:AUTHENTICATOR_CELL_IDENTIFIER];
    if (!authenticatorCell) {
        authenticatorCell = [[AuthenticatorCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:AUTHENTICATOR_CELL_IDENTIFIER];
    }

    [authenticatorCell bindWithAuthenticator:self.authenticators[indexPath.row]];
    [authenticatorCell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
    [authenticatorCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
    [authenticatorCell applyContainerPositionForRow:indexPath.row firstRow:0 lastRow:self.authenticators.count - 1];
    
    return authenticatorCell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
}

#pragma mark - InvitationCodeServiceDelegate

- (void)onCreateAuthenticator:(nonnull TLAuthenticator *)authenticator {
    DDLogVerbose(@"%@ onCreateAuthenticator: %@", LOG_TAG, authenticator);
}

- (void)onCreateAuthenticatorError:(TLBaseServiceErrorCode)errorCode {
    DDLogVerbose(@"%@ onCreateAuthenticatorError: %u", LOG_TAG, errorCode);
    
}

#pragma mark - Private Methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.definesPresentationContext = YES;
    self.view.backgroundColor = Design.WHITE_COLOR;
    
    [self setNavigationTitle:TwinmeLocalizedString(@"authenticator_view_authentication", nil).capitalizedString];
    
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    
    if (@available(iOS 26.0, *)) {
        self.tableView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentAutomatic;
    }
    
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = Design.CELL_HEIGHT;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsSectionHeaderView" bundle:nil] forHeaderFooterViewReuseIdentifier:HEADER_SETTINGS_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"AuthenticatorCell" bundle:nil] forCellReuseIdentifier:AUTHENTICATOR_CELL_IDENTIFIER];
    self.tableView.sectionHeaderHeight = CGFLOAT_MIN;
    self.tableView.sectionFooterHeight = CGFLOAT_MIN;
}

- (void)finish {
    DDLogVerbose(@"%@ finish", LOG_TAG);
    
    [self.authenticateService dispose];
}
- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    [self.tableView reloadData];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);

    self.view.backgroundColor = Design.WHITE_COLOR;
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
}

@end
