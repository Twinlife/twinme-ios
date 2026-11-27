/*
 *  Copyright (c) 2024-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "PremiumFeatureConfirmView.h"

#import "PremiumServicesViewController.h"
#import "InAppSubscriptionViewController.h"
#import <TwinmeCommon/TwinmeNavigationController.h>

#import "BottomSheetActionCell.h"
#import "UIBottomSheetActionItem.h"

#import <Utils/NSString+Utils.h>

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/Utils.h>

#import "UIPremiumFeature.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static NSString *BOTTOM_SHEET_ACTION_CELL_IDENTIFIER = @"BottomSheetActionCellIdentifier";

static const CGFloat DESIGN_ACTION_HEIGHT = 120;

//
// Interface: PremiumFeatureConfirmView ()
//

@interface PremiumFeatureConfirmView () <UITableViewDelegate, UITableViewDataSource, BottomSheetActionDelegate>

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *premiumFeatureImageViewTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *premiumFeatureImageViewWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *premiumFeatureImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *premiumFeatureImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *actionTableViewTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *actionTableViewBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *actionTableViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UITableView *actionTableView;

@property (nonatomic) NSMutableArray<UIBottomSheetActionItem *> *items;
@property (nonatomic) UIViewController *parentViewController;

@end

//
// Implementation: ResetInvitationConfirmView
//

#undef LOG_TAG
#define LOG_TAG @"PremiumFeatureConfirmView"

@implementation PremiumFeatureConfirmView

#pragma mark - UIView

- (instancetype)init {
    DDLogVerbose(@"%@ init", LOG_TAG);
    
    NSArray *objects = [[NSBundle mainBundle] loadNibNamed:@"PremiumFeatureConfirmView" owner:self options:nil];
    self = [objects objectAtIndex:0];
    self.translatesAutoresizingMaskIntoConstraints = NO;
    
    if (self) {
        [self loadItems];
        [self initViews];
    }
    return self;
}

- (void)initWithPremiumFeature:(UIPremiumFeature *)premiumFeature parentViewController:(UIViewController *)parentViewController {
    DDLogVerbose(@"%@ initWithPremiumFeature: %@", LOG_TAG, premiumFeature);
        
    self.titleLabel.text = [premiumFeature getTitle];
    self.premiumFeatureImageView.image = [premiumFeature getImage];
    self.parentViewController = parentViewController;
}

#pragma mark - BottomSheetActionDelegate

- (void)didTapAction:(UIBottomSheetActionItem *)item {
    DDLogVerbose(@"%@ didTapAction: %@", LOG_TAG, item);
    
    [Utils hapticFeedback:UIImpactFeedbackStyleMedium];
    
    switch (item.type) {
        case BottomSheetActionItemTypePremium: {
            PremiumServicesViewController *premiumServicesViewController = [[UIStoryboard storyboardWithName:@"iPhone" bundle:nil] instantiateViewControllerWithIdentifier:@"PremiumServicesViewController"];
            premiumServicesViewController.hideDoNotShow = YES;
            [self.parentViewController presentViewController:premiumServicesViewController animated:YES completion:^{
                [self closeConfirmView];
            }];
            break;
        }
            
        case BottomSheetActionItemTypeStore: {
            InAppSubscriptionViewController *inAppSubscriptionViewController = [[UIStoryboard storyboardWithName:@"iPhone" bundle:nil] instantiateViewControllerWithIdentifier:@"InAppSubscriptionViewController"];
            TwinmeNavigationController *navigationController = [[TwinmeNavigationController alloc] initWithRootViewController:inAppSubscriptionViewController];
            [self.parentViewController presentViewController:navigationController animated:YES completion:^{
                [self closeConfirmView];
            }];
            break;
            break;
        }

        default:
            break;
    }
    
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    return 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath  {
    DDLogVerbose(@"%@ tableView: %@ heightForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    return roundf(DESIGN_ACTION_HEIGHT * Design.HEIGHT_RATIO);
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForFooterInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return CGFLOAT_MIN;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    UIBottomSheetActionItem *item = [self.items objectAtIndex:indexPath.row];
    
    BottomSheetActionCell *bottomSheetActionCell = (BottomSheetActionCell *)[tableView dequeueReusableCellWithIdentifier:BOTTOM_SHEET_ACTION_CELL_IDENTIFIER];
    if (!bottomSheetActionCell) {
        bottomSheetActionCell = [[BottomSheetActionCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:BOTTOM_SHEET_ACTION_CELL_IDENTIFIER];
    }
    bottomSheetActionCell.bottomSheetActionDelegate = self;
    [bottomSheetActionCell bindWithItem:item];
    return bottomSheetActionCell;
}

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    [super initViews];
    
    self.premiumFeatureImageViewTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.premiumFeatureImageViewWidthConstraint.constant *= Design.WIDTH_RATIO;
    self.premiumFeatureImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.actionTableViewTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.actionTableViewBottomConstraint.constant *= Design.HEIGHT_RATIO;
    self.actionTableViewHeightConstraint.constant = roundf(DESIGN_ACTION_HEIGHT * Design.HEIGHT_RATIO) * self.items.count;
    
    self.actionTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.actionTableView registerNib:[UINib nibWithNibName:@"BottomSheetActionCell" bundle:nil] forCellReuseIdentifier:BOTTOM_SHEET_ACTION_CELL_IDENTIFIER];
    
    self.actionTableView.backgroundColor = [UIColor clearColor];
    self.actionTableView.dataSource = self;
    self.actionTableView.scrollEnabled = NO;
    self.actionTableView.rowHeight = roundf(DESIGN_ACTION_HEIGHT * Design.HEIGHT_RATIO);
    
    self.bulletView.hidden = YES;
    self.iconView.hidden = YES;
    self.avatarContainerView.hidden = YES;
    
    self.messageLabel.text = TwinmeLocalizedString(@"application_premium_feature_message", nil);
    self.confirmLabel.text = TwinmeLocalizedString(@"application_premium_feature_title", nil);
        
    self.confirmView.hidden = YES;
    self.confirmView.backgroundColor = Design.MAIN_COLOR;
    self.cancelLabel.textColor = Design.FONT_COLOR_DEFAULT;
}

- (void)loadItems {
    DDLogVerbose(@"%@ loadItems", LOG_TAG);
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    TwinmeApplication *twinmeApplication = [delegate twinmeApplication];
    
    self.items = [[NSMutableArray alloc]init];
    [self.items addObject:[[UIBottomSheetActionItem alloc] initWithType:BottomSheetActionItemTypeStore]];
    [self.items addObject:[[UIBottomSheetActionItem alloc] initWithType:BottomSheetActionItemTypePremium]];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    [super updateColor];
    
    if (self.forceDarkMode) {
        self.cancelLabel.textColor = [UIColor whiteColor];
    } else {
        self.cancelLabel.textColor = Design.FONT_COLOR_DEFAULT;
    }
}

@end
