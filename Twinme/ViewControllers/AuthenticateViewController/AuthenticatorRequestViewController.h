/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTwinmeViewController.h>

@class TLImageId;

//
// Interface: AuthenticatorRequestViewController
//

@interface AuthenticatorRequestViewController : AbstractTwinmeViewController

- (void)initWithAuthRequest:(nonnull NSString *)requestId isBindRequest:(BOOL)isBindRequest
               serviceName:(nonnull NSString *)serviceName avatarId:(nullable TLImageId *)avatarId
                  deadline:(int64_t)deadline;

@end
