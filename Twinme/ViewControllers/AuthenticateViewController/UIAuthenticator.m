/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinme/TLAuthenticator.h>

#import "UIAuthenticator.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

#undef LOG_TAG
#define LOG_TAG @"UIAuthenticator"

//
// Implementation: UIAuthenticator
//

@implementation UIAuthenticator

- (nonnull instancetype)initWithAuthenticator:(nonnull TLAuthenticator *)authenticator {
    DDLogVerbose(@"%@ initWithAuthenticator: %@", LOG_TAG, authenticator);

    self = [super init];
    if (self) {
        _authenticator = authenticator;
        _name = authenticator.name;
    }
    return self;
}

- (void)updateAvatar:(nonnull UIImage *)avatar {
    DDLogVerbose(@"%@ updateAvatar: %@", LOG_TAG, avatar);
    
    self.avatar = avatar;
}

@end
