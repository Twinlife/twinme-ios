/*
 *  Copyright (c) 2019-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinlife/TLConversationService.h>

#import <Twinme/TLCallReceiver.h>
#import <Twinme/TLTwinmeAttributes.h>

#import <Utils/NSString+Utils.h>

#import "CallCell.h"

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/UIContact.h>
#import <TwinmeCommon/UIColor+Hex.h>

#import "UICall.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

//
// Interface: CallCell ()
//

@interface CallCell ()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *avatarViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *avatarViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *avatarView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *nameLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *typeViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *typeViewWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *typeViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *typeView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *typeLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *typeLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *typeLabelTopConstraint;
@property (weak, nonatomic) IBOutlet UILabel *typeLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *dateLabelWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *dateLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *dateLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *timeLabelWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *timeLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *timeLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *certifiedRelationImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *certifiedRelationImageViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *certifiedRelationImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *separatorViewBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *separatorViewHeightConstraint;

@property (nonatomic) TLCallDescriptor *callDescriptor;

@end

//
// Implementation: CallCell
//

#undef LOG_TAG
#define LOG_TAG @"CallCell"

@implementation CallCell

- (void)awakeFromNib {
    [super awakeFromNib];
    
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    [self configureContainerWithBackgroundColor:Design.WHITE_COLOR];
    
    self.avatarViewHeightConstraint.constant = Design.AVATAR_HEIGHT;
    self.avatarViewLeadingConstraint.constant = Design.AVATAR_LEADING;
    
    CALayer *avatarViewLayer = self.avatarView.layer;
    avatarViewLayer.cornerRadius = self.avatarViewHeightConstraint.constant * 0.5;
    avatarViewLayer.masksToBounds = YES;
    
    self.nameLabelTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.nameLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.nameLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.nameLabel.font = Design.FONT_MEDIUM34;
    self.nameLabel.textColor = Design.FONT_COLOR_DEFAULT;
    
    self.typeViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.typeViewWidthConstraint.constant *= Design.WIDTH_RATIO;
    self.typeViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.typeView.tintColor = Design.UNSELECTED_TAB_COLOR;
    
    self.typeLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.typeLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.typeLabelTopConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.typeLabel.font = Design.FONT_MEDIUM28;
    self.typeLabel.textColor = Design.UNSELECTED_TAB_COLOR;
    
    self.dateLabelWidthConstraint.constant *= Design.WIDTH_RATIO;
    self.dateLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.dateLabel.font = Design.FONT_MEDIUM26;
    self.dateLabel.textColor = Design.UNSELECTED_TAB_COLOR;
    
    self.timeLabelWidthConstraint.constant *= Design.WIDTH_RATIO;
    self.timeLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.timeLabel.font = Design.FONT_MEDIUM26;
    self.timeLabel.textColor = Design.UNSELECTED_TAB_COLOR;
    
    if ([[UIApplication sharedApplication] userInterfaceLayoutDirection] == UIUserInterfaceLayoutDirectionRightToLeft) {
        self.dateLabel.textAlignment = NSTextAlignmentLeft;
        self.timeLabel.textAlignment = NSTextAlignmentLeft;
    }
    
    self.certifiedRelationImageViewHeightConstraint.constant = Design.CERTIFIED_HEIGHT;
    self.certifiedRelationImageViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.separatorViewBottomConstraint.constant = Design.SEPARATOR_HEIGHT;
    self.separatorViewHeightConstraint.constant = Design.SEPARATOR_HEIGHT;
    
    self.separatorView.backgroundColor = Design.SEPARATOR_COLOR_GREY;
    self.separatorView.alpha = 0.5f;
}

- (void)prepareForReuse {
    
    [super prepareForReuse];
}

- (void)bindWithCall:(UICall *)uiCall hideSeparator:(BOOL)hideSeparator {
    DDLogVerbose(@"%@ bindWithCall: %@", LOG_TAG, uiCall);
    
    self.callDescriptor = [uiCall getLastCallDescriptor];
    self.certifiedRelationImageView.hidden = YES;
    self.nameLabelTrailingConstraint.constant = Design.NAME_TRAILING;
    
    if (uiCall.uiContact) {
        if ([uiCall getCount] > 1) {
            self.nameLabel.text = [NSString stringWithFormat:@"%@ (%lu)", uiCall.uiContact.name, (unsigned long)[uiCall getCount]];
        } else {
            self.nameLabel.text = uiCall.uiContact.name;
        }
        
        if ([uiCall.uiContact.avatar isEqual:[TLTwinmeAttributes DEFAULT_GROUP_AVATAR]]) {
            self.avatarView.backgroundColor = [UIColor colorWithHexString:Design.DEFAULT_COLOR alpha:1.0];
            self.avatarView.tintColor = [UIColor whiteColor];
        } else {
            self.avatarView.backgroundColor = [UIColor clearColor];
            self.avatarView.tintColor = [UIColor clearColor];
        }
        
        self.avatarView.image = uiCall.uiContact.avatar;
        
        if (uiCall.uiContact.isCertified) {
            self.certifiedRelationImageView.hidden = NO;
            self.nameLabelTrailingConstraint.constant = (Design.NAME_TRAILING * 2) + self.certifiedRelationImageViewHeightConstraint.constant + self.certifiedRelationImageViewLeadingConstraint.constant;
        }
    }
    
    if (self.callDescriptor.isVideo) {
        self.typeView.image = [UIImage imageNamed:@"HistoryVideoCall"];
    } else {
        self.typeView.image = [UIImage imageNamed:@"HistoryAudioCall"];
    }
    
    NSString *callDuration = @"";
    if (self.callDescriptor.isTerminated && self.callDescriptor.duration > 0) {
        NSDateComponentsFormatter *dateComponentsFormatter = [[NSDateComponentsFormatter alloc] init];
        dateComponentsFormatter.zeroFormattingBehavior = NSDateComponentsFormatterZeroFormattingBehaviorDropAll;
        dateComponentsFormatter.allowedUnits = NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitSecond;
        dateComponentsFormatter.unitsStyle = NSDateComponentsFormatterUnitsStyleAbbreviated;
        callDuration = [dateComponentsFormatter stringFromTimeInterval:self.callDescriptor.duration / 1000];
    }
    
    NSString *callType = @"";
    if (self.callDescriptor.isIncoming) {
        if([(NSObject *)uiCall.uiContact.contact class] != [TLCallReceiver class]){
            callType = TwinmeLocalizedString(@"calls_view_incoming_call", nil);
        } else {
            callType = TwinmeLocalizedString(@"premium_services_view_click_to_call_title", nil);
        }
    } else {
        callType = TwinmeLocalizedString(@"calls_view_outgoing_call", nil);
    }
    
    if (callDuration.length > 0) {
        self.typeLabel.text = [NSString stringWithFormat:@"%@ - %@", callType, callDuration];
    } else {
        self.typeLabel.text = callType;
    }
    
    if (!self.callDescriptor.isAccepted && self.callDescriptor.isIncoming) {
        self.typeLabel.text = TwinmeLocalizedString(@"calls_view_missed_call", nil);
        self.nameLabel.textColor = Design.DELETE_COLOR_RED;
    } else {
        self.nameLabel.textColor = Design.FONT_COLOR_DEFAULT;
    }
    
    NSString *formattedDate = [NSString formatCallDateInterval:self.callDescriptor.createdTimestamp / 1000];
    NSString *formattedTime = [NSString formatCallTimeInterval:self.callDescriptor.createdTimestamp / 1000];
    self.dateLabel.text = formattedDate;
    self.timeLabel.text = formattedTime;
    
    self.separatorView.hidden = hideSeparator;
    
    [self updateFont];
    [self updateColor];
}

- (void)updateFont {
    
    self.typeLabel.font = Design.FONT_MEDIUM28;
    self.nameLabel.font = Design.FONT_MEDIUM34;
    self.dateLabel.font = Design.FONT_MEDIUM26;
    self.timeLabel.font = Design.FONT_MEDIUM26;
}

- (void)updateColor {
    
    [self configureContainerWithBackgroundColor:Design.WHITE_COLOR];
    self.separatorView.backgroundColor = Design.SEPARATOR_COLOR_GREY;
    
    if (self.callDescriptor && !self.callDescriptor.isAccepted && self.callDescriptor.isIncoming) {
        self.nameLabel.textColor = Design.DELETE_COLOR_RED;
    } else {
        self.nameLabel.textColor = Design.FONT_COLOR_DEFAULT;
    }
}

@end
