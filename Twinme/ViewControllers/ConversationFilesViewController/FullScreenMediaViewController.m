/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <mach/mach.h>
#import <mach/mach_host.h>

#import <CocoaLumberjack.h>

#import <Photos/Photos.h>

#import <Twinlife/TLConversationService.h>
#import <Twinlife/TLTwincodeOutboundService.h>

#import "FullScreenMediaViewController.h"
#import "InfoMediaViewController.h"

#import <Utils/NSString+Utils.h>

#import "FullScreenImageCell.h"
#import "FullScreenVideoCell.h"
#import <TwinmeCommon/Item.h>
#import "ImageItem.h"
#import "PeerImageItem.h"
#import "PeerVideoItem.h"
#import "VideoItem.h"

#import <TwinmeCommon/AudioPlayerManager.h>
#import <TwinmeCommon/ConversationFilesService.h>
#import <TwinmeCommon/Design.h>
#import <TwinmeCommon/TwinmeNavigationController.h>

#import "DeviceAuthorization.h"
#import "UIView+Toast.h"
#import "DeleteConfirmView.h"
#import "FullScreenMediaCollectionView.h"
#import "MenuReactionView.h"
#import "AnnotationsView.h"
#import "UIAnnotation.h"
#import <TwinmeCommon/UIReaction.h>
#import <TwinmeCommon/AnnotationCell.h>
#import <TwinmeCommon/AnnotationCountCell.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static NSString *FULL_SCREEN_IMAGE_CELL_IDENTIFIER = @"FullScreenImageCellIdentifier";
static NSString *FULL_SCREEN_VIDEO_CELL_IDENTIFIER = @"FullScreenVideoCellIdentifier";

//
// Interface: FullScreenMediaViewController ()
//

@interface FullScreenMediaViewController ()<UICollectionViewDelegate, UICollectionViewDataSource,
    FullScreenMediaDelegate, ConversationFilesServiceDelegate, BottomSheetViewDelegate, MenuReactionDelegate,
    AnnotationsViewDelegate, UIGestureRecognizerDelegate>

@property (weak, nonatomic) IBOutlet FullScreenMediaCollectionView *mediaCollectionView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *headerViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *headerView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *closeViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *closeViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIView *closeView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *closeImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *closeImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *infoItemViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *infoItemViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet UIView *infoItemView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *infoItemImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *infoItemImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *footerViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *footerView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *shareItemViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *shareItemViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIView *shareItemView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *shareItemImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *shareItemImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *saveItemViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *saveItemViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIView *saveItemView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *saveItemImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *saveItemImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *reactionViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *reactionViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIView *reactionView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *reactionImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *reactionImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *muteViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *muteViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet UIView *muteView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *muteImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *muteImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *deleteItemViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *deleteItemViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet UIView *deleteItemView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *deleteItemImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *deleteItemImageView;
@property (nonatomic) MenuReactionView *menuReactionView;

@property (nonatomic) ConversationFilesService *conversationFileService;
@property (nonatomic) NSUUID *conversationId;

@property (nonatomic) NSMutableArray *items;

@property (nonatomic) Item *currentItem;
@property (nonatomic) NSInteger currentItemIndex;
@property (nonatomic, nullable) TLDescriptorId *startDescriptorId;
@property (nonatomic, nullable) TLDescriptorId *reactionDescriptorId;
@property (nonatomic) BOOL initScroll;
@property (nonatomic) BOOL startVideo;

@property (nonatomic) BOOL hideAction;
@property (nonatomic) AudioSessionManager *audioSessionManager;
@property (nonatomic) FullScreenVideoCell *videoItem;
@property (nonatomic) id<TLOriginator> originator;
@property (nonatomic) BOOL isMuted;

@end

//
// Implementation: FullScreenMediaViewController
//

#undef LOG_TAG
#define LOG_TAG @"FullScreenMediaViewController"

@implementation FullScreenMediaViewController

#pragma mark - UIViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _hideAction = NO;
        _initScroll = NO;
        _startVideo = NO;
        _isMuted = YES;
        _currentItemIndex = -1;
        _conversationFileService = [[ConversationFilesService alloc] initWithTwinmeContext:self.twinmeContext delegate:self];
        _audioSessionManager = [[AudioSessionManager alloc] init];
    }
    return self;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
        
    [self initViews];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear", LOG_TAG);
    
    [super viewWillAppear:animated];
    
    self.navigationController.navigationBarHidden = YES;
    self.navigationController.interactivePopGestureRecognizer.enabled = NO;
}

- (void)viewDidAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewDidAppear", LOG_TAG);
    
    [super viewDidAppear:animated];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear", LOG_TAG);
    
    [super viewWillDisappear:animated];

    self.menuReactionView.hidden = YES;
    self.reactionDescriptorId = nil;
    
    if (self.videoItem) {
        [self.videoItem stopVideo];
    }
    self.navigationController.navigationBarHidden = NO;
}

- (void)viewDidLayoutSubviews {
    DDLogVerbose(@"%@ viewDidLayoutSubviews", LOG_TAG);
    
    [super viewDidLayoutSubviews];
    
    if (!self.initScroll) {
        [self.mediaCollectionView layoutIfNeeded];
        
        NSUInteger index = [self.items indexOfObjectPassingTest:^BOOL(Item *item, NSUInteger itemIndex, BOOL *stop) {
            return [item.descriptorId isEqual:self.startDescriptorId];
        }];
        
        if (index != NSNotFound) {
            NSIndexPath *indexPath = [NSIndexPath indexPathForItem:index inSection:0];
            UICollectionViewLayoutAttributes *attributes =
                [self.mediaCollectionView layoutAttributesForItemAtIndexPath:indexPath];
            if (!attributes) {
                return;
            }
            CGFloat offset = CGRectGetMidX(attributes.frame) - 0.5 * CGRectGetWidth(self.mediaCollectionView.bounds);
            [self.mediaCollectionView setContentOffset:CGPointMake(offset, self.mediaCollectionView.contentOffset.y) animated:NO];
        }
        
        self.initScroll = YES;
        self.startDescriptorId = nil;
        
        [self updateCurrentItem:NO];
    }
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    
    return UIStatusBarStyleLightContent;
}

- (void)initWithItems:(NSMutableArray *)items descriptorId:(TLDescriptorId *)descriptorId conversationId:(NSUUID *)conversationId originator:(id<TLOriginator>)originator {
    DDLogVerbose(@"%@ initWithItems: %@ descriptorId: %@", LOG_TAG, items, descriptorId);
    
    self.items = items;
    self.startDescriptorId = descriptorId;
    self.conversationId = conversationId;
    self.originator = originator;
    [self.conversationFileService initWithConversationId:self.conversationId];
}

#pragma mark - UIViewController (Utils)

