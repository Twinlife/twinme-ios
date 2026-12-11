/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Interface: FullScreenImageCell
//

@class Item;
@class UIPreviewMedia;
@protocol FullScreenMediaDelegate;

@interface FullScreenImageCell : UICollectionViewCell

@property (weak, nullable, nonatomic) id<FullScreenMediaDelegate> fullScreenMediaDelegate;

- (void)bindWithItem:(nonnull Item *)item;

- (void)reloadAnnotations;

- (void)bindWithPreviewMedia:(nonnull UIPreviewMedia *)previewMedia;

- (void)updateAnnotationsVisibility:(BOOL)hidden;

- (void)resetZoom;

@end
