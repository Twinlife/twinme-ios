/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Protocol: FullScreenMediaDelegate
//

@protocol FullScreenMediaDelegate <NSObject>

- (void)didTapContent;

@end

#import <TwinmeCommon/AbstractTwinmeViewController.h>

@class TLDescriptorId;

@interface FullScreenMediaViewController : AbstractTwinmeViewController

- (void)initWithItems:(NSMutableArray *)items descriptorId:(TLDescriptorId *)descriptorId
        conversationId:(NSUUID *)conversationId originator:(id<TLOriginator>)originator;

@end
