/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Interface: FAQCell
//

@class UIFAQArticle;

@interface FAQCell : AbstractTableViewCell

- (void)bindWithArticle:(UIFAQArticle *)uiFAQArticle hideSeparator:(BOOL)hideSeparator;

@end