- (BOOL)hasLandscapeMode {
    DDLogVerbose(@"%@ hasLandscapeMode", LOG_TAG);
    
    return YES;
}

#pragma mark - ConversationFilesServiceDelegate

- (void)onGetConversation:(id<TLConversation>)conversation {
    DDLogVerbose(@"%@ onGetConversation: %@", LOG_TAG, conversation);
    
}

- (void)onGetDescriptors:(NSArray *)descriptors {
    DDLogVerbose(@"%@ onGetDescriptors: %@", LOG_TAG, descriptors);
        
}

- (void)onUpdateAnnotationWithDescriptor:(TLDescriptor *)descriptor {
    DDLogVerbose(@"%@ onUpdateAnnotationWithDescriptor: %@", LOG_TAG, descriptor);

    NSUInteger index = [self.items indexOfObjectPassingTest:^BOOL(Item *item, NSUInteger itemIndex, BOOL *stop) {
        return [item.descriptorId isEqual:descriptor.descriptorId];
    }];
    
    if (index == NSNotFound) {
        return;
    }

    Item *item = self.items[index];
    [item updateAnnotationsWithDescriptor:descriptor];
    
    NSIndexPath *indexPath = [NSIndexPath indexPathForItem:index inSection:0];
    UICollectionViewCell *cell = [self.mediaCollectionView cellForItemAtIndexPath:indexPath];
    if ([cell isKindOfClass:[FullScreenImageCell class]]) {
        FullScreenImageCell *fullScreenImageCell = (FullScreenImageCell *)cell;
        [fullScreenImageCell reloadAnnotations];
        [fullScreenImageCell updateAnnotationsVisibility:self.hideAction];
    } else if ([cell isKindOfClass:[FullScreenVideoCell class]]) {
        FullScreenVideoCell *fullScreenVideoCell = (FullScreenVideoCell *)cell;
        [fullScreenVideoCell reloadAnnotations];
        [fullScreenVideoCell updateAnnotationsVisibility:self.hideAction];
    }
}

- (void)onMarkDescriptorDeleted:(TLDescriptor *)descriptor {
    DDLogVerbose(@"%@ onMarkDescriptorDeleted: %@", LOG_TAG, descriptor);
            
    NSUInteger indexMedia = [self.items indexOfObjectPassingTest:^BOOL(Item *item, NSUInteger index, BOOL *stop) {
        return [item.descriptorId isEqual:descriptor.descriptorId];
    }];

    if (indexMedia == NSNotFound) {
        return;
    }

    NSIndexPath *deletedIndexPath = [NSIndexPath indexPathForItem:indexMedia inSection:0];
    [self.mediaCollectionView performBatchUpdates:^{
        [self.items removeObjectAtIndex:indexMedia];
        [self.mediaCollectionView deleteItemsAtIndexPaths:@[deletedIndexPath]];
    } completion:^(BOOL finished) {
        if (self.items.count == 0) {
            [self finish];
            return;
        }

        if (self.currentItemIndex > indexMedia) {
            self.currentItemIndex--;
        } else if (self.currentItemIndex >= self.items.count) {
            self.currentItemIndex = self.items.count - 1;
        }

        NSIndexPath *currentIndexPath = [NSIndexPath indexPathForItem:self.currentItemIndex inSection:0];
        [self.mediaCollectionView scrollToItemAtIndexPath:currentIndexPath atScrollPosition:UICollectionViewScrollPositionNone  animated:NO];
        [self updateCurrentItem:YES];
    }];
}

- (void)onDeleteDescriptors:(NSSet<TLDescriptorId *> *)descriptors {
    DDLogVerbose(@"%@ onDeleteDescriptors: %@", LOG_TAG, descriptors);
        
    BOOL needsUpdate = NO;
    int countDescriptor = 0;
    for (int i = 0; i < [self.items count]; i++) {
        Item *item = [self.items objectAtIndex:i];
        if ([descriptors containsObject:item.descriptorId]) {
            needsUpdate = YES;
            [self.items removeObject:item];
            NSIndexPath *deletedIndexPath = [NSIndexPath indexPathForItem:i inSection:0];
            [self.mediaCollectionView deleteItemsAtIndexPaths:@[deletedIndexPath]];
            i--;
            countDescriptor++;
            
            if (countDescriptor == [descriptors count]) {
                break;
            }
        }
    }
    
    if (self.items.count == 0) {
        [self finish];
    } else if (needsUpdate) {
        if (self.currentItemIndex >= self.items.count) {
            self.currentItemIndex = self.items.count - 1;
        } else if (self.currentItemIndex > 0) {
            self.currentItemIndex--;
        }
        [self.mediaCollectionView scrollToItemAtIndexPath:[NSIndexPath indexPathForItem:self.currentItemIndex inSection:0] atScrollPosition:UICollectionViewScrollPositionNone animated:NO];
        [self updateCurrentItem:YES];
    }
}

#pragma mark - UICollectionViewDelegateFlowLayout

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    DDLogVerbose(@"%@ numberOfSectionsInCollectionView: %@", LOG_TAG, collectionView);
    
    return 1;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ numberOfItemsInSection: %ld", LOG_TAG, collectionView, (long)section);
    
    return self.items.count;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ sizeForItemAtIndexPath: %@", LOG_TAG, collectionView, collectionViewLayout, indexPath);
    
    if (UIDeviceOrientationIsLandscape([[UIDevice currentDevice] orientation])) {
        return CGSizeMake(Design.DISPLAY_HEIGHT, Design.DISPLAY_WIDTH);
    }
    
    return CGSizeMake(Design.DISPLAY_WIDTH, Design.DISPLAY_HEIGHT);
}

- (CGFloat)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout minimumLineSpacingForSectionAtIndex:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ minimumLineSpacingForSectionAtIndex: %ld", LOG_TAG, collectionView, collectionViewLayout, (long)section);
    
    return CGFLOAT_MIN;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(nonnull UICollectionViewLayout *)collectionViewLayout referenceSizeForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ referenceSizeForHeaderInSection: %ld", LOG_TAG, collectionView, collectionViewLayout, (long)section);
    
    return CGSizeMake(0, 0);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(nonnull NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ cellForItemAtIndexPath: %@", LOG_TAG, collectionView, indexPath);
            
    if (indexPath.row >= self.items.count) {
        return [[UICollectionViewCell alloc]init];
    }
    
    Item *item = [self.items objectAtIndex:indexPath.row];
    
    if (item.type == ItemTypeImage || item.type == ItemTypePeerImage) {
        FullScreenImageCell *fullScreenImageCell = [collectionView dequeueReusableCellWithReuseIdentifier:FULL_SCREEN_IMAGE_CELL_IDENTIFIER forIndexPath:indexPath];
        fullScreenImageCell.fullScreenMediaDelegate = self;
        [fullScreenImageCell bindWithItem:item];
        [fullScreenImageCell updateAnnotationsVisibility:self.hideAction];
        return fullScreenImageCell;
    } else {
        FullScreenVideoCell *fullScreenVideoCell = [collectionView dequeueReusableCellWithReuseIdentifier:FULL_SCREEN_VIDEO_CELL_IDENTIFIER forIndexPath:indexPath];
        fullScreenVideoCell.fullScreenMediaDelegate = self;
        [fullScreenVideoCell bindWithItem:item];
        [fullScreenVideoCell updateAnnotationsVisibility:self.hideAction];
        return fullScreenVideoCell;
    }
}

