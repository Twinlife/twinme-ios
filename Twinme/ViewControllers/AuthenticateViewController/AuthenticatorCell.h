/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

@class TLAuthenticator;

@interface AuthenticatorCell : AbstractTableViewCell

- (void)bindWithAuthenticator:(nonnull TLAuthenticator *)authenticator;

@end
