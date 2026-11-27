/*
 *  Copyright (c) 2019-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>
#import <TwinmeCommon/Item.h>
#import <TwinmeCommon/ConversationViewController.h>

//
// Interface: InfoFileItemCell
//

@interface InfoFileItemCell : AbstractTableViewCell

- (void)bindWithItem:(Item *)item originator:(id<TLOriginator>)originator;

@end
