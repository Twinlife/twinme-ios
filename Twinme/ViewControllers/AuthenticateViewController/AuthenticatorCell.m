/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <TwinmeCommon/Design.h>

#import "AuthenticatorCell.h"
#import "UIAuthenticator.h"
#import <Twinme/TLAuthenticator.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

//
// Interface: AuthenticatorCell
//

@interface AuthenticatorCell ()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *avatarViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *avatarViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *avatarView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *placeholderImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *placeholderImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *nameLabel;

@end

#undef LOG_TAG
#define LOG_TAG @"AuthenticatorCell"

//
// Implementation: AuthenticatorCell
//

@implementation AuthenticatorCell

- (void)awakeFromNib {
    DDLogVerbose(@"%@ awakeFromNib", LOG_TAG);

    [super awakeFromNib];

    self.avatarViewHeightConstraint.constant = Design.AVATAR_HEIGHT;
    self.avatarViewLeadingConstraint.constant = Design.AVATAR_LEADING;
    self.avatarView.layer.cornerRadius = self.avatarViewHeightConstraint.constant * 0.5;
    self.avatarView.layer.masksToBounds = YES;
    
    self.placeholderImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.placeholderImageView.tintColor = Design.BLACK_COLOR;
    self.placeholderImageView.image = [self.placeholderImageView.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    self.placeholderImageView.hidden = YES;

    self.nameLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.nameLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.nameLabel.font = Design.FONT_REGULAR32;
    self.nameLabel.textColor = Design.FONT_COLOR_DEFAULT;
}

- (void)prepareForReuse {
    DDLogVerbose(@"%@ prepareForReuse", LOG_TAG);

    [super prepareForReuse];
    
    self.avatarView.image = nil;
    self.separatorView.hidden = NO;
}

- (void)bindWithAuthenticator:(nonnull UIAuthenticator *)authenticator hideSeparator:(BOOL)hideSeparator {
    DDLogVerbose(@"%@ bindWithAuthenticator: %@", LOG_TAG, authenticator);
    
    if (authenticator.avatar) {
        self.avatarView.image = authenticator.avatar;
        [self.avatarView setBackgroundColor:[UIColor clearColor]];
        self.placeholderImageView.hidden = YES;
    } else {
        self.avatarView.image = nil;
        [self.avatarView setBackgroundColor:Design.ADD_CONTAINER_BACKGROUND_COLOR];
        self.placeholderImageView.hidden = NO;
    }
    self.nameLabel.text = authenticator.name;
        
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setDateFormat:@"yyyy/MM/dd HH:mm"];
    
    NSMutableAttributedString *attributedString = [[NSMutableAttributedString alloc] initWithString:@""];
    NSDictionary *nameAttributes = @{NSFontAttributeName: Design.FONT_MEDIUM38, NSForegroundColorAttributeName: Design.FONT_COLOR_DEFAULT};
    [attributedString appendAttributedString:[[NSAttributedString alloc] initWithString:authenticator.name attributes:nameAttributes]];
    [attributedString appendAttributedString:[[NSMutableAttributedString alloc] initWithString:@"\n"]];
    NSDate *creationDate = [NSDate dateWithTimeIntervalSince1970:authenticator.authenticator.creationDate / 1000];
    NSDictionary *dateAttributes = @{NSFontAttributeName: Design.FONT_MEDIUM32,  NSForegroundColorAttributeName: Design.FONT_COLOR_GREY};
    [attributedString appendAttributedString:[[NSAttributedString alloc] initWithString:[dateFormatter stringFromDate:creationDate] attributes:dateAttributes]];
    
    self.nameLabel.attributedText = attributedString;
    
    self.separatorView.hidden = hideSeparator;
}

@end
