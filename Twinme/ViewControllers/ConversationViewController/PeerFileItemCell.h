/*
 *  Copyright (c) 2018 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/ItemCell.h>

//
// Interface: PeerFileItemCell
//

@protocol FileActionDelegate;

@interface PeerFileItemCell  : ItemCell

@property (weak, nonatomic) id<FileActionDelegate> fileActionDelegate;

@end
