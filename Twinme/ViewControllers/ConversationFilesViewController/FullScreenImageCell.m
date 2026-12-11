/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#include <math.h>

#import <mach/mach.h>
#import <mach/mach_host.h>

#import <CocoaLumberjack.h>

#import "FullScreenImageCell.h"
#import "FullScreenMediaViewController.h"

#import <Twinlife/TLConversationService.h>

#import <TwinmeCommon/Item.h>
#import <TwinmeCommon/ItemCell.h>
#import <TwinmeCommon/AnnotationCell.h>
#import <TwinmeCommon/AnnotationCountCell.h>
#import "ImageItem.h"
#import "PeerImageItem.h"
#import "UIPreviewMedia.h"
#import <TwinmeCommon/Design.h>

#import "UIImage+Animated.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif
#undef LOG_TAG
#define LOG_TAG @"FullScreenImageCell"

static NSString *ANNOTATION_CELL_IDENTIFIER = @"AnnotationCellIdentifier";
static NSString *ANNOTATION_COUNT_CELL_IDENTIFIER = @"AnnotationCountCellIdentifier";

//
// Interface: FullScreenImageCell ()
//

@interface FullScreenImageCell () <UIScrollViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, AnnotationActionDelegate>

@property (weak, nonatomic) IBOutlet UIScrollView *scrollView;
@property (weak, nonatomic) IBOutlet UIImageView *imageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *annotationCollectionViewBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *annotationCollectionViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *annotationCollectionViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *annotationCollectionViewWidthConstraint;
@property (weak, nonatomic) IBOutlet UICollectionView *annotationCollectionView;

@property (nonatomic, nullable) Item *item;
@property (nonatomic) BOOL annotationsHidden;

@property (weak, nonatomic) TLImageDescriptor *imageDescriptor;

@property int scale;

@end

//
// Implementation: FullScreenImageCell
//

@implementation FullScreenImageCell

- (void)awakeFromNib {
    DDLogVerbose(@"%@ awakeFromNib", LOG_TAG);
    [super awakeFromNib];
    
    self.scrollView.delegate = self;
    
    UITapGestureRecognizer *tapGesture = [[UITapGestureRecognizer alloc] init];
    [tapGesture addTarget:self action:@selector(doubleZoomLevel:)];
    tapGesture.numberOfTapsRequired = 2;
    [self.scrollView addGestureRecognizer:tapGesture];

    self.annotationCollectionViewBottomConstraint.constant *= Design.HEIGHT_RATIO;
    self.annotationCollectionViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.annotationCollectionViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.scrollDirection = UICollectionViewScrollDirectionHorizontal;
    layout.minimumLineSpacing = 0;
    layout.minimumInteritemSpacing = 0;
    self.annotationCollectionView.collectionViewLayout = layout;
    self.annotationCollectionView.dataSource = self;
    self.annotationCollectionView.delegate = self;
    self.annotationCollectionView.backgroundColor = [UIColor clearColor];
    [self.annotationCollectionView registerNib:[UINib nibWithNibName:@"AnnotationCell" bundle:nil] forCellWithReuseIdentifier:ANNOTATION_CELL_IDENTIFIER];
    [self.annotationCollectionView registerNib:[UINib nibWithNibName:@"AnnotationCountCell" bundle:nil] forCellWithReuseIdentifier:ANNOTATION_COUNT_CELL_IDENTIFIER];
}

- (void)prepareForReuse {
    DDLogVerbose(@"%@ prepareForReuse", LOG_TAG);

    [super prepareForReuse];
    self.item = nil;
    self.annotationsHidden = NO;
    self.annotationCollectionView.hidden = YES;
}

