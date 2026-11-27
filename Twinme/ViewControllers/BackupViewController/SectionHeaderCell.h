/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: SectionHeaderCell
//

@interface SectionHeaderCell : UITableViewCell

- (void)bindWithTitle:(nonnull NSString *)title backgroundColor:(nonnull UIColor *)backgroundColor uppercaseString:(BOOL)uppercaseString;

@end
