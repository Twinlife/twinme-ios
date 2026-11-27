/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/ItemCell.h>

//
// Interface: MediasItemCell
//

@protocol ImageActionDelegate;
@protocol VideoActionDelegate;

@interface MediasItemCell : ItemCell

@property (weak, nonatomic) id<ImageActionDelegate> imageActionDelegate;
@property (weak, nonatomic) id<VideoActionDelegate> videoActionDelegate;

@end
