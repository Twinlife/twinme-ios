/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinlife/TLAccountService.h>

#import "UISubscriptionInfoItem.h"

#import <TwinmeCommon/Design.h>
#import <Utils/NSString+Utils.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

#undef LOG_TAG
#define LOG_TAG @"UISubscriptionInfoItem"

@implementation UISubscriptionInfoItem

- (nonnull instancetype)initWithType:(SubscriptionInfoItemType)type value:(int64_t)value {
    DDLogVerbose(@"%@ initWithType: %ld value: %lld", LOG_TAG, (long)type, value);

    self = [super init];
    if (self) {
        _type = type;
        [self initInfo:value];
    }
    return self;
}

- (void)initInfo:(int64_t)value {
    DDLogVerbose(@"%@ initInfo", LOG_TAG);
    
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setDateFormat:@"yyyy/MM/dd"];
    
    switch (self.type) {
        case SubscriptionInfoItemTypeSubscriptionDate:
            _icon = [UIImage imageNamed:@"ScheduleIcon"];
            _iconColor = Design.BLACK_COLOR;
            _title = TwinmeLocalizedString(@"subscription_view_date_subscription", nil);
            _value = [dateFormatter stringFromDate:[NSDate dateWithTimeIntervalSince1970:value]];
            break;
            
        case SubscriptionInfoItemTypeExpirationDate:
            _icon = [UIImage imageNamed:@"ScheduleIcon"];
            _iconColor = Design.DELETE_COLOR_RED;
            _title = TwinmeLocalizedString(@"subscription_view_date_expiration", nil);
            _value = [dateFormatter stringFromDate:[NSDate dateWithTimeIntervalSince1970:value]];
            break;
            
        case SubscriptionInfoItemTypeAutomaticRenewal:
            _icon = [UIImage imageNamed:@"CallResumeIcon"];
            _iconColor = Design.BLACK_COLOR;
            _title = TwinmeLocalizedString(@"subscription_view_renewal", nil);
            _value = nil;
            break;
            
        case SubscriptionInfoItemTypeSubscriptionOrigin:
            _icon = [UIImage imageNamed:@"BlogIcon"];
            _iconColor = Design.BLACK_COLOR;
            _title = TwinmeLocalizedString(@"subscription_view_origin", nil);
            
            if (value == TLMerchantIdentificationTypeExternal) {
                _value = TwinmeLocalizedString(@"subscription_view_origin_extern", nil);;
            } else if (value == TLMerchantIdentificationTypeApple) {
                _value = TwinmeLocalizedString(@"subscription_view_origin_apple", nil);
            }  else if (value == TLMerchantIdentificationTypeKreds) {
                _value = TwinmeLocalizedStringFromTable(@"kreds_title", @"LocalizableKreds", nil);
            } else {
                _value = @"";
            }
            
            break;
            
        case SubscriptionInfoItemTypeStoreWarning:
            _title = [NSString stringWithFormat:@"%@\n\n%@", TwinmeLocalizedString(@"subscription_view_origin_warning_part_1", nil), TwinmeLocalizedString(@"subscription_view_origin_warning_part_2", nil)];
            break;
    }
}

@end
