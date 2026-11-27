/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: TemplateExternalCallCell
//

#import <TwinmeCommon/AbstractTableViewCell.h>

@class UITemplateExternalCall;

@interface TemplateExternalCallCell : AbstractTableViewCell

- (void)bindWithTemplate:(UITemplateExternalCall *)uiTemplateExternalCall;

@end
