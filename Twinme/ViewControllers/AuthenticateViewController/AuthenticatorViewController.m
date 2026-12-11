/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinme/TLAuthenticator.h>
#import <Twinme/TLTwinmeContext.h>
#import <Twinlife/TLImageService.h>

#import <Utils/NSString+Utils.h>

#import "AuthenticatorViewController.h"
#import "AuthenticatorCell.h"
#import "UIAuthenticator.h"
#import "CellActionView.h"

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/AuthenticateService.h>
#import <TwinmeCommon/DefaultConfirmView.h>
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

@interface AuthenticatorViewController () <UITableViewDataSource, UITableViewDelegate,
                                          AuthenticateServiceDelegate, BottomSheetViewDelegate>

@property (weak, nonatomic) IBOutlet UITableView *tableView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *emptyLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *emptyLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *emptyLabel;

@property (nonatomic) NSMutableArray<UIAuthenticator *> *authenticators;
@property (nonatomic, nullable) TLAuthenticator *authenticatorToDelete;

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
        _authenticators = [[NSMutableArray alloc]init];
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
    
    [self.authenticateService getAuthenticators];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %d", LOG_TAG, animated);
    
    [super viewWillDisappear:animated];
}

#pragma mark - AuthenticateServiceDelegate

- (void)onGetAuthenticators:(nonnull NSArray<TLAuthenticator *> *)authenticators {
    DDLogVerbose(@"%@ onGetAuthenticators: %@", LOG_TAG, authenticators);

    [self.authenticators removeAllObjects];
    
    for (TLAuthenticator *authenticator in authenticators) {
        UIAuthenticator *uiAuthenticator = [[UIAuthenticator alloc] initWithAuthenticator:authenticator];
        [self.authenticators addObject:uiAuthenticator];
        if (authenticator.avatarId) {
            [[self.twinmeContext getImageService] getImageWithImageId:authenticator.avatarId kind:TLImageServiceKindThumbnail
                withBlock:^(TLBaseServiceErrorCode imageErrorCode, UIImage *image) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        NSUInteger index = [self.authenticators indexOfObjectIdenticalTo:uiAuthenticator];
                        if (index != NSNotFound && imageErrorCode == TLBaseServiceErrorCodeSuccess && image) {
                            [uiAuthenticator updateAvatar:image];
                            NSIndexPath *indexPath = [NSIndexPath indexPathForRow:index inSection:0];
                            [self.tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
                        }
                    });
                }];
        }
    }
    [self updateViews];
}

- (void)onCreateAuthenticator:(nonnull TLAuthenticator *)authenticator {
    DDLogVerbose(@"%@ onCreateAuthenticator: %@", LOG_TAG, authenticator);
}

- (void)onCreateAuthenticatorError:(TLBaseServiceErrorCode)errorCode {
    DDLogVerbose(@"%@ onCreateAuthenticatorError: %u", LOG_TAG, errorCode);
}

- (void)onDeleteAuthenticatorWithAuthenticatorId:(nonnull NSUUID *)authenticatorId {
    DDLogVerbose(@"%@ onDeleteAuthenticatorWithAuthenticatorId: %@", LOG_TAG, authenticatorId);

    for (UIAuthenticator *uiAuthenticator in self.authenticators) {
        if ([uiAuthenticator.authenticator.uuid isEqual:authenticatorId]) {
            [self.authenticators removeObject:uiAuthenticator];
            [self updateViews];
            break;
        }
    }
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
    [settingsSectionHeaderView bindWithTitle:sectionTitle backgroundColor:Design.WHITE_COLOR hideSeparator:YES uppercaseString:YES];
    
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

    [authenticatorCell configureContainerWithBackgroundColor:Design.WHITE_COLOR];
    [authenticatorCell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
    [authenticatorCell bindWithAuthenticator:self.authenticators[indexPath.row] hideSeparator:indexPath.row == self.authenticators.count - 1];
    
    return authenticatorCell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ trailingSwipeActionsConfigurationForRowAtIndexPath: %@",
                 LOG_TAG, tableView, indexPath);

    UIAuthenticator *uiAuthenticator = self.authenticators[indexPath.row];
    TLAuthenticator *authenticator = uiAuthenticator.authenticator;
    
    NSString *removeTitle = TwinmeLocalizedString(@"application_remove", nil);
    UIContextualAction *deleteAction = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal
        title:removeTitle handler:^(UIContextualAction * _Nonnull action, __kindof UIView * _Nonnull sourceView,
            void (^ _Nonnull completionHandler)(BOOL)) {
        
        [self deleteAuthenticator:authenticator];
        completionHandler(YES);
    }];

    if (@available(iOS 26.0, *)) {
        deleteAction.image = [UIImage imageNamed:@"ToolbarTrash"];
    } else {
        CellActionView *deleteActionView = [[CellActionView alloc] initWithTitle:removeTitle icon:@"ToolbarTrash"
            backgroundColor:[UIColor clearColor] iconWidth:32 iconHeight:38 iconTopMargin:28];
        deleteAction.image = [deleteActionView imageFromView];
    }
    deleteAction.backgroundColor = Design.DELETE_COLOR_RED;

    UISwipeActionsConfiguration *configuration = [UISwipeActionsConfiguration configurationWithActions:@[deleteAction]];
    configuration.performsFirstActionWithFullSwipe = NO;
    return configuration;
}

