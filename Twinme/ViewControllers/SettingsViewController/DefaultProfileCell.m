/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import "DefaultProfileCell.h"

#import <Utils/NSString+Utils.h>

#import "SideMenuViewController.h"

#import <TwinmeCommon/Design.h>

//
// Interface: DefaultProfileCell ()
//

@interface DefaultProfileCell ()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *avatarViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *avatarViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *avatarView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *nameLabel;

@end

//
// Implementation: DefaultProfileCell
//

#undef LOG_TAG
#define LOG_TAG @"DefaultProfileCell"

@implementation DefaultProfileCell

- (void)awakeFromNib {
    
    [super awakeFromNib];
    
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    
    self.avatarViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.avatarViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.avatarView.userInteractionEnabled = YES;
    self.avatarView.layer.cornerRadius = self.avatarViewHeightConstraint.constant * 0.5;
    self.avatarView.clipsToBounds = YES;
    self.avatarView.isAccessibilityElement = YES;
        
    self.nameLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.nameLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.nameLabel.userInteractionEnabled = YES;
    self.nameLabel.textColor = Design.FONT_COLOR_DEFAULT;
    self.nameLabel.font = Design.FONT_REGULAR34;
}

- (void)prepareForReuse {
    
    [super prepareForReuse];
    
    self.avatarView.image = nil;
    self.nameLabel.text = nil;
}

- (void)bindWithName:(NSString *)name avatar:(UIImage *)avatar {
    
    self.avatarView.image = avatar;
    self.nameLabel.text = name;
    
    [self updateFont];
    [self updateColor];
}

- (void)updateFont {
    
    self.nameLabel.font = Design.FONT_REGULAR34;
}

- (void)updateColor {
    
    self.nameLabel.textColor = Design.FONT_COLOR_DEFAULT;
}

@end