- (void)bindWithItem:(Item *)item {
    DDLogVerbose(@"%@ bindWithItem: %@", LOG_TAG, item);
    
    self.item = item;
    
    if (item.isPeerItem) {
        PeerImageItem *peerImageItem = (PeerImageItem *)item;
        self.imageDescriptor = peerImageItem.imageDescriptor;
    } else {
        ImageItem *imageItem = (ImageItem *)item;
        self.imageDescriptor = imageItem.imageDescriptor;
    }
    
    [self reloadAnnotations];

    NSURL *url = [self.imageDescriptor getURL];
    if ([UIImage isAnimatedImage:[url absoluteString]]) {
        [UIImage animatedImageWithURL:url completion:^(UIImage * _Nullable animatedImage, NSURL * _Nonnull imageUrl) {
            if ([[self.imageDescriptor getURL] isEqual:imageUrl]) {
                self.imageView.image = animatedImage;
            }
        }];
        self.scrollView.userInteractionEnabled = YES;
    } else {
        float freeBytes = [self freeMemory] * 0.25; // 25% free memory
        float maxSize = sqrt(freeBytes * 0.25);
        if (self.imageDescriptor.width < maxSize && self.imageDescriptor.height < maxSize) {
            maxSize = 0;
        }
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (strongSelf) {
                UIImage *image = [strongSelf.imageDescriptor getThumbnailWithMaxSize:maxSize];
                dispatch_async(dispatch_get_main_queue(), ^{
                    __strong typeof(weakSelf) strongSelf = weakSelf;
                    if (strongSelf) {
                        strongSelf.imageView.image = image;
                        strongSelf.scrollView.userInteractionEnabled = YES;
                    }
                });
            }
        });
    }
}

- (void)reloadAnnotations {
    DDLogVerbose(@"%@ reloadAnnotations", LOG_TAG);

    self.annotationCollectionViewWidthConstraint.constant = MIN([self annotationCollectionWidth], self.bounds.size.width);
    [self updateAnnotationsVisibility:self.annotationsHidden];
    [self.annotationCollectionView reloadData];
}

- (void)updateAnnotationsVisibility:(BOOL)hidden {
    DDLogVerbose(@"%@ setAnnotationsHidden: %@", LOG_TAG, hidden ? @"YES" : @"NO");

    self.annotationsHidden = hidden;
    self.annotationCollectionView.hidden = hidden || self.item.likeDescriptorAnnotations.count == 0;
}

- (void)bindWithPreviewMedia:(nonnull UIPreviewMedia *)previewMedia {
    DDLogVerbose(@"%@ bindWithPreviewMedia: %@", LOG_TAG, previewMedia);

    self.item = nil;
    self.annotationCollectionView.hidden = YES;
    
    NSURL *url = previewMedia.url;
    if ([UIImage isAnimatedImage:[url absoluteString]]) {
        [UIImage animatedImageWithURL:url completion:^(UIImage * _Nullable animatedImage, NSURL * _Nonnull imageUrl) {
            if ([previewMedia.url isEqual:imageUrl]) {
                self.imageView.image = animatedImage;
            }
        }];
        
        self.scrollView.userInteractionEnabled = YES;
    } else {
        float widthScale = 1.0;
        float heightScale = 1.0;
        if (previewMedia.size.width > Design.DISPLAY_WIDTH) {
            widthScale =  previewMedia.size.width / Design.DISPLAY_WIDTH;
        }
        
        if (previewMedia.size.height > Design.DISPLAY_HEIGHT) {
            heightScale = previewMedia.size.height / Design.DISPLAY_HEIGHT;
        }
        
        float scale = MAX(widthScale, heightScale);
        
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (strongSelf) {
                UIImage *image = [UIImage imageWithData:[NSData dataWithContentsOfURL:url] scale:scale];
                dispatch_async(dispatch_get_main_queue(), ^{
                    __strong typeof(weakSelf) strongSelf = weakSelf;
                    if (strongSelf) {
                        strongSelf.imageView.image = image;
                        strongSelf.scrollView.userInteractionEnabled = YES;
                    }
                });
            }
        });
    }
}

