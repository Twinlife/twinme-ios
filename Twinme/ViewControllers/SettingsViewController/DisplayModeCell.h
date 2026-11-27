/*
 *  Copyright (c) 2022-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Protocol: DisplayModeDelegate
//

#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/AbstractTableViewCell.h>

@protocol DisplayModeDelegate <NSObject>

- (void)didSelectMode:(DisplayMode)displayMode;

@end

//
// Interface: DisplayModeCell
//

@interface DisplayModeCell : AbstractTableViewCell

@property (nonatomic, weak) id<DisplayModeDelegate>delegate;

- (void)bind:(DisplayMode)displayMode defaultColor:(UIColor *)defaultColor;

@end
