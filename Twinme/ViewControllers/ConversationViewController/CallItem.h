/*
 *  Copyright (c) 2020-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/Item.h>

//
// Interface: CallItem
//

@class TLCallDescriptor;

@interface CallItem : Item

@property TLCallDescriptor *callDescriptor;

- (instancetype)initWithCallDescriptor:(TLCallDescriptor *)callDescriptor;

- (NSString *)getInformation:(NSString *)contactName;

- (BOOL)showTerminateReason;

@end
