/*
 *  Copyright (c) 2018-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: SettingsItemCell
//

@protocol SettingsActionDelegate;

#import <TwinmeCommon/AbstractTableViewCell.h>

@interface SettingsItemCell : AbstractTableViewCell

@property (weak, nonatomic) id<SettingsActionDelegate> settingsActionDelegate;
@property (nonatomic) BOOL forceDarkMode;

- (void)bindWithTitle:(NSString *)title subTitle:(NSString *)subTitle icon:(UIImage *)icon stateSwitch:(BOOL)switchState tagSwitch:(int)tagSwitch hiddenSwitch:(BOOL)hiddenSwitch disableSwitch:(BOOL)disableSwitch backgroundColor:(UIColor *)backgroundColor hiddenSeparator:(BOOL)hiddenSeparator;

- (void)resetMargins;

- (void)updateMargins:(CGFloat)value;

@end
