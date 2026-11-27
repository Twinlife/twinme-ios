/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Interface: ProxyCell
//

@interface ProxyCell : AbstractTableViewCell

- (void)bindWithProxy:(NSString *)proxy showError:(BOOL)showError hideSeparator:(BOOL)hideSeparator;

@end
