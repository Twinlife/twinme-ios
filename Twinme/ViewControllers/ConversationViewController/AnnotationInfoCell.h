/*
 *  Copyright (c) 2024-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: AnnotationInfoViewCell
//

@class UIAnnotation;

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface AnnotationInfoCell : AbstractTableViewCell

- (void)bindWithAnnotation:(UIAnnotation *)uiAnnotation hideSeparator:(BOOL)hideSeparator backgroundColor:(UIColor *)backgroundColor nameColor:(UIColor *)nameColor;

@end
