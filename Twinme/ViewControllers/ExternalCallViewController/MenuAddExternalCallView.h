/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractMenuView.h>

//
// Protocol: MenuAddExternalCallViewDelegate
//

@class MenuAddExternalCallView;

@protocol MenuAddExternalCallViewDelegate <NSObject>

- (void)cancelMenuAddExternalCallView:(MenuAddExternalCallView *)menuAddExternalCallView;

- (void)menuAddExternalCallDidSelectClickToCall:(MenuAddExternalCallView *)menuAddExternalCallView;

- (void)menuAddExternalCallDidSelectTransfer:(MenuAddExternalCallView *)menuAddExternalCallView;

@end

//
// Interface: MenuAddExternalCallView
//

@interface MenuAddExternalCallView : AbstractMenuView

@property (weak, nonatomic) id<MenuAddExternalCallViewDelegate> menuAddExternalCallViewDelegate;

@end
