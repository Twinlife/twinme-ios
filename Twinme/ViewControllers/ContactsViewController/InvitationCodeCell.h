/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: InvitationCodeCell
//

@class UIInvitationCode;

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface InvitationCodeCell : AbstractTableViewCell

- (void)bindWithInvitation:(nonnull UIInvitationCode *)invitationCode;

@end
