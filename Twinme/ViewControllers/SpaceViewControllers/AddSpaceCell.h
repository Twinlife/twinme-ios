/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: AddSpaceCell
//

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface AddSpaceCell : AbstractTableViewCell

- (void)bindWithTitle:(NSString *)title subTitle:(NSString *)subTitle  icon:(UIImage *)icon;

@end
