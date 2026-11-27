/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Protocol: SubscriptionHeaderCellDelegate
//

@protocol SubscriptionHeaderCellDelegate <NSObject>

- (void)subscriptionHeaderCellDidTapInfoView;

@end

//
// Interface: SubscriptionHeaderCell
//

@interface SubscriptionHeaderCell : AbstractTableViewCell

@property (nonatomic, weak, nullable) id<SubscriptionHeaderCellDelegate> delegate;

- (void)bindWithTitle:(nonnull NSString *)title subTitle:(nullable NSString *)subTitle;

@end
