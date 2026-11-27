/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Interface: DefaultProfileCell
//

@protocol DefaultProfileDelegate;

@interface DefaultProfileCell : AbstractTableViewCell

- (void)bindWithName:(NSString *)name avatar:(UIImage *)avatar;

@end
