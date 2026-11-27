/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: BackupCell
//

#import <TwinmeCommon/AbstractTableViewCell.h>

@class UIBackupInfo;

@interface BackupCell : AbstractTableViewCell

- (void)bindWithBackupInfo:(nonnull UIBackupInfo *)backupInfo;

@end
