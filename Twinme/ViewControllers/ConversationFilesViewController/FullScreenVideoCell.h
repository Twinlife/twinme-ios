/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: FullScreenVideoCell
//

@class Item;
@class UIPreviewMedia;
@class AudioSessionManager;

@protocol FullScreenMediaDelegate;

@interface FullScreenVideoCell : UICollectionViewCell

@property (weak, nullable, nonatomic) id<FullScreenMediaDelegate> fullScreenMediaDelegate;

- (void)bindWithItem:(nonnull Item *)item;

- (void)reloadAnnotations;

- (void)bindWithPreviewMedia:(nonnull UIPreviewMedia *)previewMedia;

- (void)updateAnnotationsVisibility:(BOOL)hidden;

- (void)playVideoWithAudioSession:(nonnull AudioSessionManager *)audioSession isMuted:(BOOL)isMuted;

- (void)stopVideo;

- (void)muteVideo;

- (BOOL)isVideoFormatSupported;

- (BOOL)isPlayerControlVisible;

@end
