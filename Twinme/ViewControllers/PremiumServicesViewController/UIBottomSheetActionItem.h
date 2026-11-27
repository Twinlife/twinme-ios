/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: UIBottomSheetActionItem
//

typedef NS_ENUM(NSInteger, BottomSheetActionItemType) {
    BottomSheetActionItemTypeStore,
    BottomSheetActionItemTypePremium
};

@interface UIBottomSheetActionItem : NSObject

@property (nonatomic, readonly) BottomSheetActionItemType type;
@property (nonatomic, readonly, nonnull) NSString *title;
@property (nonatomic, readonly, nonnull) UIColor *iconColor;
@property (nonatomic, readonly, nonnull) UIImage *icon;
@property (nonatomic, readonly, nonnull) UIColor *backgroundColor;
@property (nonatomic, readonly, nonnull) UIColor *fontColor;

- (nonnull instancetype)initWithType:(BottomSheetActionItemType)type;

@end