- (void)collectionView:(UICollectionView *)collectionView didEndDisplayingCell:(UICollectionViewCell *)cell forItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ didEndDisplayingCell: %@", LOG_TAG, collectionView, indexPath);

    if ([cell isKindOfClass:[FullScreenVideoCell class]]) {
        FullScreenVideoCell *videoCell = (FullScreenVideoCell *)cell;
        [videoCell stopVideo];
        if (self.videoItem == videoCell) {
            self.videoItem = nil;
        }
    }
    
    if (indexPath.row < [self.items count]) {
        Item *item = [self.items objectAtIndex:indexPath.row];
        
        if (item.type == ItemTypeImage || item.type == ItemTypePeerImage) {
            if ([cell isKindOfClass:[FullScreenImageCell class]]) {
                FullScreenImageCell *fullScreenImageCell = (FullScreenImageCell *)cell;
                [fullScreenImageCell resetZoom];
            }
        }
    }
}

- (CGPoint)collectionView:(UICollectionView *)collectionView targetContentOffsetForProposedContentOffset:(CGPoint)proposedContentOffset {
    DDLogVerbose(@"%@ collectionView: %@ targetContentOffsetForProposedContentOffset: %f", LOG_TAG, collectionView, proposedContentOffset.x);
    
    if (self.currentItemIndex != -1) {
        UICollectionViewLayoutAttributes *attributes = [self.mediaCollectionView layoutAttributesForItemAtIndexPath:[NSIndexPath indexPathForRow:self.currentItemIndex inSection:0]];
        
        return attributes.frame.origin;
    }
    
    return proposedContentOffset;
}

- (void)collectionView:(UICollectionView *)collectionView willDisplayCell:(UICollectionViewCell *)cell forItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ willDisplayCell: %@ forItemAtIndexPath: %@", LOG_TAG, collectionView, cell, indexPath);

    if ([cell isKindOfClass:[FullScreenImageCell class]]) {
        FullScreenImageCell *fullScreenImageCell = (FullScreenImageCell *)cell;
        [fullScreenImageCell reloadAnnotations];
        [fullScreenImageCell updateAnnotationsVisibility:self.hideAction];
    } else if ([cell isKindOfClass:[FullScreenVideoCell class]]) {
        FullScreenVideoCell *fullScreenVideoCell = (FullScreenVideoCell *)cell;
        [fullScreenVideoCell reloadAnnotations];
        [fullScreenVideoCell updateAnnotationsVisibility:self.hideAction];
    }

    if (indexPath.row < [self.items count]) {
        Item *item = [self.items objectAtIndex:indexPath.row];
        
        BOOL copyAllowed = YES;
        
        switch (item.type) {
            case ItemTypePeerImage: {
                PeerImageItem *peerImageItem = (PeerImageItem *)item;
                copyAllowed = peerImageItem.imageDescriptor.copyAllowed && peerImageItem.imageDescriptor.expireTimeout == 0;
                }
                break;
                
            case ItemTypePeerVideo: {
                PeerVideoItem *peerVideoItem = (PeerVideoItem *)item;
                copyAllowed = peerVideoItem.videoDescriptor.copyAllowed && peerVideoItem.videoDescriptor.expireTimeout == 0;
                }
                break;
                
            default:
                break;
        }
        
        if (!copyAllowed) {
            self.shareItemView.alpha = 0.5f;
            self.saveItemView.alpha = 0.5f;
        } else {
            self.shareItemView.alpha = 1.f;
            self.saveItemView.alpha = 1.f;
        }
        
        if (self.startVideo && (item.type == ItemTypeVideo || item.type == ItemTypePeerVideo)) {
            FullScreenVideoCell *fullScreenVideoCell = (FullScreenVideoCell *)cell;
            if ([fullScreenVideoCell isKindOfClass:[FullScreenVideoCell class]]) {
                self.startVideo = NO;
                [fullScreenVideoCell playVideoWithAudioSession:self.audioSessionManager isMuted:self.isMuted];
                self.videoItem = fullScreenVideoCell;
                self.mediaCollectionView.isVideoControlVisible = self.videoItem.isPlayerControlVisible;
            }
            self.muteView.hidden = NO;
        } else {
            self.muteView.hidden = YES;
        }
    }
}


- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    DDLogVerbose(@"%@ scrollViewDidEndDecelerating: %@", LOG_TAG, scrollView);
    
    if (scrollView == self.mediaCollectionView) {
        self.menuReactionView.hidden = YES;
        self.reactionDescriptorId = nil;
        [self updateCurrentItem:NO];
    }
}

- (void)didTapContent {
    DDLogVerbose(@"%@ didTapContent", LOG_TAG);

    self.menuReactionView.hidden = YES;
    self.reactionDescriptorId = nil;
    
    if (self.hideAction) {
        self.hideAction = NO;
        self.footerView.hidden = NO;
        self.headerView.hidden = NO;
    } else {
        self.hideAction = YES;
        self.footerView.hidden = YES;
        self.headerView.hidden = YES;
    }
    
    self.mediaCollectionView.isVideoControlVisible = !self.hideAction;
    [self updateAnnotationVisibility];
}

- (void)updateAnnotationVisibility {
    DDLogVerbose(@"%@ updateAnnotationVisibility", LOG_TAG);

    for (UICollectionViewCell *cell in self.mediaCollectionView.visibleCells) {
        if ([cell isKindOfClass:[FullScreenImageCell class]]) {
            FullScreenImageCell *fullScreenImageCell = (FullScreenImageCell *)cell;
            [fullScreenImageCell updateAnnotationsVisibility:self.hideAction];
        } else if ([cell isKindOfClass:[FullScreenVideoCell class]]) {
            FullScreenVideoCell *fullScreenVideoCell = (FullScreenVideoCell *)cell;
            [fullScreenVideoCell updateAnnotationsVisibility:self.hideAction];
        }
    }
}

