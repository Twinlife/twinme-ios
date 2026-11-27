/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>
#import <TwinmeCommon/Item.h>
#import "InfoDateItem.h"

#import <TwinmeCommon/ConversationViewController.h>

//
// Interface: InfoIconItemCell
//

@interface InfoIconItemCell : AbstractTableViewCell

- (void)bindWithItem:(Item *)item infoItemType:(InfoItemType)infoItemType;

@end
