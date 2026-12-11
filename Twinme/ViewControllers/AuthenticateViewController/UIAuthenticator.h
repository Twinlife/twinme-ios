/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <UIKit/UIKit.h>

@class TLAuthenticator;

//
// Interface: UIAuthenticator
//

@interface UIAuthenticator : NSObject

@property (nonatomic, readonly, nonnull) TLAuthenticator *authenticator;
@property (nonatomic, readonly, nonnull) NSString *name;
@property (nonatomic, nullable) UIImage *avatar;

- (nonnull instancetype)initWithAuthenticator:(nonnull TLAuthenticator *)authenticator;

- (void)updateAvatar:(nonnull UIImage *)avatar;

@end
