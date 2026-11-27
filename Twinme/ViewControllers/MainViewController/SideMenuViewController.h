/*
 *  Copyright (c) 2020-2024 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTwinmeViewController.h>

@class UIProfile;

//
// Interface: SideMenuViewController
//

@interface SideMenuViewController : AbstractTwinmeViewController

- (void)updateUIProfiles:(NSArray<UIProfile *> *)uiProfiles;

- (void)setProfile:(UIProfile *)profile;

- (void)reloadMenu;

- (void)openSideMenu;

- (void)closeSideMenu;

- (void)refreshTable;

@end
