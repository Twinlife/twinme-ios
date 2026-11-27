/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "SectionHeaderCell.h"

#import <Utils/NSString+Utils.h>

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/PaddingLabel.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

//
// Interface: SectionHeaderCell
//

@interface SectionHeaderCell()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *titleLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *titleLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *titleLabelBottomConstraint;
@property (weak, nonatomic) IBOutlet UILabel *titleLabel;

@end

//
// Implementation: SectionHeaderCell
//

#undef LOG_TAG
#define LOG_TAG @"SectionHeaderCell"

@implementation SectionHeaderCell

- (void)awakeFromNib {
    DDLogVerbose(@"%@ awakeFromNib", LOG_TAG);
    
    [super awakeFromNib];
    
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    self.contentView.backgroundColor = Design.WHITE_COLOR;
    
    self.titleLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.titleLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.titleLabelBottomConstraint.constant *= Design.HEIGHT_RATIO;
    self.titleLabel.font = Design.FONT_BOLD26;
    self.titleLabel.textColor = Design.FONT_COLOR_DEFAULT;
}

- (void)bindWithTitle:(nonnull NSString *)title backgroundColor:(nonnull UIColor *)backgroundColor uppercaseString:(BOOL)uppercaseString {
    DDLogVerbose(@"%@ bindWithTitle: %@ backgroundColor: %@", LOG_TAG, title, backgroundColor);
    
    if (uppercaseString) {
        self.titleLabel.text = title.uppercaseString;
    } else {
        self.titleLabel.text = title;
    }
    
    self.contentView.backgroundColor = backgroundColor;
    
    [self updateFont];
    [self updateColor];
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    self.titleLabel.font = Design.FONT_BOLD26;
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    self.titleLabel.textColor = Design.FONT_COLOR_DEFAULT;
}

@end
