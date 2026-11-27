/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Utils/NSString+Utils.h>

#import "MenuAddExternalCallView.h"
#import "MenuIconCell.h"

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/UIViewController+Utils.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static NSString *MENU_ICON_CELL_IDENTIFIER = @"MenuIconCellIdentifier";

//
// Interface: MenuAddExternalCallView ()
//

@interface MenuAddExternalCallView ()<CAAnimationDelegate, UITableViewDelegate, UITableViewDataSource>

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *tableViewTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *tableViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *tableViewBottomConstraint;
@property (weak, nonatomic) IBOutlet UITableView *tableView;

@property (nonatomic) int count;
@property (nonatomic) int selectedValue;

@end

//
// Implementation: MenuAddExternalCallView
//

#undef LOG_TAG
#define LOG_TAG @"MenuAddExternalCallView"

@implementation MenuAddExternalCallView

#pragma mark - UIView

- (instancetype)init {
    DDLogVerbose(@"%@ init", LOG_TAG);
    
    NSArray *objects = [[NSBundle mainBundle] loadNibNamed:@"MenuAddExternalCallView" owner:self options:nil];
    self = [objects objectAtIndex:0];
    
    self.frame = CGRectMake(0, 0, Design.DISPLAY_WIDTH, Design.DISPLAY_HEIGHT);
    self.count = 2;
    
    if (self) {
        [self initViews];
    }
    return self;
}

#pragma mark - UITableViewDataSource

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ heightForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    return Design.SETTING_CELL_HEIGHT;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);
    
    return self.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    MenuIconCell *cell = [tableView dequeueReusableCellWithIdentifier:MENU_ICON_CELL_IDENTIFIER];
    if (!cell) {
        cell = [[MenuIconCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:MENU_ICON_CELL_IDENTIFIER];
    }
    
    NSString *title = @"";
    NSString *subtitle = @"";
    NSString *icon = @"";
    BOOL hideSeparator = NO;
    
    if (indexPath.row == 0) {
        title = TwinmeLocalizedString(@"premium_services_view_click_to_call_title", nil);
        subtitle = TwinmeLocalizedString(@"show_call_view_information_code", nil);
        icon = @"AddExternalCall";
    } else {
        title = TwinmeLocalizedString(@"premium_services_view_transfert_title", nil);
        subtitle = TwinmeLocalizedString(@"premium_services_view_transfert_subtitle", nil);
        icon = @"PremiumTransfertCallIcon4";
        hideSeparator = YES;
    }
    
    [cell bindWithTitle:title subTitle:subtitle icon:icon iconColor:Design.BLACK_COLOR hideSeparator:hideSeparator];
        
    return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if (indexPath.row == 0) {
        if ([self.menuAddExternalCallViewDelegate respondsToSelector:@selector(menuAddExternalCallDidSelectClickToCall:)]) {
            [self.menuAddExternalCallViewDelegate menuAddExternalCallDidSelectClickToCall:self];
        }
    } else {
        if ([self.menuAddExternalCallViewDelegate respondsToSelector:@selector(menuAddExternalCallDidSelectTransfer:)]) {
            [self.menuAddExternalCallViewDelegate menuAddExternalCallDidSelectTransfer:self];
        }
    }
}

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    [super initViews];
    
    self.titleLabel.text = TwinmeLocalizedString(@"calls_view_create_call_link_title", nil);
    
    CGFloat safeAreaInset;
    UIWindow *window = [UIViewController currentWindow];
    if (window) {
        safeAreaInset = window.safeAreaInsets.bottom;
    } else {
        safeAreaInset = self.safeAreaInsets.bottom;
    }
    
    self.tableViewTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.tableViewBottomConstraint.constant = safeAreaInset;
    self.tableViewHeightConstraint.constant = Design.SETTING_CELL_HEIGHT * self.count;

    self.tableView.scrollEnabled = NO;
    self.tableView.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    [self.tableView registerNib:[UINib nibWithNibName:@"MenuIconCell" bundle:nil] forCellReuseIdentifier:MENU_ICON_CELL_IDENTIFIER];
}

- (void)reloadData {
    DDLogVerbose(@"%@ reloadData", LOG_TAG);
    
    [self.tableView reloadData];
    self.tableView.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
}

#pragma mark - Private methods

- (void)finish {
    DDLogVerbose(@"%@ finish", LOG_TAG);
    
    if ([self.menuAddExternalCallViewDelegate respondsToSelector:@selector(cancelMenuAddExternalCallView:)]) {
        [self.menuAddExternalCallViewDelegate cancelMenuAddExternalCallView:self];
    }
}

@end