#pragma mark - BottomSheetViewDelegate

- (void)didTapConfirm:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didTapConfirm: %@", LOG_TAG, abstractBottomSheetView);

    TLAuthenticator *authenticator = self.authenticatorToDelete;
    self.authenticatorToDelete = nil;
    if (authenticator) {
        [self.authenticateService deleteAuthenticator:authenticator];
    }
    [abstractBottomSheetView closeConfirmView];
}

- (void)didTapCancel:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didTapCancel: %@", LOG_TAG, abstractBottomSheetView);

    self.authenticatorToDelete = nil;
    [abstractBottomSheetView closeConfirmView];
}

- (void)didClose:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didClose: %@", LOG_TAG, abstractBottomSheetView);

    self.authenticatorToDelete = nil;
    [abstractBottomSheetView closeConfirmView];
}

- (void)didFinishCloseAnimation:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didFinishCloseAnimation: %@", LOG_TAG, abstractBottomSheetView);

    [abstractBottomSheetView removeFromSuperview];
}

#pragma mark - Private Methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.definesPresentationContext = YES;
    self.view.backgroundColor = Design.WHITE_COLOR;
    
    [self setNavigationTitle:TwinmeLocalizedString(@"authenticator_view_authentication", nil).capitalizedString];
    
    self.tableView.backgroundColor = Design.WHITE_COLOR;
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
    
    self.emptyLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.emptyLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.emptyLabel.textColor = Design.FONT_COLOR_DEFAULT;
    self.emptyLabel.font = Design.FONT_REGULAR34;
    self.emptyLabel.text = TwinmeLocalizedString(@"authenticator_view_empty_message", nil);
    self.emptyLabel.hidden = YES;
}

- (void)finish {
    DDLogVerbose(@"%@ finish", LOG_TAG);
    
    [self.authenticateService dispose];
}

- (void)deleteAuthenticator:(TLAuthenticator *)authenticator {
    DDLogVerbose(@"%@ deleteAuthenticator: %@", LOG_TAG, authenticator);
    
    [self.tableView setEditing:NO];
    self.authenticatorToDelete = authenticator;

    DefaultConfirmView *confirmView = [[DefaultConfirmView alloc] init];
    confirmView.bottomSheetViewDelegate = self;
    NSString *message = [NSString stringWithFormat:TwinmeLocalizedString(@"authenticator_view_delete_message", nil), authenticator.name];
    [confirmView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil) message:message image:nil avatar:nil action:TwinmeLocalizedString(@"application_remove", nil) actionColor:Design.DELETE_COLOR_RED cancel:TwinmeLocalizedString(@"application_cancel", nil)];
    [self.navigationController.view addSubview:confirmView];
    [confirmView showConfirmView];
}

- (void)updateViews {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    self.emptyLabel.hidden = self.authenticators.count > 0;
    [self.tableView reloadData];
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    [self.tableView reloadData];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);

    self.view.backgroundColor = Design.WHITE_COLOR;
    self.tableView.backgroundColor = Design.WHITE_COLOR;
}

@end