- (void)didTapAnnotationWithDescriptorId:(nonnull TLDescriptorId *)descriptorId {
    DDLogVerbose(@"%@ didTapAnnotationWithDescriptorId: %@", LOG_TAG, descriptorId);

    [self hapticFeedBack:UIImpactFeedbackStyleHeavy];
    
    __weak typeof(self) weakSelf = self;
    [self.conversationFileService listAnnotationsWithDescriptorId:descriptorId withBlock:^(NSDictionary<NSUUID *, NSArray<TLDescriptorAnnotationPair *> *> *annotations) {
        FullScreenMediaViewController *strongSelf = weakSelf;
        if (!strongSelf) {
            return;
        }
        
        NSMutableArray<UIAnnotation *> *uiAnnotations = [[NSMutableArray alloc] init];
        for (NSArray<TLDescriptorAnnotationPair *> *pairs in annotations.allValues) {
            for (TLDescriptorAnnotationPair *pair in pairs) {
                if (pair.annotation.type == TLDescriptorAnnotationTypeLike) {
                    UIReaction *reaction = [[UIReaction alloc] initWithDescriptorAnnotationValue:pair.annotation.value];
                    UIImage *avatar = [strongSelf.conversationFileService getAnnotationAvatarWithTwincode:pair.twincodeOutbound];
                    UIAnnotation *annotation = [[UIAnnotation alloc] initWithType:TLDescriptorAnnotationTypeLike reaction:reaction name:pair.twincodeOutbound.name avatar:avatar value:0];
                    [uiAnnotations addObject:annotation];
                    break;
                }
            }
        }
        
        dispatch_async(dispatch_get_main_queue(), ^{
            FullScreenMediaViewController *fullScreenMediaViewController = weakSelf;
            if (!fullScreenMediaViewController || ![fullScreenMediaViewController.currentItem.descriptorId isEqual:descriptorId] || uiAnnotations.count == 0) {
                return;
            }
            AnnotationsView *annotationsView = [[AnnotationsView alloc] init];
            annotationsView.forceDarkMode = YES;
            annotationsView.annotationsViewDelegate = fullScreenMediaViewController;
            [fullScreenMediaViewController.view addSubview:annotationsView];
            [annotationsView openMenu:uiAnnotations];
        });
    }];
}

#pragma mark - AnnotationsViewDelegate

- (void)cancelAnnotationView:(AnnotationsView *)annotationsView {
    DDLogVerbose(@"%@ cancelAnnotationView: %@", LOG_TAG, annotationsView);

    [annotationsView removeFromSuperview];
}

#pragma mark - BottomSheetViewDelegate

- (void)didTapConfirm:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didTapConfirm: %@", LOG_TAG, abstractBottomSheetView);
    
    [self getVisibleItem];
    
    if (!self.currentItem) {
        return;
    }
    
    if (self.currentItem.isPeerItem) {
        [self.conversationFileService deleteDescriptorWithDescriptorId:self.currentItem.descriptorId];
    } else {
        [self.conversationFileService markDescriptorDeletedWithDescriptorId:self.currentItem.descriptorId];
    }
    
    [abstractBottomSheetView closeConfirmView];
}

- (void)didTapCancel:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didTapCancel: %@", LOG_TAG, abstractBottomSheetView);
    
    [abstractBottomSheetView closeConfirmView];
}

- (void)didClose:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didClose: %@", LOG_TAG, abstractBottomSheetView);
    
    [abstractBottomSheetView closeConfirmView];
}

- (void)didFinishCloseAnimation:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didFinishCloseAnimation: %@", LOG_TAG, abstractBottomSheetView);
    
    [abstractBottomSheetView removeFromSuperview];
}


- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    self.menuReactionView.hidden = YES;

    self.currentItemIndex = [self getCurrentIndex];
    
    [self getVisibleItem];
    
    if (!self.currentItem) {
        return;
    }
    
    NSArray *visibleCells = [self.mediaCollectionView visibleCells];
    for (UICollectionViewCell *cell in visibleCells) {
        if ([cell isKindOfClass:[FullScreenImageCell class]]) {
            FullScreenImageCell *fullScreenImageCell = (FullScreenImageCell *)cell;
            [fullScreenImageCell resetZoom];
        }
    }

    [self.mediaCollectionView.collectionViewLayout invalidateLayout];
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    [self.view setBackgroundColor:[UIColor blackColor]];
    
    self.mediaCollectionView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.mediaCollectionView.backgroundColor = [UIColor blackColor];
    self.mediaCollectionView.pagingEnabled = YES;
    self.mediaCollectionView.dataSource = self;
    self.mediaCollectionView.delegate = self;
    self.mediaCollectionView.isVideoControlVisible = YES;
    [self.mediaCollectionView registerNib:[UINib nibWithNibName:@"FullScreenImageCell" bundle:nil] forCellWithReuseIdentifier:FULL_SCREEN_IMAGE_CELL_IDENTIFIER];
    [self.mediaCollectionView registerNib:[UINib nibWithNibName:@"FullScreenVideoCell" bundle:nil] forCellWithReuseIdentifier:FULL_SCREEN_VIDEO_CELL_IDENTIFIER];
    
    UICollectionViewFlowLayout *viewFlowLayout = [[UICollectionViewFlowLayout alloc] init];
    [viewFlowLayout setScrollDirection:UICollectionViewScrollDirectionHorizontal];
    [viewFlowLayout setMinimumInteritemSpacing:0];
    [viewFlowLayout setMinimumLineSpacing:0];
    if (UIDeviceOrientationIsLandscape([[UIDevice currentDevice] orientation])) {
        [viewFlowLayout setItemSize:CGSizeMake(Design.DISPLAY_HEIGHT, Design.DISPLAY_WIDTH)];
    } else {
        [viewFlowLayout setItemSize:CGSizeMake(Design.DISPLAY_WIDTH, Design.DISPLAY_HEIGHT)];
    }
    [self.mediaCollectionView setCollectionViewLayout:viewFlowLayout];
    [self.mediaCollectionView reloadData];
    
    UITapGestureRecognizer *tapMediaGesture = [[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(handleMediaTapGesture:)];
    tapMediaGesture.delegate = self;
    [self.mediaCollectionView addGestureRecognizer:tapMediaGesture];
        
    self.headerViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.headerView.backgroundColor = [UIColor clearColor];
    
    self.closeViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.closeViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.closeView.userInteractionEnabled = YES;
    self.closeView.isAccessibilityElement = YES;
    self.closeView.accessibilityLabel = TwinmeLocalizedString(@"application_cancel", nil);
    [self.closeView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleCloseTapGesture:)]];
    
    if (@available(iOS 26.0, *)) {
        self.closeView.backgroundColor = [UIColor clearColor];
        UIVisualEffect *closeEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *closeEffectView = [[UIVisualEffectView alloc] initWithEffect:closeEffect];
        closeEffectView.frame = self.closeView.bounds;
        closeEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        closeEffectView.userInteractionEnabled = NO;
        closeEffectView.layer.cornerRadius = self.closeViewHeightConstraint.constant * 0.5;
        closeEffectView.clipsToBounds = YES;
        [self.closeView insertSubview:closeEffectView atIndex:0];
    } else {
        self.closeView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
        self.closeView.layer.cornerRadius = self.closeViewHeightConstraint.constant * 0.5;
        self.closeView.clipsToBounds = YES;
    }
    
    self.closeImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.closeImageView.tintColor = [UIColor whiteColor];
    
    self.infoItemViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.infoItemViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.infoItemView.userInteractionEnabled = YES;
    self.infoItemView.isAccessibilityElement = YES;
            
    UITapGestureRecognizer *tapInfoGesture = [[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(handleInfoViewTapGesture:)];
    [self.infoItemView addGestureRecognizer:tapInfoGesture];
    
    if (@available(iOS 26.0, *)) {
        self.infoItemView.backgroundColor = [UIColor clearColor];
        UIVisualEffect *infoEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *infoEffectView = [[UIVisualEffectView alloc] initWithEffect:infoEffect];
        infoEffectView.frame = self.infoItemView.bounds;
        infoEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        infoEffectView.userInteractionEnabled = NO;
        infoEffectView.layer.cornerRadius = self.infoItemViewHeightConstraint.constant * 0.5;
        infoEffectView.clipsToBounds = YES;
        [self.infoItemView insertSubview:infoEffectView atIndex:0];
    } else {
        self.infoItemView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
        self.infoItemView.layer.cornerRadius = self.infoItemViewHeightConstraint.constant * 0.5;
        self.infoItemView.clipsToBounds = YES;
    }
    
    self.infoItemImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.infoItemImageView.tintColor = [UIColor whiteColor];

    self.footerViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.footerView.backgroundColor = [UIColor clearColor];
    
    self.shareItemViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.shareItemViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.shareItemView.userInteractionEnabled = YES;
    self.shareItemView.isAccessibilityElement = YES;
    
    UITapGestureRecognizer *tapShareGesture = [[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(handleShareViewTapGesture:)];
    [self.shareItemView addGestureRecognizer:tapShareGesture];
    
    if (@available(iOS 26.0, *)) {
        self.shareItemView.backgroundColor = [UIColor clearColor];
        UIVisualEffect *shareEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *shareEffectView = [[UIVisualEffectView alloc] initWithEffect:shareEffect];
        shareEffectView.frame = self.shareItemView.bounds;
        shareEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        shareEffectView.userInteractionEnabled = NO;
        shareEffectView.layer.cornerRadius = self.shareItemViewHeightConstraint.constant * 0.5;
        shareEffectView.clipsToBounds = YES;
        [self.shareItemView insertSubview:shareEffectView atIndex:0];
    } else {
        self.shareItemView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
        self.shareItemView.layer.cornerRadius = self.shareItemViewHeightConstraint.constant * 0.5;
        self.shareItemView.clipsToBounds = YES;
    }
    
    self.shareItemImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.shareItemImageView.tintColor = [UIColor whiteColor];

    self.saveItemViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.saveItemViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.saveItemView.userInteractionEnabled = YES;
    self.saveItemView.isAccessibilityElement = YES;
    
    UITapGestureRecognizer *tapSaveGesture = [[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(handleSaveViewTapGesture:)];
    [self.saveItemView addGestureRecognizer:tapSaveGesture];
    
    if (@available(iOS 26.0, *)) {
        self.saveItemView.backgroundColor = [UIColor clearColor];
        UIVisualEffect *saveEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *saveEffectView = [[UIVisualEffectView alloc] initWithEffect:saveEffect];
        saveEffectView.frame = self.saveItemView.bounds;
        saveEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        saveEffectView.userInteractionEnabled = NO;
        saveEffectView.layer.cornerRadius = self.saveItemViewHeightConstraint.constant * 0.5;
        saveEffectView.clipsToBounds = YES;
        [self.saveItemView insertSubview:saveEffectView atIndex:0];
    } else {
        self.saveItemView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
        self.saveItemView.layer.cornerRadius = self.saveItemViewHeightConstraint.constant * 0.5;
        self.saveItemView.clipsToBounds = YES;
    }
    
    self.saveItemImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.saveItemImageView.tintColor = [UIColor whiteColor];

    self.reactionViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.reactionViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.reactionView.userInteractionEnabled = YES;
    self.reactionView.isAccessibilityElement = YES;
    self.reactionView.accessibilityLabel = TwinmeLocalizedString(@"info_item_view_reactions", nil);
    [self.reactionView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleReactionViewTapGesture:)]];

    if (@available(iOS 26.0, *)) {
        UIVisualEffectView *effectView = [[UIVisualEffectView alloc]initWithEffect:[UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular]];
        effectView.frame = self.reactionView.bounds;
        effectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        effectView.userInteractionEnabled = NO;
        effectView.layer.cornerRadius = self.reactionViewHeightConstraint.constant * 0.5;
        effectView.clipsToBounds = YES;
        [self.reactionView insertSubview:effectView atIndex:0];
    } else {
        self.reactionView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
        self.reactionView.layer.cornerRadius = self.reactionViewHeightConstraint.constant * 0.5;
        self.reactionView.clipsToBounds = YES;
    }

    self.reactionImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.reactionImageView.tintColor = [UIColor whiteColor];

    self.menuReactionView = [[MenuReactionView alloc] init];
    self.menuReactionView.forceDarkMode = YES;
    self.menuReactionView.hidden = YES;
    self.menuReactionView.menuReactionDelegate = self;
    [self.view addSubview:self.menuReactionView];
    
    self.muteViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.muteViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.muteView.userInteractionEnabled = YES;
    self.muteView.isAccessibilityElement = YES;
    
    UITapGestureRecognizer *tapMuteGesture = [[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(handleMuteViewTapGesture:)];
    [self.muteView addGestureRecognizer:tapMuteGesture];
    
    if (@available(iOS 26.0, *)) {
        self.muteView.backgroundColor = [UIColor clearColor];
        UIVisualEffect *muteEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *muteEffectView = [[UIVisualEffectView alloc] initWithEffect:muteEffect];
        muteEffectView.frame = self.muteView.bounds;
        muteEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        muteEffectView.userInteractionEnabled = NO;
        muteEffectView.layer.cornerRadius = self.muteViewHeightConstraint.constant * 0.5;
        muteEffectView.clipsToBounds = YES;
        [self.muteView insertSubview:muteEffectView atIndex:0];
    } else {
        self.muteView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
        self.muteView.layer.cornerRadius = self.muteViewHeightConstraint.constant * 0.5;
        self.muteView.clipsToBounds = YES;
    }
    
    self.muteImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.muteImageView.image = [UIImage imageNamed:@"LoudSpeakerActionCallOff"];
    self.muteImageView.tintColor = [UIColor whiteColor];
    
    self.deleteItemViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.deleteItemViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.deleteItemView.userInteractionEnabled = YES;
    self.deleteItemView.isAccessibilityElement = YES;
    
    self.deleteItemImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
        
    UITapGestureRecognizer *tapDeleteGesture = [[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(handleDeleteViewTapGesture:)];
    [self.deleteItemView addGestureRecognizer:tapDeleteGesture];
    
    if (@available(iOS 26.0, *)) {
        self.deleteItemView.backgroundColor = [UIColor clearColor];
        UIVisualEffect *deleteEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *deleteEffectView = [[UIVisualEffectView alloc] initWithEffect:deleteEffect];
        deleteEffectView.frame = self.deleteItemView.bounds;
        deleteEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        deleteEffectView.userInteractionEnabled = NO;
        deleteEffectView.layer.cornerRadius = self.deleteItemViewHeightConstraint.constant * 0.5;
        deleteEffectView.clipsToBounds = YES;
        [self.deleteItemView insertSubview:deleteEffectView atIndex:0];
    } else {
        self.deleteItemView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
        self.deleteItemView.layer.cornerRadius = self.deleteItemViewHeightConstraint.constant * 0.5;
        self.deleteItemView.clipsToBounds = YES;
    }
    
    self.deleteItemImageView.tintColor = [UIColor whiteColor];
}

- (void)finish {
    DDLogVerbose(@"%@ finish", LOG_TAG);

    if (self.conversationFileService) {
        [self.conversationFileService dispose];
        self.conversationFileService = nil;
    }
    
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)handleMediaTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleMediaTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        if (!self.menuReactionView.hidden) {
            self.menuReactionView.hidden = YES;
            self.reactionDescriptorId = nil;
            return;
        }
        
        if (self.hideAction) {
            self.hideAction = NO;
            self.footerView.hidden = NO;
            self.headerView.hidden = NO;
        } else {
            self.hideAction = YES;
            self.footerView.hidden = YES;
            self.headerView.hidden = YES;
        }
        [self updateAnnotationVisibility];
    }
}

