/*
 *  Copyright (c) 2016-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Christian Jacquemot (Christian.Jacquemot@twinlife-systems.com)
 *   Chedi Baccari (Chedi.Baccari@twinlife-systems.com)
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "SendButtonView.h"

#import <TwinmeCommon/Design.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_HEIGHT_INSET = 24;
static CGFloat DESIGN_LEFT_INSET = 8;
static CGFloat DESIGN_INPUT_BAR_MARGIN = 10;
// static CGFloat DESIGN_SEND_MARGIN = 14;

//
// Interface: SendButtonView
//

#undef LOG_TAG
#define LOG_TAG @"SendButtonView"


@interface SendButtonView ()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sendViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sendImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *sendImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *editImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *editImageView;

@property (strong, nonatomic) UIView *contentView;
@property (nonatomic) BOOL enable;
@property (nonatomic) BOOL setupConstraints;

@end

//
// Implementation: SendButtonView
//

@implementation SendButtonView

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
    
    self.sendView.hidden = enable;
    self.editView.hidden = !enable;
}

- (void)setEnabled:(BOOL)enable {
    
    if (enable) {
        self.sendView.alpha = 1.0;
    } else {
        self.sendView.alpha = 0.7;
    }
    
    if (enable != self.enable) {
        self.enable = enable;
    }
}

- (BOOL)isEnabled {
    
    return self.enable;
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    CGFloat sendViewHeight = Design.FONT_REGULAR32.lineHeight + (DESIGN_HEIGHT_INSET * Design.HEIGHT_RATIO * 2);

    if (self.setupConstraints) {
        self.translatesAutoresizingMaskIntoConstraints = NO;

        NSLayoutConstraint *heightConstraint = [NSLayoutConstraint constraintWithItem:self attribute:NSLayoutAttributeHeight relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:1.0 constant:sendViewHeight + DESIGN_INPUT_BAR_MARGIN];
        NSLayoutConstraint *widthConstraint = [NSLayoutConstraint constraintWithItem:self attribute:NSLayoutAttributeWidth relatedBy:NSLayoutRelationEqual toItem:nil attribute:NSLayoutAttributeNotAnAttribute multiplier:1.0 constant:(DESIGN_LEFT_INSET * 2 + sendViewHeight)];

        [self addConstraint:heightConstraint];
        [self addConstraint:widthConstraint];
    }
    
    self.sendViewHeightConstraint.constant = Design.FONT_REGULAR32.lineHeight + (DESIGN_HEIGHT_INSET * Design.HEIGHT_RATIO * 2);
    self.sendView.backgroundColor = Design.MAIN_COLOR;
    self.sendView.clipsToBounds = YES;
    self.sendView.layer.cornerRadius = self.sendViewHeightConstraint.constant * 0.5;
    
    self.sendImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.editView.backgroundColor = [UIColor colorWithRed:38./255. green:209./255. blue:160./255. alpha:1.0];
    self.editView.clipsToBounds = YES;
    self.editView.layer.cornerRadius = self.sendViewHeightConstraint.constant * 0.5;
    
    self.editImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.editImageView.tintColor = [UIColor whiteColor];
}

- (void)loadContentView {
    DDLogVerbose(@"%@ loadContentView", LOG_TAG);

    if (self.contentView) {
        return;
    }

    self.enable = NO;

    NSArray *objects = [[NSBundle mainBundle] loadNibNamed:@"SendButtonView" owner:self options:nil];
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
