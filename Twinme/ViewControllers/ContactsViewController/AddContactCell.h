/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: AddContactCell
//

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface AddContactCell : AbstractTableViewCell

- (void)bindWithTitle:(NSString *)title subTitle:(NSString *)subTitle  icon:(UIImage *)icon;

@end
