/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Interface: ConnexionStatusCell
//

@class UIAppInfo;

@interface ConnexionStatusCell : AbstractTableViewCell

- (void)bind:(UIAppInfo *)uiAppInfo proxy:(NSString *)proxy;

@end
