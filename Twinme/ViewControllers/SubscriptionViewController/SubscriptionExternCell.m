/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "SubscriptionExternCell.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

@interface SubscriptionExternCell ()

@property (weak, nonatomic) IBOutlet UIImageView *externImageView;

@end

#undef LOG_TAG
#define LOG_TAG @"SubscriptionExternCell"

@implementation SubscriptionExternCell

- (void)awakeFromNib {
    DDLogVerbose(@"%@ awakeFromNib", LOG_TAG);

    [super awakeFromNib];

    self.externImageView.clipsToBounds = YES;
}

- (void)prepareForReuse {
    DDLogVerbose(@"%@ prepareForReuse", LOG_TAG);

    [super prepareForReuse];

    self.externImageView.image = nil;
}

- (void)bindWithImage:(nullable UIImage *)image {
    DDLogVerbose(@"%@ bindWithImage: %@", LOG_TAG, image);

    self.externImageView.image = image;
}

@end
