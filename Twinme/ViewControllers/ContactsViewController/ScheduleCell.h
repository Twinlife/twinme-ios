/*
 *  Copyright (c) 2024-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */


#import <TwinmeCommon/AbstractTableViewCell.h>

typedef enum {
    ScheduleTypeStart,
    ScheduleTypeEnd
} ScheduleType;

//
// Protocol: ScheduleDelegate
//

@protocol ScheduleDelegate <NSObject>

- (void)scheduleDate:(ScheduleType)scheduleType;

- (void)scheduleTime:(ScheduleType)scheduleType;

@end

@class TLDate;
@class TLTime;

//
// Interface: ScheduleCell
//

@interface ScheduleCell : AbstractTableViewCell

@property (weak, nonatomic) id<ScheduleDelegate> scheduleDelegate;

- (void)bind:(ScheduleType)scheduleType date:(TLDate *)date time:(TLTime *)time isRecurrent:(BOOL)isRecurrent;

- (void)resetMargins;

@end
