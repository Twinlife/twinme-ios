/*
 *  Copyright (c) 2025-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>
#import <math.h>

#import <Twinlife/TLConversationService.h>
#import <Twinme/TLTwinmeAttributes.h>

#import <TwinmeCommon/ConversationViewController.h>

#import "MediasItemCell.h"
#import "MediasItem.h"
#import "ImageItem.h"
#import "VideoItem.h"

#import <TwinmeCommon/AnnotationCell.h>
#import <TwinmeCommon/AnnotationCountCell.h>

#import <TwinmeCommon/AsyncImageLoader.h>
#import <TwinmeCommon/AsyncVideoLoader.h>
#import <TwinmeCommon/Design.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_THUMBNAIL_WIDTH = 250.f;
static CGFloat DESIGN_THUMBNAIL_HEIGHT = 450.f;
static CGFloat DESIGN_CORNER_RADIUS = 12.f;
static CGFloat DESIGN_BORDER_WIDTH = 4.f;
static CGFloat DESIGN_SPACE_BETWEEN_IMAGE = 20.f;
static CGFloat DESIGN_GROUPED_OFFSET_X = 10.f;
static CGFloat DESIGN_GROUPED_OFFSET_Y = 16.f;
static CGFloat DESIGN_ROTATION = 0.06f;

static NSString *ANNOTATION_CELL_IDENTIFIER = @"AnnotationCellIdentifier";
static NSString *ANNOTATION_COUNT_CELL_IDENTIFIER = @"AnnotationCountCellIdentifier";

@interface MediasItemCell () <UICollectionViewDelegate, UICollectionViewDataSource, AnnotationActionDelegate>

@property (weak, nonatomic) IBOutlet UIImageView *firstMediaThumbnailView;
@property (weak, nonatomic) IBOutlet UIImageView *middleMediaThumbnailView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *thumbnailContainerWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *thumbnailContainerHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *lastMediaThumbnailView;
@property (weak, nonatomic) IBOutlet UIView *thumbnailContainerView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *thumbnailContainerTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *thumbnailContainerBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *thumbnailContainerTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *countViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *countView;
@property (weak, nonatomic) IBOutlet UILabel *countLabel;
@property (weak, nonatomic) IBOutlet UIView *contentDeleteView;
@property (weak, nonatomic) IBOutlet UIImageView *stateImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *stateImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *stateImageViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *stateImageViewBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *annotationCollectionViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *annotationCollectionViewWidthConstraint;
@property (weak, nonatomic) IBOutlet UICollectionView *annotationCollectionView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *checkMarkViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *checkMarkViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIView *checkMarkView;
@property (weak, nonatomic) IBOutlet UIImageView *checkMarkImageView;
@property (weak, nonatomic) IBOutlet UIView *overlayView;

@property (nonatomic) NSUInteger mediaCount;
@property (nonatomic) NSObject <AsyncLoader> *firstThumbnailLoader;
@property (nonatomic) NSObject <AsyncLoader> *middleThumbnailLoader;
@property (nonatomic) NSObject <AsyncLoader> *lastThumbnailLoader;
@property (nonatomic) NSMutableArray <TLFileDescriptor *> *descriptors;
@property (nonatomic) NSArray<NSLayoutConstraint *> *thumbnailPositionConstraints;
@property (nonatomic) NSArray<NSLayoutConstraint *> *thumbnailWidthConstraints;
@property (nonatomic) NSArray<NSLayoutConstraint *> *thumbnailHeightConstraints;
@property (nonatomic) NSArray<UIView *> *thumbnailShadowViews;
@property (nonatomic) UILongPressGestureRecognizer *longPressGesture;

@end

#undef LOG_TAG
#define LOG_TAG @"MediasItemCell"

@implementation MediasItemCell

- (void)awakeFromNib {
    DDLogVerbose(@"%@ awakeFromNib", LOG_TAG);
    [super awakeFromNib];

    self.selectionStyle = UITableViewCellSelectionStyleNone;
    self.backgroundColor = [UIColor clearColor];
    
    self.userInteractionEnabled = YES;
    self.contentView.userInteractionEnabled = YES;
    self.thumbnailContainerView.userInteractionEnabled = YES;
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    
    UITapGestureRecognizer *tapContentGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTouchUpInsideContentView:)];
    [self.contentView addGestureRecognizer:tapContentGesture];
    
    
    self.thumbnailContainerTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.thumbnailContainerBottomConstraint.constant *= Design.HEIGHT_RATIO;
    self.thumbnailContainerTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.longPressGesture = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(onLongPressInsideContent:)];
    self.longPressGesture.delegate = self;
    [self.thumbnailContainerView addGestureRecognizer:self.longPressGesture];
    [tapContentGesture requireGestureRecognizerToFail:self.longPressGesture];
    
    [self initThumbnailViews];

    self.countViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.countView.clipsToBounds = YES;
    
    self.countView.layer.cornerRadius = self.countViewHeightConstraint.constant * 0.5f;
    self.countView.layer.borderWidth = DESIGN_BORDER_WIDTH;
    self.countView.layer.borderColor = [UIColor whiteColor].CGColor;
    self.countView.backgroundColor = Design.MAIN_COLOR;
    
    self.countLabel.font = Design.FONT_MEDIUM34;
    self.countLabel.textColor = [UIColor whiteColor];
    
    self.annotationCollectionViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.annotationCollectionViewWidthConstraint.constant *= Design.WIDTH_RATIO;
        
    UICollectionViewFlowLayout* viewFlowLayout = [[UICollectionViewFlowLayout alloc] init];
    [viewFlowLayout setScrollDirection:UICollectionViewScrollDirectionHorizontal];
    [viewFlowLayout setMinimumInteritemSpacing:0];
    [viewFlowLayout setMinimumLineSpacing:0];
    [viewFlowLayout setItemSize:CGSizeMake(Design.ANNOTATION_CELL_WIDTH_NORMAL, self.annotationCollectionViewHeightConstraint.constant)];
    
    [self.annotationCollectionView setCollectionViewLayout:viewFlowLayout];
    self.annotationCollectionView.dataSource = self;
    self.annotationCollectionView.delegate = self;
    self.annotationCollectionView.backgroundColor = [UIColor clearColor];
    [self.annotationCollectionView registerNib:[UINib nibWithNibName:@"AnnotationCell" bundle:nil] forCellWithReuseIdentifier:ANNOTATION_CELL_IDENTIFIER];
    [self.annotationCollectionView registerNib:[UINib nibWithNibName:@"AnnotationCountCell" bundle:nil] forCellWithReuseIdentifier:ANNOTATION_COUNT_CELL_IDENTIFIER];
    
    self.stateImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.stateImageViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.stateImageViewBottomConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.stateImageView.layer.cornerRadius = self.stateImageViewHeightConstraint.constant * 0.5f;
    self.stateImageView.clipsToBounds = YES;
    
    self.overlayView.hidden = YES;
    self.overlayView.backgroundColor = Design.BACKGROUND_COLOR_WHITE_OPACITY85;
    
    CGFloat checkMarkViewHeightConstraintConstant = self.checkMarkViewHeightConstraint.constant * Design.HEIGHT_RATIO;
    CGFloat roundedCheckMarkViewHeightConstraintConstant = ((int) (roundf(checkMarkViewHeightConstraintConstant / 2))) * 2;
         
    self.checkMarkViewHeightConstraint.constant = roundedCheckMarkViewHeightConstraintConstant;
    self.checkMarkViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    
    CALayer *checkMarkViewLayer = self.checkMarkView.layer;
    checkMarkViewLayer.cornerRadius = self.checkMarkViewHeightConstraint.constant * 0.5;
    checkMarkViewLayer.borderWidth = Design.CHECKMARK_BORDER_WIDTH;
    checkMarkViewLayer.borderColor = Design.CHECKMARK_BORDER_COLOR.CGColor;
    
    self.checkMarkView.clipsToBounds = YES;
    self.checkMarkView.hidden = YES;
    self.checkMarkView.backgroundColor = [UIColor whiteColor];
    self.checkMarkImageView.tintColor = Design.MAIN_COLOR;
}

- (void)prepareForReuse {
    DDLogVerbose(@"%@ prepareForReuse", LOG_TAG);
    [super prepareForReuse];
    
    [self cancelLoader:self.firstThumbnailLoader];
    [self cancelLoader:self.middleThumbnailLoader];
    [self cancelLoader:self.lastThumbnailLoader];
    
    self.firstThumbnailLoader = nil;
    self.middleThumbnailLoader = nil;
    self.lastThumbnailLoader = nil;

    self.firstMediaThumbnailView.image = nil;
    self.middleMediaThumbnailView.image = nil;
    self.lastMediaThumbnailView.image = nil;

    self.countView.hidden = YES;
    self.mediaCount = 0;
}

- (void)updateThumbnailViews:(NSArray<Item *> *)items {
    DDLogVerbose(@"%@ updateThumbnailViews: %@", LOG_TAG, items);

    [NSLayoutConstraint deactivateConstraints:self.thumbnailPositionConstraints];

    CGFloat spacing = DESIGN_SPACE_BETWEEN_IMAGE * Design.WIDTH_RATIO;
    CGFloat groupedOffsetX = DESIGN_GROUPED_OFFSET_X * Design.WIDTH_RATIO;
    CGFloat groupedOffsetY = DESIGN_GROUPED_OFFSET_Y * Design.HEIGHT_RATIO;
    BOOL isGrouped = self.mediaCount >= 3;
    NSArray<UIImageView *> *thumbnailViews = @[self.firstMediaThumbnailView, self.middleMediaThumbnailView, self.lastMediaThumbnailView];
    NSMutableArray<NSLayoutConstraint *> *constraints = [NSMutableArray array];
    CGFloat nextX = 0;
    CGFloat minX = CGFLOAT_MAX;
    CGFloat minY = CGFLOAT_MAX;
    CGFloat maxX = -CGFLOAT_MAX;
    CGFloat maxY = -CGFLOAT_MAX;
    CGFloat shadowExtent = 2.f * Design.SHADOW_RADIUS;
    CGSize shadowOffset = Design.SHADOW_OFFSET;

    for (NSUInteger index = 0; index < thumbnailViews.count; index++) {
        UIImageView *thumbnailView = thumbnailViews[index];
        BOOL landscape = NO;
        if (index < items.count) {
            Item *media = items[index];
            if ([media isKindOfClass:[ImageItem class]]) {
                TLImageDescriptor *descriptor = ((ImageItem *)media).imageDescriptor;
                landscape = descriptor && descriptor.width >= descriptor.height;
            } else if ([media isKindOfClass:[VideoItem class]]) {
                TLVideoDescriptor *descriptor = ((VideoItem *)media).videoDescriptor;
                landscape = descriptor && descriptor.width >= descriptor.height;
            }
        }
        CGFloat width = (landscape ? DESIGN_THUMBNAIL_HEIGHT : DESIGN_THUMBNAIL_WIDTH) * Design.WIDTH_RATIO;
        CGFloat height = (landscape ? DESIGN_THUMBNAIL_WIDTH : DESIGN_THUMBNAIL_HEIGHT) * Design.HEIGHT_RATIO;
        self.thumbnailWidthConstraints[index].constant = width;
        self.thumbnailHeightConstraints[index].constant = height;
        
        //hide shadow view if there is no media for this index
        UIView *shadowView = self.thumbnailShadowViews[index];
        shadowView.hidden = index >= items.count;
        shadowView.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, width, height) cornerRadius:DESIGN_CORNER_RADIUS].CGPath;
        
        CGFloat rotation = 0;
        if (isGrouped) {
            if (index == 0) {
                rotation = -DESIGN_ROTATION;
            } else if (index == 2) {
                rotation = DESIGN_ROTATION;
            }
        }
        
        thumbnailView.transform = CGAffineTransformMakeRotation(rotation);
        shadowView.transform = thumbnailView.transform;

        CGFloat x = isGrouped ? index * groupedOffsetX : nextX;
        CGFloat y = isGrouped ? index * groupedOffsetY : 0;
        
        // For each thumbnail, add two constraints in this order: leading and top.
        // The indices are therefore `2 * index` for the horizontal position and `2 * index + 1` for the vertical position.
        [constraints addObject:[thumbnailView.leadingAnchor constraintEqualToAnchor:self.thumbnailContainerView.leadingAnchor constant:x]];
        [constraints addObject:[thumbnailView.topAnchor constraintEqualToAnchor:self.thumbnailContainerView.topAnchor constant:y]];
        
        // Calculates space occupied by a thumbnail after rotation, and then by its shadow. Repeats for each thumbnail to determine the dimensions required for thumbnailContainerView.
        if (index < MIN(items.count, 3)) {
            CGFloat halfWidth = (fabs(cos(rotation)) * width + fabs(sin(rotation)) * height) * 0.5f;
            CGFloat halfHeight = (fabs(sin(rotation)) * width + fabs(cos(rotation)) * height) * 0.5f;
            CGFloat imageMinX = x + width * 0.5f - halfWidth;
            CGFloat imageMaxX = x + width * 0.5f + halfWidth;
            CGFloat imageMinY = y + height * 0.5f - halfHeight;
            CGFloat imageMaxY = y + height * 0.5f + halfHeight;
            CGFloat offsetX = cos(rotation) * shadowOffset.width - sin(rotation) * shadowOffset.height;
            CGFloat offsetY = sin(rotation) * shadowOffset.width + cos(rotation) * shadowOffset.height;
            minX = MIN(minX, MIN(imageMinX, imageMinX + offsetX - shadowExtent));
            minY = MIN(minY, MIN(imageMinY, imageMinY + offsetY - shadowExtent));
            maxX = MAX(maxX, MAX(imageMaxX, imageMaxX + offsetX + shadowExtent));
            maxY = MAX(maxY, MAX(imageMaxY, imageMaxY + offsetY + shadowExtent));
            nextX = x + width + spacing;
        }
    }
    if (items.count > 0) {
        // By subtracting `minX` and `minY`, all thumbnailView are shifted together so that the leftmost and topmost boundary (include shadow) aligns with thumbnailContainerView origin
        for (NSUInteger index = 0; index < thumbnailViews.count; index++) {
            constraints[2 * index].constant -= minX;
            constraints[2 * index + 1].constant -= minY;
        }
    }
    self.thumbnailPositionConstraints = constraints;
    [NSLayoutConstraint activateConstraints:constraints];

    self.thumbnailContainerWidthConstraint.constant = items.count > 0 ? maxX - minX : 0;
    self.thumbnailContainerHeightConstraint.constant = items.count > 0 ? maxY - minY : 0;
}

- (void)bindWithItem:(Item *)item conversationViewController:(ConversationViewController *)conversationViewController asyncManager:(AsyncManager *)asyncManager {
    DDLogVerbose(@"%@ bindWithItem: %@ conversationViewController: %@ asyncManager: %@", LOG_TAG, item, conversationViewController, asyncManager);
    
    [super bindWithItem:item conversationViewController:conversationViewController];
    
    NSArray<Item *> *items = ((MediasItem *)item).items;

    CGFloat topMargin = [conversationViewController getTopMarginWithMask:item.corners & ITEM_TOP_RIGHT item:item];
    self.thumbnailContainerTopConstraint.constant = topMargin;
    self.thumbnailContainerBottomConstraint.constant = -[conversationViewController getBottomMarginWithMask:item.corners & ITEM_BOTTOM_RIGHT item:item];

    self.mediaCount = items.count;
    
    if (items.count > 3) {
        self.countView.hidden = NO;
        NSInteger additionalCount = items.count - 3;
        self.countLabel.text = [NSString stringWithFormat:@"+%lu", additionalCount];
    } else {
        self.countView.hidden = YES;
    }
    
    self.firstMediaThumbnailView.hidden = self.mediaCount == 0;
    self.middleMediaThumbnailView.hidden = self.mediaCount < 2;
    self.lastMediaThumbnailView.hidden = self.mediaCount < 3;
    
    if (self.mediaCount == 1) {
        self.firstThumbnailLoader = [self loadItem:self.firstMediaThumbnailView item:items[0] asyncLoader:self.firstThumbnailLoader asyncManager:asyncManager];
    } else if (self.mediaCount == 2) {
        self.firstThumbnailLoader = [self loadItem:self.firstMediaThumbnailView item:items[0] asyncLoader:self.firstThumbnailLoader asyncManager:asyncManager];
        self.middleThumbnailLoader = [self loadItem:self.middleMediaThumbnailView item:items[1] asyncLoader:self.middleThumbnailLoader asyncManager:asyncManager];
    } else if (self.mediaCount >= 3) {
        self.firstThumbnailLoader = [self loadItem:self.firstMediaThumbnailView item:items[0] asyncLoader:self.firstThumbnailLoader asyncManager:asyncManager];
        self.middleThumbnailLoader = [self loadItem:self.middleMediaThumbnailView item:items[1] asyncLoader:self.middleThumbnailLoader asyncManager:asyncManager];
        self.lastThumbnailLoader = [self loadItem:self.lastMediaThumbnailView item:items[2] asyncLoader:self.lastThumbnailLoader asyncManager:asyncManager];
    }
            
    [self updateThumbnailViews:items];
    
    self.stateImageView.backgroundColor = [UIColor clearColor];

    int corners = item.corners;
    switch (self.item.state) {
        case ItemStateDefault:
            self.stateImageView.hidden = YES;
            [self.stateImageView.layer removeAllAnimations];
            self.stateImageView.image = nil;
            break;
        
        case ItemStateSending:
            corners &= ~ITEM_BOTTOM_RIGHT;
            self.stateImageView.hidden = NO;
            [self.stateImageView.layer removeAllAnimations];
            self.stateImageView.image = [UIImage imageNamed:@"ItemStateSending"];
            break;
        
        case ItemStateReceived:
            corners &= ~ITEM_BOTTOM_RIGHT;
            self.stateImageView.hidden = NO;
            [self.stateImageView.layer removeAllAnimations];
            self.stateImageView.image = [UIImage imageNamed:@"ItemStateReceived"];
            break;
        
        case ItemStateRead:
        case ItemStatePeerDeleted:
            corners &= ~ITEM_BOTTOM_RIGHT;
            self.stateImageView.hidden = NO;
            [self.stateImageView.layer removeAllAnimations];
            self.stateImageView.image = [conversationViewController getContactAvatarWithUUID:[item peerTwincodeOutboundId]];
            if ([self.stateImageView.image isEqual:[TLTwinmeAttributes DEFAULT_GROUP_AVATAR]]) {
                self.stateImageView.backgroundColor = Design.GREY_ITEM;
            }
            break;
        
        case ItemStateNotSent:
            corners &= ~ITEM_BOTTOM_RIGHT;
            self.stateImageView.hidden = NO;
            [self.stateImageView.layer removeAllAnimations];
            self.stateImageView.image = [UIImage imageNamed:@"ItemStateNotSent"];
                
            break;
        
        case ItemStateDeleted:
            corners &= ~ITEM_BOTTOM_RIGHT;
            self.stateImageView.hidden = NO;
            [self.stateImageView.layer removeAllAnimations];
            self.stateImageView.image = [UIImage imageNamed:@"ItemStateDeleted"];
            break;
        
        case ItemStateBothDeleted:
            corners &= ~ITEM_BOTTOM_RIGHT;
            self.stateImageView.hidden = NO;
            [self.stateImageView.layer removeAllAnimations];
            self.stateImageView.image = [UIImage imageNamed:@"ItemStateDeleted"];
            self.contentDeleteView.hidden = NO;
            if (self.item.deleteProgress == 0) {
                [self.item startDeleteItem];
            }
            [self startDeleteAnimation];
            break;
    }
    
    if ([conversationViewController isMenuOpen]) {
        self.overlayView.hidden = NO;
        [self.contentView bringSubviewToFront:self.overlayView];
        Item *selectedItem = [conversationViewController getSelectedItem];
        if ([selectedItem.descriptorId isEqual:self.item.descriptorId]) {
            [self.contentView bringSubviewToFront:self.thumbnailContainerView];
            [self.contentView bringSubviewToFront:self.annotationCollectionView];
        }
    } else {
        self.overlayView.hidden = YES;
        [self.contentView bringSubviewToFront:self.contentDeleteView];
    }
    
    self.checkMarkView.hidden = !self.isSelectItemMode;
    self.checkMarkImageView.hidden = !item.selected;
        
    [self setNeedsDisplay];
}

#pragma mark - UICollectionViewDataSource

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    DDLogVerbose(@"%@ numberOfSectionsInCollectionView: %@", LOG_TAG, collectionView);
    
    return self.item.forwarded ? 2:1;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ numberOfItemsInSection: %ld", LOG_TAG, collectionView, (long)section);
    
    if (self.item.forwarded && section == 1) {
        return 1;
    }
    return self.item.likeDescriptorAnnotations.count;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ sizeForItemAtIndexPath: %@", LOG_TAG, collectionView, collectionViewLayout, indexPath);
    
    if (self.item.forwarded && indexPath.section == 1) {
        return CGSizeMake(Design.ANNOTATION_CELL_WIDTH_NORMAL, self.annotationCollectionViewHeightConstraint.constant);
    }

    if (indexPath.row < self.item.likeDescriptorAnnotations.count) {
        AnnotationWithCount *annotation = [self.item.likeDescriptorAnnotations objectAtIndex:indexPath.row];
        return CGSizeMake([self annotationWidth:annotation], self.annotationCollectionViewHeightConstraint.constant);
    }
    
    return CGSizeZero;
}

- (CGFloat)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout minimumLineSpacingForSectionAtIndex:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ minimumLineSpacingForSectionAtIndex: %ld", LOG_TAG, collectionView, collectionViewLayout, (long)section);
    
    return 0;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(nonnull UICollectionViewLayout *)collectionViewLayout referenceSizeForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ referenceSizeForHeaderInSection: %ld", LOG_TAG, collectionView, collectionViewLayout, (long)section);
    
    return CGSizeMake(0, 0);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(nonnull NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ cellForItemAtIndexPath: %@", LOG_TAG, collectionView, indexPath);
    
    if (self.item.forwarded && indexPath.section == 1) {
        AnnotationCell *annotationCell = [collectionView dequeueReusableCellWithReuseIdentifier:ANNOTATION_CELL_IDENTIFIER forIndexPath:indexPath];
        [annotationCell bindWithForwardedAnnotation:NO];
        return annotationCell;
    } else if (indexPath.row < self.item.likeDescriptorAnnotations.count) {
        AnnotationWithCount *descriptorAnnotation = [self.item.likeDescriptorAnnotations objectAtIndex:indexPath.row];

        if (descriptorAnnotation.count == 1) {
            AnnotationCell *annotationCell = [collectionView dequeueReusableCellWithReuseIdentifier:ANNOTATION_CELL_IDENTIFIER forIndexPath:indexPath];
            annotationCell.annotationActionDelegate = self;
            [annotationCell bindWithAnnotation:descriptorAnnotation.annotation descriptorId:self.item.descriptorId isPeerItem:NO];
            return annotationCell;
        } else {
            AnnotationCountCell *annotationCountCell = [collectionView dequeueReusableCellWithReuseIdentifier:ANNOTATION_COUNT_CELL_IDENTIFIER forIndexPath:indexPath];
            annotationCountCell.annotationActionDelegate = self;
            [annotationCountCell bindWithAnnotation:descriptorAnnotation.annotation count:descriptorAnnotation.count descriptorId:self.item.descriptorId isPeerItem:NO];
            return annotationCountCell;
        }
    } else {
        return [collectionView dequeueReusableCellWithReuseIdentifier:ANNOTATION_CELL_IDENTIFIER forIndexPath:indexPath];
    }
}


#pragma mark - IBActions

- (void)onTouchUpInsideImage:(UITapGestureRecognizer *)tapGesture {
    DDLogVerbose(@"%@ onTouchUpInsideImage: %@", LOG_TAG, tapGesture);
    
    if (self.isSelectItemMode) {
        if ([self.selectItemDelegate respondsToSelector:@selector(didSelectItem:)]) {
            [self.selectItemDelegate didSelectItem:self.item];
        }
        return;
    }
    
    NSArray<Item *> *items = ((MediasItem *)self.item).items;
    Item *media;
    if ([tapGesture.view isEqual:self.middleMediaThumbnailView] && items.count >= 2) {
        media = items[1];
    } else if ([tapGesture.view isEqual:self.lastMediaThumbnailView] && items.count >= 3) {
        media = items[2];
    } else if (items.count >= 1) {
        media = items.firstObject;
    }
    
    if (!media) {
        return;
    }
    
    TLImageDescriptor *imageDescriptor = nil;
    TLVideoDescriptor *videoDescriptor = nil;
    UIImageView *thumbnailView = (UIImageView *)tapGesture.view;
    
    if ([media isKindOfClass:[ImageItem class]]) {
        ImageItem *imageItem = (ImageItem *)media;
        imageDescriptor = imageItem.imageDescriptor;
    } else if ([media isKindOfClass:[VideoItem class]]) {
        VideoItem *videoItem = (VideoItem *)media;
        videoDescriptor = videoItem.videoDescriptor;
    }
    
    if (![self.item isDeletedItem] && thumbnailView.image && imageDescriptor && [self.imageActionDelegate respondsToSelector:@selector(fullscreenImageWithImageDescriptor:thumbnail:isPeerItem:)]) {
        [self.imageActionDelegate fullscreenImageWithImageDescriptor:imageDescriptor thumbnail:thumbnailView.image isPeerItem:NO];
    } else if (![self.item isDeletedItem] && videoDescriptor && [self.videoActionDelegate respondsToSelector:@selector(fullscreenVideoWithVideoDescriptor:)]) {
        [self.videoActionDelegate fullscreenVideoWithVideoDescriptor:videoDescriptor];
    }
}

- (void)onLongPressInsideContent:(UILongPressGestureRecognizer *)longPressGesture {
    DDLogVerbose(@"%@ onLongPressInsideContent: %@", LOG_TAG, longPressGesture);
    
    if (longPressGesture.state == UIGestureRecognizerStateBegan && [self.menuActionDelegate respondsToSelector:@selector(openMenu:)]) {
        [self.menuActionDelegate openMenu:self.item];
    }
}

- (void)onTouchUpInsideContentView:(UITapGestureRecognizer *)tapGesture {
    DDLogVerbose(@"%@ onTouchUpInsideContentView: %@", LOG_TAG, tapGesture);
    
    if (self.isSelectItemMode) {
        if ([self.selectItemDelegate respondsToSelector:@selector(didSelectItem:)]) {
            [self.selectItemDelegate didSelectItem:self.item];
        }
    } else {
        if ([self.menuActionDelegate respondsToSelector:@selector(closeMenu)]) {
            [self.menuActionDelegate closeMenu];
        }
    }
}

- (void)didTapAnnotation:(TLDescriptorId *)descriptorId {
    DDLogVerbose(@"%@ didTapAnnotation: %@", LOG_TAG, descriptorId);
    
    if ([self.reactionViewDelegate respondsToSelector:@selector(openAnnotationViewWithDescriptorId:)]) {
        [self.reactionViewDelegate openAnnotationViewWithDescriptorId:self.item.descriptorId];
    }
}

- (NSObject<AsyncLoader> *)loadItem:(UIImageView *)mediaThumbnailView item:(Item *)media asyncLoader:(NSObject<AsyncLoader> *)asyncLoader asyncManager:(AsyncManager *)asyncManager {
    DDLogVerbose(@"%@ loadItem: %@ media: %@ asyncLoader: %@ asyncManager: %@", LOG_TAG, mediaThumbnailView, media, asyncLoader, asyncManager);
    
    TLImageDescriptor *imageDescriptor = nil;
    TLVideoDescriptor *videoDescriptor = nil;
    if ([media isKindOfClass:[ImageItem class]]) {
        imageDescriptor = ((ImageItem *)media).imageDescriptor;
    } else if ([media isKindOfClass:[VideoItem class]]) {
        videoDescriptor = ((VideoItem *)media).videoDescriptor;
    }
 
    if (asyncLoader) {
        if ([asyncLoader isKindOfClass:[AsyncImageLoader class]]) {
            mediaThumbnailView.image = ((AsyncImageLoader *)asyncLoader).image;
        } else if ([asyncLoader isKindOfClass:[AsyncVideoLoader class]]) {
            mediaThumbnailView.image = ((AsyncVideoLoader *)asyncLoader).image;
        }
        return asyncLoader;
    }
    
    
    CGFloat thumbnailWidth = DESIGN_THUMBNAIL_WIDTH * Design.WIDTH_RATIO;
    CGFloat thumbnailHeight = DESIGN_THUMBNAIL_HEIGHT * Design.HEIGHT_RATIO;
    CGSize size = CGSizeMake(thumbnailWidth, thumbnailHeight);

    if (imageDescriptor) {
        AsyncImageLoader *imageLoader = [[AsyncImageLoader alloc] initWithItem:self.item imageDescriptor:imageDescriptor size:size];
        mediaThumbnailView.image = imageLoader.image;
        asyncLoader = imageLoader;
        if (!imageLoader.image && asyncManager) {
            [asyncManager addItemWithAsyncLoader:imageLoader];
        }
    } else if (videoDescriptor) {
        AsyncVideoLoader *videoLoader = [[AsyncVideoLoader alloc] initWithItem:self.item videoDescriptor:videoDescriptor size:size];
        mediaThumbnailView.image = videoLoader.image;
        asyncLoader = videoLoader;
        if (!videoLoader.image && asyncManager) {
            [asyncManager addItemWithAsyncLoader:videoLoader];
        }
    }
    return asyncLoader;
}

- (void)cancelLoader:(NSObject <AsyncLoader> *)asyncLoader {
    DDLogVerbose(@"%@ cancelLoader: %@", LOG_TAG, asyncLoader);
    
    if (asyncLoader) {
        if ([asyncLoader isKindOfClass:[AsyncImageLoader class]]) {
            AsyncImageLoader *loader = (AsyncImageLoader *)asyncLoader;
            [loader cancel];
        } else if ([asyncLoader isKindOfClass:[AsyncVideoLoader class]]) {
            AsyncVideoLoader *loader = (AsyncVideoLoader *)asyncLoader;
            [loader cancel];
        }
        asyncLoader = nil;
    }
}

- (void)initThumbnailViews {
    DDLogVerbose(@"%@ initThumbnailViews", LOG_TAG);
    
    CGFloat thumbnailWidth = DESIGN_THUMBNAIL_WIDTH * Design.WIDTH_RATIO;
    CGFloat thumbnailHeight = DESIGN_THUMBNAIL_HEIGHT * Design.HEIGHT_RATIO;
    NSMutableArray<NSLayoutConstraint *> *widthConstraints = [NSMutableArray array];
    NSMutableArray<NSLayoutConstraint *> *heightConstraints = [NSMutableArray array];
    NSMutableArray<UIView *> *shadowViews = [NSMutableArray array];
    for (UIImageView *thumbnailView in @[self.firstMediaThumbnailView, self.middleMediaThumbnailView, self.lastMediaThumbnailView]) {
        thumbnailView.userInteractionEnabled = YES;
        thumbnailView.isAccessibilityElement = YES;
        thumbnailView.translatesAutoresizingMaskIntoConstraints = NO;
        thumbnailView.contentMode = UIViewContentModeScaleAspectFill;
        thumbnailView.backgroundColor = Design.LIGHT_GREY_BACKGROUND_COLOR;
        thumbnailView.layer.cornerRadius = DESIGN_CORNER_RADIUS;
        thumbnailView.layer.borderWidth = DESIGN_BORDER_WIDTH;
        thumbnailView.layer.borderColor = [UIColor whiteColor].CGColor;
        thumbnailView.clipsToBounds = YES;
        
        UITapGestureRecognizer *tapGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTouchUpInsideImage:)];
        [thumbnailView addGestureRecognizer:tapGesture];
        [tapGesture requireGestureRecognizerToFail:self.longPressGesture];

        UIView *shadowView = [[UIView alloc] initWithFrame:CGRectZero];
        shadowView.translatesAutoresizingMaskIntoConstraints = NO;
        shadowView.backgroundColor = UIColor.whiteColor;
        shadowView.layer.cornerRadius = DESIGN_CORNER_RADIUS;
        shadowView.layer.shadowColor = UIColor.blackColor.CGColor;
        shadowView.layer.shadowOpacity = Design.SHADOW_OPACITY;
        shadowView.layer.shadowRadius = Design.SHADOW_RADIUS;
        shadowView.layer.shadowOffset = Design.SHADOW_OFFSET;
        [self.thumbnailContainerView insertSubview:shadowView belowSubview:thumbnailView];
        [NSLayoutConstraint activateConstraints:@[
            [shadowView.leadingAnchor constraintEqualToAnchor:thumbnailView.leadingAnchor],
            [shadowView.topAnchor constraintEqualToAnchor:thumbnailView.topAnchor],
            [shadowView.widthAnchor constraintEqualToAnchor:thumbnailView.widthAnchor],
            [shadowView.heightAnchor constraintEqualToAnchor:thumbnailView.heightAnchor]
        ]];
        [shadowViews addObject:shadowView];
        [widthConstraints addObject:[thumbnailView.widthAnchor constraintEqualToConstant:thumbnailWidth]];
        [heightConstraints addObject:[thumbnailView.heightAnchor constraintEqualToConstant:thumbnailHeight]];
    }
    self.thumbnailShadowViews = shadowViews;
    self.thumbnailWidthConstraints = widthConstraints;
    self.thumbnailHeightConstraints = heightConstraints;
    [NSLayoutConstraint activateConstraints:widthConstraints];
    [NSLayoutConstraint activateConstraints:heightConstraints];
}

@end
