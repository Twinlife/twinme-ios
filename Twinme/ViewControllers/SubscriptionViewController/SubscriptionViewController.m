/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinlife/TLAccountService.h>

#import "SubscriptionViewController.h"
#import "SubscriptionHeaderCell.h"
#import "PremiumServicesViewController.h"
#import "SubscriptionInfoCell.h"
#import "SubscriptionExternCell.h"
#import "SettingsInformationCell.h"
#import "UISubscriptionInfoItem.h"

#import <TwinmeCommon/AlertMessageView.h>
#import <TwinmeCommon/DefaultConfirmView.h>
#import <TwinmeCommon/SettingsIconCell.h>
#import <TwinmeCommon/SubscriptionService.h>
#import <Utils/NSString+Utils.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

typedef enum {
    SECTION_HEADER,
    SECTION_INFO,
    SECTION_ACTION,
    SECTION_IMAGE,
    SECTION_COUNT
} SubscriptionSection;

static CGFloat DESIGN_SUBSCRIPTION_HEIGHT = 160;
static CGFloat DESIGN_INFO_HEIGHT = 100;
static CGFloat DESIGN_HEADER_HEIGHT = 40;
static CGFloat DESIGN_FOOTER_HEIGHT = 60;
static CGFloat DESIGN_SUBSCRIPTION_IMAGE_HEIGHT = 340;

static NSString *SUBSCRIPTION_HEADER_CELL_IDENTIFIER = @"SubscriptionHeaderCellIdentifier";
static NSString *SUBSCRIPTION_INFO_CELL_IDENTIFIER = @"SubscriptionInfoCellIdentifier";
static NSString *SUBSCRIPTION_EXTERN_CELL_IDENTIFIER = @"SubscriptionExternCellIdentifier";
static NSString *SETTINGS_ICON_CELL_IDENTIFIER = @"SettingsIconCellIdentifier";
static NSString *SETTINGS_INFORMATION_CELL_IDENTIFIER = @"SettingsInformationCellIdentifier";

@interface SubscriptionViewController () <UITableViewDataSource, UITableViewDelegate, SubscriptionServiceDelegate, SubscriptionHeaderCellDelegate, BottomSheetViewDelegate, AlertMessageViewDelegate>

@property (nonatomic, weak) IBOutlet UITableView *tableView;

@property (nonatomic) SubscriptionService *subscriptionService;

@property (nonatomic) TLSubscription *subscription;
@property (nonatomic) NSMutableArray<UISubscriptionInfoItem *> *items;
@property (nonatomic) UIImage *subscriptionImage;

@end

#undef LOG_TAG
#define LOG_TAG @"SubscriptionViewController"

@implementation SubscriptionViewController

- (instancetype)initWithNibName:(NSString *)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil {
    DDLogVerbose(@"%@ initWithNibName: %@ bundle: %@", LOG_TAG, nibNameOrNil, nibBundleOrNil);
    
    self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
    
    if (self) {
        _subscriptionService = [[SubscriptionService alloc] initWithTwinmeContext:self.twinmeContext delegate:self];
        _items = [[NSMutableArray alloc] init];
    }
    return self;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);

    [super viewDidLoad];

    [self initViews];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear: %d", LOG_TAG, animated);
    
    [super viewWillAppear:animated];

    [self.subscriptionService getCurrentSubscription];
}

#pragma mark - SubscriptionServiceDelegate

- (void)onGetCurrentSubscription:(TLBaseServiceErrorCode)errorCode subscription:(nullable TLSubscription *)subscription {
    DDLogVerbose(@"%@ onGetCurrentSubscription: errorCode: %d subscription: %@", LOG_TAG, errorCode, subscription);
    
    if (errorCode != TLBaseServiceErrorCodeSuccess) {
        // @todo: Report an error.
        return;
    }
    
    if (subscription.merchant == TLMerchantIdentificationTypeExternal) {
        [self.subscriptionService getSubscriptionImageWithTwincodeId:[self.twinmeApplication getInvitationSubscriptionTwincode]];
    }
    
    [self updateSubscription:subscription];
}

