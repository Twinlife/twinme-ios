/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "SubscriptionInfoCell.h"
#import "UISubscriptionInfoItem.h"

#import <TwinmeCommon/Design.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

//
// Interface: SubscriptionInfoCell
//

@interface SubscriptionInfoCell()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *iconViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *iconViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *iconView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *titleLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *titleLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *valueLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *valueLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *valueLabel;

@end

//
// Implementation: SubscriptionInfoCell
//

#undef LOG_TAG
#define LOG_TAG @"SubscriptionInfoCell"

@implementation SubscriptionInfoCell

- (void)awakeFromNib {
    DDLogVerbose(@"%@ awakeFromNib", LOG_TAG);
    
    [super awakeFromNib];
        
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    self.contentView.backgroundColor = [UIColor clearColor];
    
    self.iconViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.iconViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.iconView.tintColor = Design.BLACK_COLOR;
    
    self.titleLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.titleLabel.font = Design.FONT_REGULAR32;
    self.titleLabel.textColor = Design.FONT_COLOR_DEFAULT;
    
    self.valueLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.valueLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.valueLabel.font = Design.FONT_REGULAR32;
    self.valueLabel.textColor = Design.FONT_COLOR_DEFAULT;
    
    if ([[UIApplication sharedApplication] userInterfaceLayoutDirection] == UIUserInterfaceLayoutDirectionRightToLeft) {
        self.valueLabel.textAlignment = NSTextAlignmentLeft;
    }
        
}

- (void)bindWithItem:(nonnull UISubscriptionInfoItem *)item hideSeparator:(BOOL)hideSeparator {
    DDLogVerbose(@"%@ bindWithItem: %@ hideSeparator: %d", LOG_TAG, item, hideSeparator);

    self.separatorView.hidden = hideSeparator;
        
    self.titleLabel.text = item.title;
    
    if (!item.value) {
        self.valueLabel.hidden = YES;
    } else {
        self.valueLabel.hidden = NO;
        self.valueLabel.text = item.value;
    }
    
    if (item.icon) {
        self.iconView.hidden = NO;
        self.iconView.image = [item.icon imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        self.iconView.tintColor = item.iconColor;
    } else {
        self.iconView.hidden = YES;
    }
    
    [self updateColor];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    self.separatorView.backgroundColor = Design.SEPARATOR_COLOR_GREY;
    self.valueLabel.textColor = Design.FONT_COLOR_DEFAULT;
    self.titleLabel.textColor = Design.FONT_COLOR_DEFAULT;
}

@end
