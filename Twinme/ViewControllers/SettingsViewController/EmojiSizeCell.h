/*
 *  Copyright (c) 2022-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTableViewCell.h>

//
// Interface: EmojiSizeCell
//

@interface EmojiSizeCell : AbstractTableViewCell

- (void)bindWithTitle:(NSString *)title emojiSize:(int)emojiSize checked:(BOOL)checked;

@end
