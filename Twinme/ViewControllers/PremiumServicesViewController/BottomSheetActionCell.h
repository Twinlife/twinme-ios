/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

@class UIBottomSheetActionItem;

@protocol BottomSheetActionDelegate <NSObject>

- (void)didTapAction:(nonnull UIBottomSheetActionItem *)item;

@end

//
// Interface: BottomSheetActionCell
//

@interface BottomSheetActionCell : UITableViewCell

@property (weak, nonatomic) id<BottomSheetActionDelegate> bottomSheetActionDelegate;

- (void)bindWithItem:(nonnull UIBottomSheetActionItem *)item;

@end
