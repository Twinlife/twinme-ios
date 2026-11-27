/*
 *  Copyright (c) 2023 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "ReactionCell.h"

#import <TwinmeCommon/UIReaction.h>
#import <TwinmeCommon/Design.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

//
// Interface: ReactionCell ()
//

@interface ReactionCell ()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *reactionViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *reactionView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *selectedViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *selectedView;

@end

//
// Implementation: ReactionCell
//

#undef LOG_TAG
#define LOG_TAG @"ReactionCell"

@implementation ReactionCell

- (void)awakeFromNib {
    [super awakeFromNib];
    
    self.backgroundColor = [UIColor clearColor];
    self.contentView.backgroundColor = [UIColor clearColor];
    self.reactionViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.selectedViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.selectedView.hidden = YES;
    self.selectedView.clipsToBounds = YES;
    self.selectedView.layer.cornerRadius = self.selectedViewHeightConstraint.constant * 0.5f;
    self.selectedView.backgroundColor = Design.GREY_BACKGROUND_COLOR;
}

- (void)bindWithReaction:(UIReaction *)uiReaction selected:(BOOL)selected {
    DDLogVerbose(@"%@ bindWithReaction: %@", LOG_TAG, uiReaction);
        
    self.reactionView.image = uiReaction.reactionImage;
    self.selectedView.hidden = !selected;
    
    [self updateColor];
}

- (void)updateColor {
    
    self.backgroundColor = [UIColor clearColor];
    self.selectedView.backgroundColor = Design.GREY_BACKGROUND_COLOR;
}

@end
