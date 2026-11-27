/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: AddExternalCallCell
//

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface AddExternalCallCell : AbstractTableViewCell

- (void)bindWithTitle:(NSString *)title subTitle:(NSString *)subTitle;

- (void)updateColor;

@end