#pragma mark - UICollectionViewDataSource

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    DDLogVerbose(@"%@ numberOfSectionsInCollectionView: %@", LOG_TAG, collectionView);

    return 1;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ numberOfItemsInSection: %ld", LOG_TAG, collectionView, (long)section);

    return self.item.likeDescriptorAnnotations.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView
                  cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ cellForItemAtIndexPath: %@", LOG_TAG, collectionView, indexPath);

    AnnotationWithCount *annotation = self.item.likeDescriptorAnnotations[indexPath.item];
    if (annotation.count == 1) {
        AnnotationCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:ANNOTATION_CELL_IDENTIFIER forIndexPath:indexPath];
        cell.annotationActionDelegate = self;
        cell.forceDarkMode = YES;
        [cell bindWithAnnotation:annotation.annotation descriptorId:self.item.descriptorId isPeerItem:YES];
        return cell;
    }

    AnnotationCountCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:ANNOTATION_COUNT_CELL_IDENTIFIER forIndexPath:indexPath];
    cell.annotationActionDelegate = self;
    cell.forceDarkMode = YES;
    [cell bindWithAnnotation:annotation.annotation count:annotation.count descriptorId:self.item.descriptorId isPeerItem:YES];
    return cell;
}

#pragma mark - UICollectionViewDelegateFlowLayout

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout
  sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ sizeForItemAtIndexPath: %@", LOG_TAG, collectionView,
                 collectionViewLayout, indexPath);

    AnnotationWithCount *annotation = self.item.likeDescriptorAnnotations[indexPath.item];
    CGFloat width = annotation.count == 1 ? Design.ANNOTATION_CELL_WIDTH_NORMAL : Design.ANNOTATION_CELL_WIDTH_LARGE;
    return CGSizeMake(width, self.annotationCollectionViewHeightConstraint.constant);
}

#pragma mark - AnnotationActionDelegate

- (void)didTapAnnotation:(TLDescriptorId *)descriptorId {
    DDLogVerbose(@"%@ didTapAnnotation: %@", LOG_TAG, descriptorId);

    [self.fullScreenMediaDelegate didTapAnnotationWithDescriptorId:descriptorId];
}

#pragma mark - Actions

- (void)doubleZoomLevel:(UITapGestureRecognizer *)tapGesture {
    
    if (self.scrollView.zoomScale > 1.0) {
        [self resetZoom];
    } else {
        CGPoint centerPoint = [tapGesture locationInView:self.imageView];
        CGFloat zoomLevel = MIN(self.scrollView.maximumZoomScale, self.scrollView.zoomScale * 2);
        CGFloat width = self.scrollView.frame.size.width / zoomLevel;
        CGFloat height = self.scrollView.frame.size.height / zoomLevel;
        [self.scrollView zoomToRect:CGRectMake(centerPoint.x - width * 0.5, centerPoint.y - height * 0.5, width, height) animated:YES];
    }
}

- (void)resetZoom {
    
    [self.scrollView setZoomScale:1 animated:YES];
}

#pragma mark - UIScrollViewDelegate

- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView {
    
    return self.imageView;
}

- (long)freeMemory {
    
    mach_port_t host_port = mach_host_self();
    mach_msg_type_number_t host_size = sizeof(vm_statistics_data_t) / sizeof(integer_t);
    vm_size_t pagesize;
    vm_statistics_data_t vm_stat;
    
    host_page_size(host_port, &pagesize);
    if (host_statistics(host_port, HOST_VM_INFO, (host_info_t)&vm_stat, &host_size) != KERN_SUCCESS) {
        NSLog(@"Failed to fetch vm statistics");
        return 0;
    }
    
    return vm_stat.free_count * pagesize;
}

- (CGFloat)annotationCollectionWidth {
    DDLogVerbose(@"%@ annotationCollectionWidth", LOG_TAG);
    
    CGFloat width = 0;
        
    for (AnnotationWithCount *descriptorAnnotation in self.item.likeDescriptorAnnotations) {
        width += [self annotationWidth:descriptorAnnotation];
    }
        
    return width;
}

- (CGFloat)annotationWidth:(AnnotationWithCount *)annotation {
    DDLogVerbose(@"%@ annotationWidth: %@", LOG_TAG, annotation);

    if (annotation.count == 1) {
        return Design.ANNOTATION_CELL_WIDTH_NORMAL;
    } else {
        return Design.ANNOTATION_CELL_WIDTH_LARGE;
    }
}

@end
