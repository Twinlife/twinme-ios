/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Interface: SubscriptionInfoCell
//

@class UISubscriptionInfoItem;

@interface SubscriptionInfoCell : AbstractTableViewCell

- (void)bindWithItem:(nonnull UISubscriptionInfoItem *)item hideSeparator:(BOOL)hideSeparator;

@end
