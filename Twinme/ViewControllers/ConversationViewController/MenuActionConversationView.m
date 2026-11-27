/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "MenuActionConversationView.h"
#import "MenuActionConversationCell.h"
#import "UIActionConversation.h"

#import <TwinmeCommon/ApplicationDelegate.h>
#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/TwinmeApplication.h>
#import <Twinme/TLTwinmeContext.h>

#import "UIView+GradientBackgroundColor.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_FOOTER_HEIGHT = 80.f;
static CGFloat OFFSET_VISIBILITY_DELAY = 0.05f;

static NSString *MENU_ACTION_CONVERSATION_CELL_IDENTIFIER = @"MenuActionConversationCellIdentifier";

//
// Interface: MenuActionConversationView ()
//

@interface MenuActionConversationView () <UITableViewDelegate, UITableViewDataSource>

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *tableViewTopConstraint;
@property (weak, nonatomic) IBOutlet UITableView *tableView;

@property (nonatomic) UIView *backgroundView;
@property (nonatomic) UIVisualEffectView *visualEffectView;

@property (nonatomic) NSMutableArray *actions;
@property (nonatomic) BOOL startCellAnimation;

@end

//
// Implementation: MenuActionConversationView
//

#undef LOG_TAG
#define LOG_TAG @"MenuActionConversationView"

@implementation MenuActionConversationView

#pragma mark - UIView

- (instancetype)init:(BOOL)sendAllowed {
    DDLogVerbose(@"%@ init", LOG_TAG);
    
    NSArray *objects = [[NSBundle mainBundle] loadNibNamed:@"MenuActionConversationView" owner:self options:nil];
    self = [objects objectAtIndex:0];
    
    self.frame = CGRectMake(0, 0, Design.DISPLAY_WIDTH, Design.DISPLAY_HEIGHT);
    
    if (self) {
        _startCellAnimation = NO;
        _sendAllowed = sendAllowed;
        [self initViews];
    }
    return self;
}

- (void)initWithActions {
    DDLogVerbose(@"%@ initWithActions", LOG_TAG);
    
    self.actions = [[NSMutableArray alloc]init];
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    TLTwinmeContext *twinmeContext = [delegate twinmeContext];
    
    [self.actions addObject:[[UIActionConversation alloc]initWithConversationActionType:ConversationActionTypeCamera spaceSettings:[twinmeContext defaultSpaceSettings] enabled:self.sendAllowed]];
    [self.actions addObject:[[UIActionConversation alloc]initWithConversationActionType:ConversationActionTypeGallery spaceSettings:[twinmeContext defaultSpaceSettings] enabled:self.sendAllowed]];
    [self.actions addObject:[[UIActionConversation alloc]initWithConversationActionType:ConversationActionTypeFile spaceSettings:[twinmeContext defaultSpaceSettings] enabled:self.sendAllowed]];
    [self.actions addObject:[[UIActionConversation alloc]initWithConversationActionType:ConversationActionTypePoll spaceSettings:[twinmeContext defaultSpaceSettings] enabled:self.sendAllowed]];
    [self.actions addObject:[[UIActionConversation alloc]initWithConversationActionType:ConversationActionTypeMediasAndFiles spaceSettings:[twinmeContext defaultSpaceSettings] enabled:YES]];
    [self.actions addObject:[[UIActionConversation alloc]initWithConversationActionType:ConversationActionTypeManageConversation spaceSettings:[twinmeContext defaultSpaceSettings] enabled:YES]];
    [self.actions addObject:[[UIActionConversation alloc]initWithConversationActionType:ConversationActionTypeReset spaceSettings:[twinmeContext defaultSpaceSettings] enabled:YES]];
}

- (void)openMenu {
    DDLogVerbose(@"%@ openMenu", LOG_TAG);

    [self updateBackgroundForReduceTransparency];
    self.hidden = NO;

    [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
        self.backgroundView.alpha = 1.0f;
     } completion:^(BOOL finished) {
         self.startCellAnimation = YES;
         [self.tableView reloadData];
     }];
}

