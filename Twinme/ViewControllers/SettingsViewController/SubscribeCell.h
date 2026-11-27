/*
 *  Copyright (c) 2022-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: SubscribeCell
//

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface SubscribeCell : AbstractTableViewCell

- (void)bind:(BOOL)subscribeEnable hideSeparator:(BOOL)hideSeparator;

@end