#pragma mark - UIGestureRecognizerDelegate

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    DDLogVerbose(@"%@ gestureRecognizer: %@ shouldReceiveTouch: %@", LOG_TAG, gestureRecognizer, touch);

    UIView *view = touch.view;
    while (view && view != self.mediaCollectionView) {
        if ([view isKindOfClass:[AnnotationCell class]] || [view isKindOfClass:[AnnotationCountCell class]]) {
            return NO;
        }
        view = view.superview;
    }
    return YES;
}

- (void)handleCloseTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleCloseTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self finish];
    }
}

- (void)handleInfoViewTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleInfoViewTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        InfoMediaViewController *infoMediaViewController = [self.storyboard instantiateViewControllerWithIdentifier:@"InfoMediaViewController"];
        [infoMediaViewController initWithContact:self.originator item:self.currentItem];
        
        TwinmeNavigationController *navigationController = [[TwinmeNavigationController alloc]initWithRootViewController:infoMediaViewController];
        [self presentViewController:navigationController animated:YES completion:nil];
    }
}

- (void)handleDeleteViewTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleDeleteViewTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self.conversationFileService getImageWithImageId:self.originator.avatarId withBlock:^(UIImage *image) {
            [self openDeleteConfirmView:image];
        }];
    }
}

- (void)handleMuteViewTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleMuteViewTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        self.isMuted = !self.isMuted;
        self.muteImageView.image = self.isMuted ? [UIImage imageNamed:@"LoudSpeakerActionCallOff"] : [UIImage imageNamed:@"LoudSpeakerActionCallOn"];

        if (self.currentItem && self.currentItemIndex != -1) {
            if (self.currentItem.type == ItemTypeVideo || self.currentItem.type == ItemTypePeerVideo) {
                FullScreenVideoCell *fullScreenVideoCell = (FullScreenVideoCell *)[self.mediaCollectionView cellForItemAtIndexPath:[NSIndexPath indexPathForRow:self.currentItemIndex inSection:0]];
                if ([fullScreenVideoCell isKindOfClass:[FullScreenVideoCell class]]) {
                    [fullScreenVideoCell muteVideo];
                }
            }
        }
    }
}

- (void)handleShareViewTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleShareTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self updateCurrentItem:NO];
        
        if (!self.currentItem) {
            return;
        }
        
        BOOL copyAllowed = YES;
        BOOL isAvailable = YES;
        NSURL *urlToShare;
        
        switch (self.currentItem.type) {
            case ItemTypeImage: {
                ImageItem *imageItem = (ImageItem *)self.currentItem;
                urlToShare = [imageItem.imageDescriptor getURL];
                isAvailable = imageItem.imageDescriptor.isAvailable;
                }
                break;
                
            case ItemTypePeerImage: {
                PeerImageItem *peerImageItem = (PeerImageItem *)self.currentItem;
                urlToShare = [peerImageItem.imageDescriptor getURL];
                copyAllowed = peerImageItem.imageDescriptor.copyAllowed && peerImageItem.imageDescriptor.expireTimeout == 0;
                isAvailable = peerImageItem.imageDescriptor.isAvailable;
                }
                break;
                
            case ItemTypeVideo: {
                VideoItem *videoItem = (VideoItem *)self.currentItem;
                urlToShare = [videoItem.videoDescriptor getURL];
                isAvailable = videoItem.videoDescriptor.isAvailable;
                }
                break;
                
            case ItemTypePeerVideo: {
                PeerVideoItem *peerVideoItem = (PeerVideoItem *)self.currentItem;
                urlToShare = [peerVideoItem.videoDescriptor getURL];
                copyAllowed = peerVideoItem.videoDescriptor.copyAllowed && peerVideoItem.videoDescriptor.expireTimeout == 0;
                isAvailable = peerVideoItem.videoDescriptor.isAvailable;
                }
                break;
                
            default:
                break;
        }
        
        if (!copyAllowed) {
            UIWindow *window = [self currentWindow];
            if (window) {
                [window makeToast:TwinmeLocalizedString(@"conversation_view_menu_item_view_operation_not_allowed",nil)];
            }
            return;
        } else if (!isAvailable) {
            return;
        }
        
        if (urlToShare) {
            NSMutableArray *activityItems = [NSMutableArray arrayWithObjects:urlToShare, nil];
            
            if (activityItems) {
                UIActivityViewController *activityViewController = [[UIActivityViewController alloc] initWithActivityItems:activityItems applicationActivities:nil];
                
                if ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPhone) {
                    [self presentViewController:activityViewController animated:YES completion:nil];
                } else {
                    activityViewController.modalPresentationStyle = UIModalPresentationPopover;
                    activityViewController.popoverPresentationController.sourceView = self.view;
                    activityViewController.popoverPresentationController.sourceRect = CGRectMake(self.view.frame.size.width/2, self.view.frame.size.height/4, 0, 0);
                    activityViewController.popoverPresentationController.permittedArrowDirections = UIPopoverArrowDirectionAny;
                    [self presentViewController:activityViewController animated:YES completion:nil];
                }
            }
        }
    }
}

