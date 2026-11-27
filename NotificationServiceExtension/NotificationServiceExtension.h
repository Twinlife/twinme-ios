/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Christian Jacquemot (Christian.Jacquemot@twinlife-systems.com)
 *   Stephane Carrez (Stephane.Carrez@twin.life)
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <UserNotifications/UserNotifications.h>

@interface NotificationServiceExtension : UNNotificationServiceExtension

/// Answer the system notification with an empty content so that iOS drops it, and leave the notification queues.
- (void)sendDefaultNotification;

@end
