/*
 *  Copyright (c) 2019-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

@class UICall;

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Interface: CallCell
//

@interface CallCell : AbstractTableViewCell

- (void)bindWithCall:(UICall *)uiCall hideSeparator:(BOOL)hideSeparator;

- (void)updateColor;

@end