- (void)handleReactionViewTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleReactionViewTapGesture: %@", LOG_TAG, sender);

    if (sender.state != UIGestureRecognizerStateEnded) {
        return;
    }

    if (!self.menuReactionView.hidden) {
        self.menuReactionView.hidden = YES;
        self.reactionDescriptorId = nil;
        return;
    }

    [self updateCurrentItem:NO];
    if (!self.currentItem || !self.currentItem.descriptorId) {
        return;
    }

    TLDescriptorId *descriptorId = self.currentItem.descriptorId;
    self.reactionDescriptorId = descriptorId;
    CGRect menuFrame = self.menuReactionView.frame;
    menuFrame.origin.y = CGRectGetMinY(self.footerView.frame) - menuFrame.size.height;
    self.menuReactionView.frame = menuFrame;

    NSUUID *twincodeOutboundId = self.originator.twincodeOutboundId;
    if (!twincodeOutboundId) {
        [self.menuReactionView openMenu:self.currentItem.isPeerItem displayAvatar:NO reactionType:-1];
        self.menuReactionView.hidden = NO;
        [self.view bringSubviewToFront:self.menuReactionView];
        return;
    }

    __weak typeof(self) weakSelf = self;
    [self.conversationFileService listAnnotationsWithDescriptorId:descriptorId
                                                         withBlock:^(NSDictionary<NSUUID *,
                                                                     NSArray<TLDescriptorAnnotationPair *> *> *annotations) {
        NSInteger reactionType = -1;
        for (TLDescriptorAnnotationPair *pair in annotations[twincodeOutboundId]) {
            if (pair.annotation.type == TLDescriptorAnnotationTypeLike) {
                reactionType = (NSInteger)pair.annotation.value;
                break;
            }
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            FullScreenMediaViewController *strongSelf = weakSelf;
            if (!strongSelf || ![strongSelf.reactionDescriptorId isEqual:descriptorId]) {
                return;
            }
            [strongSelf.menuReactionView openMenu:strongSelf.currentItem.isPeerItem
                                    displayAvatar:NO reactionType:reactionType];
            strongSelf.menuReactionView.hidden = NO;
            [strongSelf.view bringSubviewToFront:strongSelf.menuReactionView];
        });
    }];
}

#pragma mark - MenuReactionDelegate

- (void)selectReaction:(UIReaction *)uiReaction {
    DDLogVerbose(@"%@ selectReaction: %@", LOG_TAG, uiReaction);

    if (self.reactionDescriptorId) {
        [self.conversationFileService toggleAnnotationWithDescriptorId:self.reactionDescriptorId
                                                                  type:TLDescriptorAnnotationTypeLike
                                                                 value:(int)uiReaction.reactionType];
        [self.twinmeApplication updateReactionOrder:uiReaction.reactionType];
    }

    self.menuReactionView.hidden = YES;
    self.reactionDescriptorId = nil;
}

- (void)handleSaveViewTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleSaveViewTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self updateCurrentItem:NO];
        
        if (!self.currentItem) {
            return;
        }
        
        if ((self.currentItem.type == ItemTypeVideo || self.currentItem.type == ItemTypePeerVideo) && self.videoItem && ![self.videoItem isVideoFormatSupported]) {
            UIWindow *window = [self currentWindow];
            if (window) {
                [window makeToast:TwinmeLocalizedString(@"conversation_view_unsupported_media",nil)];
            }
            return;
        }
        
        BOOL copyAllowed = YES;
        BOOL isAvailable = YES;
        BOOL isVideo = NO;
        NSURL *urlToSave;
        
        switch (self.currentItem.type) {
            case ItemTypeImage: {
                ImageItem *imageItem = (ImageItem *)self.currentItem;
                urlToSave = [imageItem.imageDescriptor getURL];
                isAvailable = imageItem.imageDescriptor.isAvailable;
                }
                break;
                
            case ItemTypePeerImage: {
                PeerImageItem *peerImageItem = (PeerImageItem *)self.currentItem;
                urlToSave = [peerImageItem.imageDescriptor getURL];
                copyAllowed = peerImageItem.imageDescriptor.copyAllowed && peerImageItem.imageDescriptor.expireTimeout == 0;
                isAvailable = peerImageItem.imageDescriptor.isAvailable;
                }
                break;
                
            case ItemTypeVideo: {
                VideoItem *videoItem = (VideoItem *)self.currentItem;
                urlToSave = [videoItem.videoDescriptor getURL];
                isAvailable = videoItem.videoDescriptor.isAvailable;
                isVideo = YES;
                }
                break;
                
            case ItemTypePeerVideo: {
                PeerVideoItem *peerVideoItem = (PeerVideoItem *)self.currentItem;
                urlToSave = [peerVideoItem.videoDescriptor getURL];
                copyAllowed = peerVideoItem.videoDescriptor.copyAllowed && peerVideoItem.videoDescriptor.expireTimeout == 0;
                isAvailable = peerVideoItem.videoDescriptor.isAvailable;
                isVideo = YES;
                }
                break;
                
            default:
                break;
        }
        
        if (!copyAllowed) {
            UIWindow *window = [self currentWindow];
            if (window) {
                [window makeToast:TwinmeLocalizedString(@"conversation_view_menu_item_view_operation_not_allowed",nil)];
            }
            return;
        } else if (!isAvailable) {
            return;
        }
        
        PHAuthorizationStatus photoAuthorizationStatus = [DeviceAuthorization devicePhotoAuthorizationStatus:PHAccessLevelAddOnly];
        switch (photoAuthorizationStatus) {
            case PHAuthorizationStatusNotDetermined: {
                [PHPhotoLibrary requestAuthorizationForAccessLevel:PHAccessLevelAddOnly handler:^(PHAuthorizationStatus authorizationStatus) {
                    if ([DeviceAuthorization devicePhotoAuthorizationAccessGranted:authorizationStatus]) {
                        [self saveMediaInGallery:urlToSave isVideo:isVideo];
                    }
                }];
                break;
            }
                
            case PHAuthorizationStatusRestricted:
            case PHAuthorizationStatusDenied:
                [DeviceAuthorization showPhotoSettingsAlertInController:self];
                break;
                
            case PHAuthorizationStatusAuthorized:
            case PHAuthorizationStatusLimited:
                [self saveMediaInGallery:urlToSave isVideo:isVideo];
                break;
        }
    }
}

