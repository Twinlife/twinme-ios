/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: UISubscriptionInfoItem
//

typedef NS_ENUM(NSInteger, SubscriptionInfoItemType) {
    SubscriptionInfoItemTypeSubscriptionOrigin,
    SubscriptionInfoItemTypeSubscriptionDate,
    SubscriptionInfoItemTypeExpirationDate,
    SubscriptionInfoItemTypeAutomaticRenewal,
    SubscriptionInfoItemTypeStoreWarning
};

@interface UISubscriptionInfoItem : NSObject

@property (nonatomic, readonly) SubscriptionInfoItemType type;
@property (nonatomic, readonly, nonnull) NSString *title;
@property (nonatomic, readonly, nullable) NSString *value;
@property (nonatomic, readonly, nullable) UIColor *iconColor;
@property (nonatomic, readonly, nullable) UIImage *icon;

- (nonnull instancetype)initWithType:(SubscriptionInfoItemType)type value:(int64_t)value;

@end
