/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Utils/NSString+Utils.h>

#import "AddInvitationCodeCell.h"

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/UIColor+Hex.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_ROUNDED_VIEW_INSET = 16;

//
// Interface: AddInvitationCodeCell ()
//

@interface AddInvitationCodeCell ()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *addRoundedViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *addRoundedViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *addRoundedView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *addImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *addImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelHeightConstraint;
@property (weak, nonatomic) IBOutlet UILabel *nameLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *accessoryImageViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *accessoryImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *accessoryImageView;

@end

//
// Implementation: AddInvitationCodeCell
//

#undef LOG_TAG
#define LOG_TAG @"AddInvitationCodeCell"

@implementation AddInvitationCodeCell

- (void)awakeFromNib {
    DDLogVerbose(@"%@ awakeFromNib", LOG_TAG);
    
    [super awakeFromNib];
    
    self.addRoundedViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.addRoundedViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.addRoundedView.layer.cornerRadius = self.addRoundedViewHeightConstraint.constant * 0.5f;
    
    self.addImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.addImageView.image = [self.addImageView.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    [self.addImageView setTintColor:[UIColor whiteColor]];
    
    self.nameLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.nameLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.nameLabelTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.nameLabelBottomConstraint.constant *= Design.HEIGHT_RATIO;
    self.nameLabelHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.nameLabel.font = Design.FONT_MEDIUM32;
    
    self.accessoryImageViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.accessoryImageViewHeightConstraint.constant = Design.ACCESSORY_HEIGHT;
    
    if (@available(iOS 26.0, *)) {
        self.addRoundedView.backgroundColor = [UIColor clearColor];
        UIVisualEffect *closeEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *closeEffectView = [[UIVisualEffectView alloc] initWithEffect:closeEffect];
        closeEffectView.backgroundColor = [UIColor colorWithHexString:Design.DEFAULT_COLOR alpha:1.0];
        closeEffectView.frame = self.addRoundedView.bounds;
        closeEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        closeEffectView.userInteractionEnabled = NO;
        closeEffectView.layer.cornerRadius = self.addRoundedViewHeightConstraint.constant * 0.5;
        closeEffectView.clipsToBounds = YES;
        [self.addRoundedView insertSubview:closeEffectView atIndex:0];
        self.nameLabel.textColor = [UIColor whiteColor];
        self.accessoryImageView.tintColor = [UIColor whiteColor];
    } else {
        self.addRoundedView.backgroundColor = Design.MAIN_COLOR;
        self.addRoundedView.layer.cornerRadius = self.addRoundedViewHeightConstraint.constant * 0.5f;
        self.addRoundedView.clipsToBounds = YES;
        self.nameLabel.textColor = Design.FONT_COLOR_DEFAULT;
        self.accessoryImageView.tintColor = Design.ACCESSORY_COLOR;
    }
}

- (void)prepareForReuse {
    DDLogVerbose(@"%@ prepareForReuse", LOG_TAG);
    
    [super prepareForReuse];
}

- (void)bindWithTitle:(nonnull NSString *)title subTitle:(nonnull NSString *)subTitle {
    DDLogVerbose(@"%@ bindWithTitle: %@ subTitle: %@", LOG_TAG, title, subTitle);
    
    UIColor *titleColor = Design.FONT_COLOR_DEFAULT;
    UIColor *subTitleColor = Design.FONT_COLOR_GREY;
    
    if (@available(iOS 26.0, *)) {
        titleColor = [UIColor whiteColor];
        subTitleColor = [UIColor whiteColor];
    }
    
    NSMutableAttributedString *attributedString = [[NSMutableAttributedString alloc] initWithString:@""];
    [attributedString appendAttributedString:[[NSMutableAttributedString alloc] initWithString:title attributes:[NSDictionary dictionaryWithObjectsAndKeys:Design.FONT_MEDIUM32, NSFontAttributeName, titleColor, NSForegroundColorAttributeName, nil]]];
    [attributedString appendAttributedString:[[NSMutableAttributedString alloc] initWithString:@"\n"]];
    [attributedString appendAttributedString:[[NSMutableAttributedString alloc] initWithString:subTitle attributes:[NSDictionary dictionaryWithObjectsAndKeys:Design.FONT_MEDIUM28, NSFontAttributeName, subTitleColor, NSForegroundColorAttributeName, nil]]];
    
    self.nameLabel.attributedText = attributedString;
    
    if (self.displayMode == AbstractTableViewCellContainerDisplayModeInset) {
        CGFloat inset = DESIGN_ROUNDED_VIEW_INSET * Design.WIDTH_RATIO;
        self.addRoundedViewLeadingConstraint.constant = inset;
        self.nameLabelLeadingConstraint.constant = inset;
        self.accessoryImageViewTrailingConstraint.constant = inset;
    }
    
    [self updateColor];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    if (@available(iOS 26.0, *)) {
        self.accessoryImageView.tintColor = [UIColor whiteColor];
    } else {
        [self configureContainerWithBackgroundColor:Design.BOTTOM_SHEET_BACKGROUND_COLOR];
        self.accessoryImageView.tintColor = Design.ACCESSORY_COLOR;
    }
}
@end
