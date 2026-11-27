/*
 *  Copyright (c) 2019-2021 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: MenuItemView
//

#import "RoundedShadowView.h"
#import <TwinmeCommon/Item.h>

typedef enum {
    MenuTypeText,
    MenuTypeImage,
    MenuTypeAudio,
    MenuTypeVideo,
    MenuTypeMedias,
    MenuTypeFile,
    MenuTypePoll,
    MenuTypeInvitation,
    MenuTypeLocation,
    MenuTypeCall,
    MenuTypeClear
} MenuType;

typedef enum {
    ActionTypeCopy,
    ActionTypeEdit,
    ActionTypeInfo,
    ActionTypeDelete,
    ActionTypeForward,
    ActionTypeReply,
    ActionTypeSave,
    ActionTypeShare,
    ActionTypeSelectMore
} ActionType;

#import <TwinmeCommon/ConversationViewController.h>

@interface MenuItemView : UIView

@property (weak, nonatomic) id<MenuItemDelegate> menuItemDelegate;

- (void)openMenu:(Item *)item menuType:(MenuType)menuType displayAvatar:(BOOL)displayAvatar;

- (void)setEditMessage:(BOOL)edit;

@end
