/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTwinmeViewController.h>

//
// Interface: InfoMediaViewController
//

@class Item;

@interface InfoMediaViewController : AbstractTwinmeViewController

@property (weak, nonatomic) Item *item;

- (void)initWithContact:(nonnull id<TLOriginator>)contact item:(nonnull Item *)item;

@end