- (void)onGetSubscriptionImage:(nonnull UIImage *)image {
    DDLogVerbose(@"%@ onGetSubscriptionImage: %@", LOG_TAG, image);
    
    self.subscriptionImage = image;
    [self.tableView reloadData];
}

- (void)onCancelSubscription:(TLBaseServiceErrorCode)errorCode subscription:(nullable TLSubscription *)subscription {
    DDLogVerbose(@"%@ onCancelSubscription errorCode: %d subscription: %@", LOG_TAG, errorCode, subscription);
    
    if (errorCode != TLBaseServiceErrorCodeSuccess) {
        
        NSString *errorMessage = [self.twinmeApplication errorToString:errorCode];
        AlertMessageView *alertMessageView = [[AlertMessageView alloc] init];
        alertMessageView.alertMessageViewDelegate = self;
        [alertMessageView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil) message:errorMessage];
        [self.navigationController.view addSubview:alertMessageView];
        [alertMessageView showAlertView];
        return;
    }

    if ([self.twinmeApplication getInvitationSubscriptionImage]) {
        NSFileManager *fileManager = [NSFileManager defaultManager];
        [fileManager removeItemAtPath:[self.twinmeApplication getInvitationSubscriptionImage] error:nil];
    }
    
    [self.twinmeApplication setInvitationSubscriptionTwincodeWithTwincode:nil];
    [self.twinmeApplication setInvitationSubscriptionImageWithImage:nil];
    
    [self finish];
}


