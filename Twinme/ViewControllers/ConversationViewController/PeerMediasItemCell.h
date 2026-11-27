/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/ItemCell.h>

//
// Interface: PeerMediasItemCell
//

@protocol ImageActionDelegate;
@protocol VideoActionDelegate;

@interface PeerMediasItemCell : ItemCell

@property (weak, nonatomic) id<ImageActionDelegate> imageActionDelegate;
@property (weak, nonatomic) id<VideoActionDelegate> videoActionDelegate;

@end
