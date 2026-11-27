/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Interface: DiagnosticCell
//

@class UIDiagnosticItem;

@interface DiagnosticCell : AbstractTableViewCell

- (void)bind:(nonnull UIDiagnosticItem *)diagnosticItem;

@end