#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);

    if (self.subscription) {
        if (self.subscription.merchant == TLMerchantIdentificationTypeKreds
            || self.subscription.merchant == TLMerchantIdentificationTypeGoogle
            || self.subscription.merchant == TLMerchantIdentificationTypeHuawei) {
            return SECTION_INFO + 1;
        } else if (self.subscription.merchant == TLMerchantIdentificationTypeExternal) {
            return SECTION_COUNT;
        }
        
        return SECTION_ACTION + 1;
    }
    return 0;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);

    return section == SECTION_INFO ? self.items.count : 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ heightForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if (indexPath.section == SECTION_HEADER) {
        return DESIGN_SUBSCRIPTION_HEIGHT * Design.HEIGHT_RATIO;
    } else if (indexPath.section == SECTION_IMAGE) {
        return DESIGN_SUBSCRIPTION_IMAGE_HEIGHT * Design.HEIGHT_RATIO;
    }
    
    return UITableViewAutomaticDimension;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);

    if (indexPath.section == SECTION_HEADER) {
        SubscriptionHeaderCell *cell = [tableView dequeueReusableCellWithIdentifier:SUBSCRIPTION_HEADER_CELL_IDENTIFIER];
        if (!cell) {
            cell = [[SubscriptionHeaderCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SUBSCRIPTION_HEADER_CELL_IDENTIFIER];
        }
                    
        [cell bindWithTitle:TwinmeLocalizedString(@"in_app_subscription_view_title", nil) subTitle:nil];
        cell.delegate = self;
        [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
        [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
        [cell applyContainerPosition:AbstractTableViewCellContainerPositionSingle];
        
        return cell;
    } else if (indexPath.section == SECTION_INFO) {
        UISubscriptionInfoItem *item = self.items[indexPath.row];
        
        if (item.type == SubscriptionInfoItemTypeStoreWarning) {
            SettingsInformationCell *cell = [tableView dequeueReusableCellWithIdentifier:SETTINGS_INFORMATION_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[SettingsInformationCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SETTINGS_INFORMATION_CELL_IDENTIFIER];
            }
            
            [cell bindWithText:item.title];
            
            return cell;
        } else {
            SubscriptionInfoCell *cell = [tableView dequeueReusableCellWithIdentifier:SUBSCRIPTION_INFO_CELL_IDENTIFIER];
            if (!cell) {
                cell = [[SubscriptionInfoCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SUBSCRIPTION_INFO_CELL_IDENTIFIER];
            }
        
            [cell bindWithItem:item hideSeparator:indexPath.row == self.items.count - 1];
            [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
            [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
            
            UISubscriptionInfoItem *lastItem = self.items.lastObject;
            NSInteger lastRow = lastItem.type == SubscriptionInfoItemTypeStoreWarning ? self.items.count - 2 : self.items.count - 1;
            [cell applyContainerPositionForRow:indexPath.row firstRow:0 lastRow:lastRow];
            
            return cell;
        }
    } else if (indexPath.section == SECTION_IMAGE) {
        SubscriptionExternCell *cell = [tableView dequeueReusableCellWithIdentifier:SUBSCRIPTION_EXTERN_CELL_IDENTIFIER forIndexPath:indexPath];
        if (!cell) {
            cell = [[SubscriptionExternCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SUBSCRIPTION_EXTERN_CELL_IDENTIFIER];
        }
        
        [cell bindWithImage:self.subscriptionImage];
        [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
        [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
        [cell applyContainerPosition:AbstractTableViewCellContainerPositionSingle];
        
        return cell;
    } else {
        
        SettingsIconCell *cell = [tableView dequeueReusableCellWithIdentifier:SETTINGS_ICON_CELL_IDENTIFIER forIndexPath:indexPath];
        if (!cell) {
            cell = [[SettingsIconCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:SETTINGS_ICON_CELL_IDENTIFIER];
        }
        
        NSString *title;
        if (self.subscription.merchant == TLMerchantIdentificationTypeExternal) {
            title = TwinmeLocalizedString(@"in_app_subscription_view_cancel_subscription", nil);
        } else {
            title = TwinmeLocalizedString(@"in_app_subscription_view_manage_subscription", nil);
        }
        
        [cell bindWithTitle:title
                       icon:[UIImage imageNamed:@"PremiumServicesIcon"]
                  textColor:Design.FONT_COLOR_DEFAULT
              iconTintColor:Design.BLACK_COLOR
              hideSeparator:YES];
        [cell configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
        [cell applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeInset];
        [cell applyContainerPosition:AbstractTableViewCellContainerPositionSingle];
        
        return cell;
        
        
    }
}

#pragma mark - UITableViewDelegate

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);

    if (section == SECTION_HEADER) {
        return roundf(DESIGN_HEADER_HEIGHT * Design.HEIGHT_RATIO);
    }
    return CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForFooterInSection: %ld", LOG_TAG, tableView, (long)section);

    return roundf(DESIGN_FOOTER_HEIGHT * Design.HEIGHT_RATIO);
}

- (nullable UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ viewForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);

    return [[UIView alloc] init];
}

- (nullable UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ viewForFooterInSection: %ld", LOG_TAG, tableView, (long)section);

    return [[UIView alloc] init];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if (indexPath.section == SECTION_ACTION) {
        if (self.subscription.merchant == TLMerchantIdentificationTypeApple) {
            [[UIApplication sharedApplication] openURL:[NSURL URLWithString:@"itms-apps://buy.itunes.apple.com/WebObjects/MZFinance.woa/wa/manageSubscriptions"] options:@{} completionHandler:nil];
        } else if (self.subscription.merchant == TLMerchantIdentificationTypeExternal) {
            [self cancelSubscription];
        }
    }
}

#pragma mark - BottomSheetViewDelegate

- (void)didTapConfirm:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didTapConfirm: %@", LOG_TAG, abstractBottomSheetView);
    
    if ([self.twinmeApplication getInvitationSubscriptionTwincode]) {
        [self.subscriptionService cancelSubscription:self.subscription.purchaseToken];
    }
    
    [abstractBottomSheetView closeConfirmView];
}

- (void)didTapCancel:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didTapCancel: %@", LOG_TAG, abstractBottomSheetView);

    [abstractBottomSheetView closeConfirmView];
}

- (void)didClose:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didClose: %@", LOG_TAG, abstractBottomSheetView);
    
    [abstractBottomSheetView closeConfirmView];
}

- (void)didFinishCloseAnimation:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didFinishCloseAnimation: %@", LOG_TAG, abstractBottomSheetView);
        
    [abstractBottomSheetView removeFromSuperview];
}

#pragma mark - SubscriptionHeaderCellDelegate

- (void)subscriptionHeaderCellDidTapInfoView {
    DDLogVerbose(@"%@ subscriptionHeaderCellDidTapInfoView", LOG_TAG);

    PremiumServicesViewController *premiumServicesViewController = [[UIStoryboard storyboardWithName:@"iPhone" bundle:nil] instantiateViewControllerWithIdentifier:@"PremiumServicesViewController"];
    premiumServicesViewController.hideDoNotShow = YES;
    premiumServicesViewController.hideUpdate = YES;
    [self.navigationController presentViewController:premiumServicesViewController animated:YES completion:nil];
}

#pragma mark - AlertMessageViewDelegate

- (void)didCloseAlertMessage:(nonnull AlertMessageView *)alertMessageView {
    DDLogVerbose(@"%@ didCloseAlertMessage: %@", LOG_TAG, alertMessageView);
    
    [alertMessageView closeAlertView];
}

- (void)didFinishCloseAlertMessageAnimation:(nonnull AlertMessageView *)alertMessageView {
    DDLogVerbose(@"%@ didFinishCloseAlertMessageAnimation: %@", LOG_TAG, alertMessageView);
    
    [alertMessageView removeFromSuperview];
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);

    self.view.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    
    [self setNavigationTitle:TwinmeLocalizedString(@"in_app_subscription_view_subscription_title", nil)];
    
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    self.tableView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = roundf(DESIGN_INFO_HEIGHT * Design.HEIGHT_RATIO);
    [self.tableView registerNib:[UINib nibWithNibName:@"SubscriptionHeaderCell" bundle:nil] forCellReuseIdentifier:SUBSCRIPTION_HEADER_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SubscriptionInfoCell" bundle:nil] forCellReuseIdentifier:SUBSCRIPTION_INFO_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SubscriptionExternCell" bundle:nil] forCellReuseIdentifier:SUBSCRIPTION_EXTERN_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsIconCell" bundle:nil] forCellReuseIdentifier:SETTINGS_ICON_CELL_IDENTIFIER];
    [self.tableView registerNib:[UINib nibWithNibName:@"SettingsInformationCell" bundle:nil] forCellReuseIdentifier:SETTINGS_INFORMATION_CELL_IDENTIFIER];
}

- (void)finish {
    DDLogVerbose(@"%@ finish",LOG_TAG);
    
    if (self.subscriptionService) {
        [self.subscriptionService dispose];
        self.subscriptionService = nil;
    }
    
    if (self.navigationController.presentingViewController) {
        [self.navigationController dismissViewControllerAnimated:YES completion:nil];
    } else {
        [self.navigationController popViewControllerAnimated:YES];
    }
}

- (void)updateSubscription:(TLSubscription *)subscription {
    DDLogVerbose(@"%@ updateSubscription: %@", LOG_TAG, subscription);
    
    self.subscription = subscription;
    
    [self.items removeAllObjects];
    
    [self.items addObject:[[UISubscriptionInfoItem alloc] initWithType:SubscriptionInfoItemTypeSubscriptionOrigin value:self.subscription.merchant]];
    [self.items addObject:[[UISubscriptionInfoItem alloc] initWithType:SubscriptionInfoItemTypeSubscriptionDate value:subscription.validationDate / 1000]];
    [self.items addObject:[[UISubscriptionInfoItem alloc] initWithType:SubscriptionInfoItemTypeExpirationDate value:subscription.expirationDate / 1000]];
    
    if (self.subscription.merchant == TLMerchantIdentificationTypeApple) {
        [self.items addObject:[[UISubscriptionInfoItem alloc] initWithType:SubscriptionInfoItemTypeAutomaticRenewal value:0]];
    }
        
    [self.tableView reloadData];
}

- (void)cancelSubscription {
    
    DefaultConfirmView *defaultConfirmView = [[DefaultConfirmView alloc] init];
    defaultConfirmView.bottomSheetViewDelegate = self;
    [defaultConfirmView initWithTitle:TwinmeLocalizedString(@"in_app_subscription_view_cancel_subscription", nil) message:TwinmeLocalizedString(@"in_app_subscription_view_cancel_subscription_confirmation", nil) image:nil avatar:nil action: TwinmeLocalizedString(@"application_confirm", nil) actionColor:Design.DELETE_COLOR_RED cancel:TwinmeLocalizedString(@"application_cancel", nil)];
    [self.view addSubview:defaultConfirmView];
    [defaultConfirmView showConfirmView];
}

@end