- (void)saveMediaInGallery:(NSURL *)urlToSave isVideo:(BOOL)isVideo {
    DDLogVerbose(@"%@ saveMediaInGallery", LOG_TAG);
        
    if (urlToSave) {
        PHAuthorizationStatus readWriteStatus = [PHPhotoLibrary authorizationStatusForAccessLevel:PHAccessLevelReadWrite];
        BOOL canReadWrite = readWriteStatus == PHAuthorizationStatusAuthorized || readWriteStatus == PHAuthorizationStatusLimited;
        
        dispatch_block_t successMessage = ^{
            UIWindow *window = [self currentWindow];
            if (window) {
                [window makeToast:TwinmeLocalizedString(@"conversation_view_menu_item_view_save_message",nil)];
            }
        };
        
        if (canReadWrite) {
            NSPredicate *predicate = [NSPredicate predicateWithFormat:@"title = %@", TwinmeLocalizedString(@"application_name", nil)];
            PHFetchOptions *fetchOptions = [[PHFetchOptions alloc] init];
            fetchOptions.predicate = predicate;
            PHFetchResult *result = [PHAssetCollection fetchAssetCollectionsWithType:PHAssetCollectionTypeAlbum subtype:PHAssetCollectionSubtypeAny options:fetchOptions];
            
            [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
                PHAssetCollectionChangeRequest *albumRequest;
                if (result.count == 0) {
                    albumRequest = [PHAssetCollectionChangeRequest creationRequestForAssetCollectionWithTitle:TwinmeLocalizedString(@"application_name", nil)];
                } else {
                    albumRequest = [PHAssetCollectionChangeRequest changeRequestForAssetCollection:result.firstObject];
                }
                
                if (isVideo) {
                    PHAssetChangeRequest *createVideoRequest = [PHAssetChangeRequest creationRequestForAssetFromVideoAtFileURL:urlToSave];
                    [albumRequest addAssets:@[createVideoRequest.placeholderForCreatedAsset]];
                } else {
                    PHAssetChangeRequest *createImageRequest = [PHAssetChangeRequest creationRequestForAssetFromImageAtFileURL:urlToSave];
                    [albumRequest addAssets:@[createImageRequest.placeholderForCreatedAsset]];
                }
            } completionHandler:^(BOOL success, NSError *error) {
                if (success) {
                    dispatch_async(dispatch_get_main_queue(), successMessage);
                }
            }];
        } else {
            [[PHPhotoLibrary sharedPhotoLibrary] performChanges:^{
                if (isVideo) {
                    [PHAssetChangeRequest creationRequestForAssetFromVideoAtFileURL:urlToSave];
                } else {
                    [PHAssetChangeRequest creationRequestForAssetFromImageAtFileURL:urlToSave];
                }
            } completionHandler:^(BOOL success, NSError *error) {
                if (success) {
                    dispatch_sync(dispatch_get_main_queue(), successMessage);
                }
            }];
        }
    }
}

- (void)getVisibleItem {
    DDLogVerbose(@"%@ getVisibleItem", LOG_TAG);
    
    if (self.currentItemIndex < 0 || self.currentItemIndex >= self.items.count) {
        return;
    }
    
    self.currentItem = [self.items objectAtIndex:self.currentItemIndex];
}

- (NSInteger)getCurrentIndex {
    DDLogVerbose(@"%@ getCurrentIndex", LOG_TAG);
    
    CGPoint center = CGPointMake(CGRectGetMidX(self.mediaCollectionView.bounds), CGRectGetMidY(self.mediaCollectionView.bounds));
    NSIndexPath *indexPath = [self.mediaCollectionView indexPathForItemAtPoint:center];
    return indexPath ? indexPath.item : self.currentItemIndex;
}

- (void)updateCurrentItem:(BOOL)forceUpdate {
    DDLogVerbose(@"%@ updateCurrentItem", LOG_TAG);
    
    NSInteger lastIndex = self.currentItemIndex;
    self.currentItemIndex = [self getCurrentIndex];
    if (lastIndex == self.currentItemIndex && !forceUpdate) {
        return;
    }

    self.menuReactionView.hidden = YES;
    self.reactionDescriptorId = nil;
    
    if (self.currentItem && lastIndex != -1) {
        if (self.currentItem.type == ItemTypeVideo || self.currentItem.type == ItemTypePeerVideo) {
            FullScreenVideoCell *fullScreenVideoCell = (FullScreenVideoCell *)[self.mediaCollectionView cellForItemAtIndexPath:[NSIndexPath indexPathForRow:lastIndex inSection:0]];
            if ([fullScreenVideoCell isKindOfClass:[FullScreenVideoCell class]]) {
                [fullScreenVideoCell stopVideo];
            }
        }
    }
    
    [self getVisibleItem];
        
    if (self.currentItem) {
        if (self.currentItem.type == ItemTypeVideo || self.currentItem.type == ItemTypePeerVideo) {
            self.mediaCollectionView.isCurrentItemVideo = YES;
            FullScreenVideoCell *fullScreenVideoCell = (FullScreenVideoCell *)[self.mediaCollectionView cellForItemAtIndexPath:[NSIndexPath indexPathForRow:self.currentItemIndex inSection:0]];
            if ([fullScreenVideoCell isKindOfClass:[FullScreenVideoCell class]]) {
                [fullScreenVideoCell playVideoWithAudioSession:self.audioSessionManager isMuted:self.isMuted];
                self.videoItem = fullScreenVideoCell;
                self.mediaCollectionView.isVideoControlVisible = self.videoItem.isPlayerControlVisible;
            } else {
                self.startVideo = YES;
            }
            self.muteView.hidden = NO;
        } else {
            self.mediaCollectionView.isCurrentItemVideo = NO;
            self.muteView.hidden = YES;
        }
    }
}

- (void)openDeleteConfirmView:(UIImage *)avatar {
    DDLogVerbose(@"%@ openDeleteConfirmView", LOG_TAG);
    
    [self updateCurrentItem:NO];
    
    if (!self.currentItem) {
        return;
    }
    
    BOOL copyAllowed = YES;
    
    switch (self.currentItem.type) {
        case ItemTypePeerImage: {
            PeerImageItem *peerImageItem = (PeerImageItem *)self.currentItem;
            copyAllowed = peerImageItem.imageDescriptor.copyAllowed && peerImageItem.imageDescriptor.expireTimeout == 0;
            }
            break;
            
        case ItemTypePeerVideo: {
            PeerVideoItem *peerVideoItem = (PeerVideoItem *)self.currentItem;
            copyAllowed = peerVideoItem.videoDescriptor.copyAllowed && peerVideoItem.videoDescriptor.expireTimeout == 0;
            }
            break;
            
        default:
            break;
    }
    
    NSString *message = TwinmeLocalizedString(@"cleanup_view_delete_confirmation_message", nil);

    if (!copyAllowed) {
        message = TwinmeLocalizedString(@"application_operation_irreversible", nil);
    }

    DeleteConfirmView *deleteConfirmView = [[DeleteConfirmView alloc] init];
    deleteConfirmView.bottomSheetViewDelegate = self;
    deleteConfirmView.forceDarkMode = YES;
    deleteConfirmView.deleteConfirmType = DeleteConfirmTypeFile;
    [deleteConfirmView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil) message:message avatar:nil icon:nil];
   
    [self.view addSubview:deleteConfirmView];
    [deleteConfirmView showConfirmView];
}

@end
