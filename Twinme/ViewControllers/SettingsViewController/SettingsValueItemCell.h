/*
 *  Copyright (c) 2021-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: SettingsValueItemCell
//

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface SettingsValueItemCell : AbstractTableViewCell

@property (nonatomic) BOOL forceDarkMode;

- (void)bindWithTitle:(nonnull NSString *)title value:(nonnull NSString *)value hiddenAccessory:(BOOL)hiddenAccessory;

- (void)bindWithTitle:(nullable NSString *)title value:(nonnull NSString *)value icon:(nullable UIImage *)icon backgroundColor:(nonnull UIColor *)backgroundColor;

- (void)resetMargins;

@end
