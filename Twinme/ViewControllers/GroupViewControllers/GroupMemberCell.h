/*
 *  Copyright (c) 2018-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: GroupMemberCell
//

@class UIContact;
@class UIInvitation;

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface GroupMemberCell : AbstractTableViewCell

- (void)bindWithContact:(UIContact *)uiContact invitation:(UIInvitation *)invitation hideSeparator:(BOOL)hideSeparator;

@property (nonatomic) BOOL checked;

@end
