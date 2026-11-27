/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/ItemCell.h>

//
// Interface: LocationItemCell
//

@protocol LocationActionDelegate;

@interface LocationCoordinateItemCell : ItemCell

@property (weak, nonatomic) id<LocationActionDelegate> locationActionDelegate;

@end