- (void)layoutSubviews {
    DDLogVerbose(@"%@ layoutSubviews", LOG_TAG);

    CGFloat actionsHeight = self.actions.count * Design.CELL_HEIGHT;
    CGFloat bottomSpacing = DESIGN_FOOTER_HEIGHT * Design.HEIGHT_RATIO;
    CGFloat topSpacing = MAX(0.f, CGRectGetHeight(self.bounds) - actionsHeight - bottomSpacing);
    if (self.tableViewTopConstraint.constant != topSpacing) {
        self.tableViewTopConstraint.constant = topSpacing;
    }

    [super layoutSubviews];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    DDLogVerbose(@"%@ numberOfSectionsInTableView: %@", LOG_TAG, tableView);
    
    return 1;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForHeaderInSection: %ld", LOG_TAG, tableView, (long)section);

    return CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ heightForFooterInSection: %ld", LOG_TAG, tableView, (long)section);

    return DESIGN_FOOTER_HEIGHT * Design.HEIGHT_RATIO;
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ viewForFooterInSection: %ld", LOG_TAG, tableView, (long)section);

    UIView *footerView = [[UIView alloc] init];
    footerView.backgroundColor = [UIColor clearColor];
    footerView.userInteractionEnabled = NO;
    return footerView;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath  {
    DDLogVerbose(@"%@ tableView: %@ heightForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    return Design.CELL_HEIGHT;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ tableView: %@ numberOfRowsInSection: %ld", LOG_TAG, tableView, (long)section);
    
    if (self.startCellAnimation) {
        return self.actions.count;
    }
    
    return 0;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ cellForRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    MenuActionConversationCell *cell = [tableView dequeueReusableCellWithIdentifier:MENU_ACTION_CONVERSATION_CELL_IDENTIFIER];
    if (!cell) {
        cell = [[MenuActionConversationCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:MENU_ACTION_CONVERSATION_CELL_IDENTIFIER];
    }
    
    NSInteger actionIndex = self.actions.count - indexPath.row - 1;
    CGFloat delay = OFFSET_VISIBILITY_DELAY * actionIndex;
    UIActionConversation *actionConversation = [self.actions objectAtIndex:actionIndex];
    [cell bindWithAction:actionConversation delay:delay];
    
    return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ tableView: %@ didSelectRowAtIndexPath: %@", LOG_TAG, tableView, indexPath);
    
    if ([self.menuActionConversationDelegate respondsToSelector:@selector(didSelectAction:)]) {
        NSInteger actionIndex = self.actions.count - indexPath.row - 1;
        UIActionConversation *actionConversation = [self.actions objectAtIndex:actionIndex];
        [self.menuActionConversationDelegate didSelectAction:actionConversation];
        [self resetAnimation];
    }
}

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.backgroundColor = [UIColor clearColor];
    
    UIColor *gradientColorStart = Design.WHITE_COLOR;
    UIColor *gradientColorEnd = Design.WHITE_COLOR_20_OPACITY;
    
    if ([[UIApplication sharedApplication] userInterfaceLayoutDirection] == UIUserInterfaceLayoutDirectionLeftToRight) {
        [self setupGradientBackgroundFromColors:@[(id)gradientColorStart.CGColor, (id)gradientColorEnd.CGColor] opacity:1.0 orientation:GradientOrientationHorizontal];
    } else {
        [self setupGradientBackgroundFromColors:@[(id)gradientColorEnd.CGColor, (id)gradientColorStart.CGColor] opacity:1.0 orientation:GradientOrientationHorizontal];
    }
    
    UIBlurEffect *blurEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleLight];
    
    ApplicationDelegate *delegate = (ApplicationDelegate *)[[UIApplication sharedApplication] delegate];
    TwinmeApplication *twinmeApplication = [delegate twinmeApplication];
    TLTwinmeContext *twinmeContext = [delegate twinmeContext];
    
    if ([twinmeApplication darkModeEnable:[twinmeContext defaultSpaceSettings]]) {
        blurEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark];
    }
    
    self.backgroundView = [[UIView alloc] initWithFrame:self.bounds];
    self.backgroundView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.backgroundView.alpha = 0.f;
    [self insertSubview:self.backgroundView belowSubview:self.tableView];

    self.visualEffectView = [[UIVisualEffectView alloc]initWithEffect:blurEffect];
    self.visualEffectView.userInteractionEnabled = NO;
    self.visualEffectView.frame = self.bounds;
    self.visualEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.backgroundView addSubview:self.visualEffectView];
    
    UITapGestureRecognizer *tapGestureRecognizer = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleCloseMenu:)];
    [self.backgroundView addGestureRecognizer:tapGestureRecognizer];
    [self updateBackgroundForReduceTransparency];
        
    self.tableView.delegate = self;
    self.tableView.dataSource = self;
    self.tableView.scrollEnabled = NO;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    [self.tableView registerNib:[UINib nibWithNibName:@"MenuActionConversationCell" bundle:nil] forCellReuseIdentifier:MENU_ACTION_CONVERSATION_CELL_IDENTIFIER];
    self.tableView.backgroundColor = [UIColor clearColor];
    self.tableView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    
    [self initWithActions];
    [self setNeedsLayout];
}

- (void)updateBackgroundForReduceTransparency {
    DDLogVerbose(@"%@ updateBackgroundForReduceTransparency", LOG_TAG);

    BOOL reduceTransparencyEnabled = UIAccessibilityIsReduceTransparencyEnabled();
    self.backgroundView.backgroundColor = reduceTransparencyEnabled ? Design.WHITE_COLOR : [UIColor clearColor];
    self.visualEffectView.hidden = reduceTransparencyEnabled;
}

- (void)handleCloseMenu:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleCloseMenu: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        if ([self.menuActionConversationDelegate respondsToSelector:@selector(cancelMenuAction)]) {
            [self.menuActionConversationDelegate cancelMenuAction];
            [self resetAnimation];
        }
    }
}

- (void)resetAnimation {
    DDLogVerbose(@"%@ resetAnimation", LOG_TAG);
    
    self.backgroundView.alpha = 0.f;
    self.startCellAnimation = NO;
    [self.tableView reloadData];
}

@end
