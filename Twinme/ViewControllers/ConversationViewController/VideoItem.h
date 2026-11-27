/*
 *  Copyright (c) 2018-2021 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/Item.h>

//
// Interface: VideoItem
//

@class TLVideoDescriptor;

@interface VideoItem : Item

@property TLVideoDescriptor *videoDescriptor;

- (instancetype)initWithVideoDescriptor:(TLVideoDescriptor *)videoDescriptor replyToDescriptor:(TLDescriptor *)replyToDescriptor;

@end
