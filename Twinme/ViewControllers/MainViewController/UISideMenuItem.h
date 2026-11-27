/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

typedef NS_ENUM(NSInteger, SideMenuItemType) {
    SideMenuItemTypeAppearance,
    SideMenuItemTypeMessages,
    SideMenuItemTypeSoundsEffects,
    SideMenuItemTypeNotifications,
    SideMenuItemTypePrivacy,
    SideMenuItemTypeAdvanced,
    SideMenuItemTypeSubscription,
    SideMenuItemTypeHelp,
    SideMenuItemTypeAccount,
    SideMenuItemTypeDiagnostics,
    SideMenuItemTypeAbout,
    SideMenuItemTypePremium
};

//
// Interface: UISideMenuItem
//

@interface UISideMenuItem : NSObject

@property (nonatomic) SideMenuItemType sideMenuItemType;
@property (nonatomic, nonnull, readonly) NSString *title;
@property (nonatomic, nonnull, readonly) UIImage *image;

- (nonnull instancetype)initWithType:(SideMenuItemType)sideMenuItemType;

@end
