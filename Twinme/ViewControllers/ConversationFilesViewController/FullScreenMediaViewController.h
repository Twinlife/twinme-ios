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

@class TLDescriptorId;

@protocol FullScreenMediaDelegate <NSObject>

- (void)didTapContent;

- (void)didTapAnnotationWithDescriptorId:(nonnull TLDescriptorId *)descriptorId;

@end

#import <TwinmeCommon/AbstractTwinmeViewController.h>

@interface FullScreenMediaViewController : AbstractTwinmeViewController

- (void)initWithItems:(nonnull NSMutableArray *)items descriptorId:(TLDescriptorId *)descriptorId
        conversationId:(NSUUID *)conversationId originator:(id<TLOriginator>)originator;

@end
