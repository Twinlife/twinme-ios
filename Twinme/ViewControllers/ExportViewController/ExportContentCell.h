/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

@class UIExport;

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Interface: ExportContentCell
//

@interface ExportContentCell : AbstractTableViewCell

- (void)bindWithExport:(UIExport *)uiExport;

@end
