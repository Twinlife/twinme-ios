/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: AddInvitationCodeCell
//

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface AddInvitationCodeCell : AbstractTableViewCell

- (void)bindWithTitle:(nonnull NSString *)title subTitle:(nonnull NSString *)subTitle;

@end
