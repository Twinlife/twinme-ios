/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

@class UIAuthenticator;

//
// Interface: AuthenticatorCell
//

@interface AuthenticatorCell : AbstractTableViewCell

- (void)bindWithAuthenticator:(nonnull UIAuthenticator *)authenticator hideSeparator:(BOOL)hideSeparator;

@end
