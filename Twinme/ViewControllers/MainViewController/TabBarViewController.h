/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

typedef enum {
    TabBarTypeSpaces,
    TabBarTypeRecents,
    TabBarTypeContacts,
    TabBarTypeConversations,
    TabBarTypeNotifications
} TabBarType;

//
// Interface: TabBarViewController
//

@interface TabBarViewController : UITabBarController

- (void)updateNotifications:(BOOL)hasPendingNotifications;

- (void)updateColor;

- (void)updateSpace;

- (void)setCurrentSpace;

@end
