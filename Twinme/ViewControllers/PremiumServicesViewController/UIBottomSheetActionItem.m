/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "UIBottomSheetActionItem.h"

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/UIColor+Hex.h>

#import <Utils/NSString+Utils.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

#undef LOG_TAG
#define LOG_TAG @"UIBottomSheetActionItem"

@implementation UIBottomSheetActionItem

- (nonnull instancetype)initWithType:(BottomSheetActionItemType)type {
    DDLogVerbose(@"%@ initWithType: %ld", LOG_TAG, (long)type);

    self = [super init];
    if (self) {
        _type = type;
        [self initInfo];
    }
    return self;
}

- (void)initInfo {
    DDLogVerbose(@"%@ initInfo", LOG_TAG);
    
    switch (self.type) {
        case BottomSheetActionItemTypeStore:
            _icon = [UIImage imageNamed:@"Logo"];
            _iconColor = [UIColor whiteColor];
            _backgroundColor = [UIColor colorWithHexString:Design.DEFAULT_COLOR alpha:1.0];
            _fontColor = [UIColor whiteColor];
            _title = TwinmeLocalizedString(@"application_premium_feature_title", nil);
            break;

        case BottomSheetActionItemTypePremium:
            _icon = [UIImage imageNamed:@"PremiumServicesIcon"];
            _iconColor = Design.BLACK_COLOR;
            _backgroundColor = Design.REPLY_BACKGROUND_COLOR;
            _fontColor = Design.FONT_COLOR_DEFAULT;
            _title = TwinmeLocalizedString(@"help_view_additional_features", nil);
            break;
    }
}

@end
