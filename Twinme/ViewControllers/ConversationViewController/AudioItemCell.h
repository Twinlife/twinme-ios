/*
 *  Copyright (c) 2017 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Chedi Baccari (Chedi.Baccari@twinlife-systems.com)
 *   Christian Jacquemot (Christian.Jacquemot@twinlife-systems.com)
 */

#import <TwinmeCommon/ItemCell.h>

//
// Interface: AudioItemCell
//

@protocol AudioActionDelegate;

@interface AudioItemCell : ItemCell

@property (weak, nonatomic) id<AudioActionDelegate> audioActionDelegate;

- (void)playAutomatically;

- (void)resetAudioTrack;

@end
