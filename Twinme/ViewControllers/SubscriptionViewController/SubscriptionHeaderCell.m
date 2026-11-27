/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "SubscriptionHeaderCell.h"

#import <Utils/NSString+Utils.h>

#import <TwinmeCommon/Design.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static const CGFloat DESIGN_LINE_SPACING = 6.f;

//
// Interface: SubscriptionHeaderCell ()
//

@interface SubscriptionHeaderCell ()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *iconImageViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *iconImageViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *iconImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *iconImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *infoLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *infoLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *infoItemViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *infoItemViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet UIView *infoItemView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *infoItemImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *infoItemImageView;

@end

//
// Implementation: SubscriptionHeaderCell
//

#undef LOG_TAG
#define LOG_TAG @"SubscriptionHeaderCell"

@implementation SubscriptionHeaderCell

- (void)awakeFromNib {
    DDLogVerbose(@"%@ awakeFromNib", LOG_TAG);
    
    [super awakeFromNib];
    
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    self.contentView.backgroundColor = [UIColor clearColor];
    
    self.iconImageViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.iconImageViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.iconImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;

    self.iconImageView.clipsToBounds = YES;
    self.iconImageView.layer.cornerRadius = Design.CONTAINER_RADIUS;
    
    self.infoLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.infoLabel.font = Design.FONT_MEDIUM34;
    self.infoLabel.textColor = Design.FONT_COLOR_DEFAULT;
    
    self.infoItemViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.infoItemViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.infoItemView.userInteractionEnabled = YES;
    self.infoItemView.isAccessibilityElement = YES;
    self.infoItemView.backgroundColor = [UIColor clearColor];
    
    UITapGestureRecognizer *tapInfoGesture = [[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(handleInfoViewTapGesture:)];
    [self.infoItemView addGestureRecognizer:tapInfoGesture];
        
    self.infoItemImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.infoItemImageView.tintColor = Design.BLACK_COLOR;
}

- (void)bindWithTitle:(NSString *)title subTitle:(NSString *)subTitle {
    DDLogVerbose(@"%@ bind", LOG_TAG);
    
    NSMutableAttributedString *attributedInfo = [[NSMutableAttributedString alloc] initWithString:title];
    if (subTitle && ![subTitle isEqual:@""]) {
        [attributedInfo appendAttributedString:[[NSMutableAttributedString alloc] initWithString:@"\n"]];
        [attributedInfo appendAttributedString:[[NSMutableAttributedString alloc] initWithString:subTitle attributes:[NSDictionary dictionaryWithObjectsAndKeys:Design.FONT_COLOR_GREY, NSForegroundColorAttributeName, nil]]];
    }
    
    NSMutableParagraphStyle *paragraphStyle = [[NSMutableParagraphStyle alloc] init];
    paragraphStyle.lineSpacing = roundf(DESIGN_LINE_SPACING * Design.HEIGHT_RATIO);
    [attributedInfo addAttribute:NSParagraphStyleAttributeName value:paragraphStyle range:NSMakeRange(0, attributedInfo.length)];
    
    self.infoLabel.attributedText = attributedInfo;
}

- (IBAction)handleInfoViewTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleInfoViewTapGesture", LOG_TAG);
    
    if (self.delegate && [self.delegate respondsToSelector:@selector(subscriptionHeaderCellDidTapInfoView)]) {
        [self.delegate subscriptionHeaderCellDidTapInfoView];
    }
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    self.infoLabel.font = Design.FONT_MEDIUM34;
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    self.infoLabel.textColor = Design.FONT_COLOR_DEFAULT;
}

@end
