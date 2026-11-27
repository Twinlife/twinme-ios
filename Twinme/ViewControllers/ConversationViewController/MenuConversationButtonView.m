/*
 *  Copyright (c) 2022-2025 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "MenuConversationButtonView.h"

#import <TwinmeCommon/Design.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_HEIGHT_INSET = 24;
static CGFloat DESIGN_LEFT_INSET = 8;
static CGFloat DESIGN_INPUT_BAR_MARGIN = 10;

//
// Interface: MenuConversationButtonView
//

#undef LOG_TAG
#define LOG_TAG @"MenuConversationButtonView"


@interface MenuConversationButtonView ()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *menuViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *menuImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *menuImageView;
@property (weak, nonatomic) IBOutlet UIImageView *closeImageView;

@property (strong, nonatomic) UIView *contentView;
@property (nonatomic) BOOL setupConstraints;

@end

//
// Implementation: RecordButtonView
//

@implementation MenuConversationButtonView

#pragma mark - UIView

- (instancetype)init {
    DDLogVerbose(@"%@ init", LOG_TAG);

    self = [self initWithFrame:CGRectZero];
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
    DDLogVerbose(@"%@ initWithFrame: %@", LOG_TAG, NSStringFromCGRect(frame));

    self = [super initWithFrame:frame];
    if (self) {
        self.setupConstraints = YES;
        [self loadContentView];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);

    self = [super initWithCoder:coder];
    if (self) {
        self.setupConstraints = NO;
        [self loadContentView];
    }
    return self;
}

- (void)editMode:(BOOL)enable {
    DDLogVerbose(@"%@ editMode: %@", LOG_TAG, enable ? @"YES" : @"NO");
    
    self.menuView.hidden = enable;
    self.closeView.hidden = !enable;
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);

    CGFloat recordViewHeight = Design.FONT_REGULAR32.lineHeight + (DESIGN_HEIGHT_INSET * Design.HEIGHT_RATIO * 2) + DESIGN_INPUT_BAR_MARGIN;

    if (self.setupConstraints) {
        self.translatesAutoresizingMaskIntoConstraints = NO;

        NSLayoutConstraint *heightConstraint = [NSLayoutConstraint constraintWithItem:self attribute:NSLayoutAttributeHeight relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:1.0 constant:recordViewHeight];
        NSLayoutConstraint *widthConstraint = [NSLayoutConstraint constraintWithItem:self attribute:NSLayoutAttributeWidth relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:1.0 constant:DESIGN_LEFT_INSET + recordViewHeight];

        [self addConstraint:heightConstraint];
        [self addConstraint:widthConstraint];
    }

    self.menuViewHeightConstraint.constant = Design.FONT_REGULAR32.lineHeight + (DESIGN_HEIGHT_INSET * Design.HEIGHT_RATIO * 2);
        
    self.menuView.userInteractionEnabled = YES;
    self.menuView.backgroundColor = Design.MAIN_COLOR;
    self.menuView.clipsToBounds = YES;
    self.menuView.layer.cornerRadius = self.menuViewHeightConstraint.constant * 0.5;
    
    self.menuImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.menuImageView.tintColor = [UIColor whiteColor];
    
    self.closeImageView.tintColor = Design.BLACK_COLOR;
}

- (void)loadContentView {
    DDLogVerbose(@"%@ loadContentView", LOG_TAG);

    if (self.contentView) {
        return;
    }

    NSArray *objects = [[NSBundle mainBundle] loadNibNamed:@"MenuConversationButtonView" owner:self options:nil];
    self.contentView = [objects firstObject];
    self.contentView.translatesAutoresizingMaskIntoConstraints = NO;
    self.contentView.backgroundColor = [UIColor clearColor];
    [self addSubview:self.contentView];

    [NSLayoutConstraint activateConstraints:@[
        [self.contentView.topAnchor constraintEqualToAnchor:self.topAnchor],
        [self.contentView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [self.contentView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [self.contentView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]
    ]];

    [self initViews];
}

@end
