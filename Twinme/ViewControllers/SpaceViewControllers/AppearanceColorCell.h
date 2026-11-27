/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: AppearanceColorCell
//

#import <TwinmeCommon/AbstractTableViewCell.h>

@class UICustomColor;

@interface AppearanceColorCell : AbstractTableViewCell

- (void)bindWithColor:(UIColor *)color nameColor:(NSString *)nameColor image:(UIImage *)image;

@end
