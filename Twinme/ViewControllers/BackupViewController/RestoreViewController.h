/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <TwinmeCommon/AbstractTwinmeViewController.h>

//
// Interface: RestoreViewController
//

@protocol RestoreViewControllerDelegate <NSObject>

- (void)restoreViewControllerDidRequestBackup;

@end

@interface RestoreViewController : AbstractTwinmeViewController

@property (nonatomic, weak, nullable) id<RestoreViewControllerDelegate> delegate;

- (void)initWithFileURL:(nonnull NSURL *)filePath verifyMode:(BOOL)verifyMode pickFileInApp:(BOOL)pickFileInApp;

@end
