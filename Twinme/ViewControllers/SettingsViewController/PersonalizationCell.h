/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: PersonalizationCell
//

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface PersonalizationCell : AbstractTableViewCell

- (void)bindWithTitle:(NSString *)title checked:(BOOL)checked defaultColor:(UIColor *)defaultColor;

@end
