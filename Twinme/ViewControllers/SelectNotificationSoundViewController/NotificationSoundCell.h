/*
 *  Copyright (c) 2018-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Interface: NotificationSoundCell
//

@interface NotificationSoundCell : AbstractTableViewCell

- (void)bindWithName:(NSString *)name;

@property (nonatomic) BOOL checked;

@end
