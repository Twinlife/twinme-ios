/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "FullScreenVideoCell.h"

#import "FullScreenMediaViewController.h"

#import <AVKit/AVKit.h>

#import <Twinlife/TLConversationService.h>

#import <TwinmeCommon/AudioPlayerManager.h>
#import <TwinmeCommon/Utils.h>
#import "VideoItem.h"
#import "PeerVideoItem.h"
#import <TwinmeCommon/Item.h>
#import <TwinmeCommon/ItemCell.h>
#import <TwinmeCommon/AnnotationCell.h>
#import <TwinmeCommon/AnnotationCountCell.h>
#import "UIPreviewMedia.h"

#import <Utils/NSString+Utils.h>

#import <TwinmeCommon/Design.h>
#import "UIView+GradientBackgroundColor.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static UIColor *DESIGN_BAR_COLOR;
static NSArray* DESIGN_BACKGROUND_GRADIENT_COLORS_BLACK;

static const CGFloat DESIGN_ACTION_PREVIEW_HEIGHT = 420;
static const CGFloat DESIGN_ACTION_CONTAINER_INSET = 40;
static const CGFloat DESIGN_ACTION_CONTAINER_RADIUS = 24;
static NSString *ANNOTATION_CELL_IDENTIFIER = @"AnnotationCellIdentifier";
static NSString *ANNOTATION_COUNT_CELL_IDENTIFIER = @"AnnotationCountCellIdentifier";

//
// Interface: FullScreenVideoCell ()
//

@interface FullScreenVideoCell ()<UICollectionViewDataSource, UICollectionViewDelegateFlowLayout,
    AnnotationActionDelegate>

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *annotationCollectionViewBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *annotationCollectionViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *annotationCollectionViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *annotationCollectionViewWidthConstraint;
@property (weak, nonatomic) IBOutlet UICollectionView *annotationCollectionView;

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *actionViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *actionView;
@property (weak, nonatomic) IBOutlet UIView *actionContainerView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *actionContainerLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *actionContainerTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *playViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *playViewBottomConstraint;
@property (weak, nonatomic) IBOutlet UIView *playView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *playImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *playImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *videoTimerLabelTopConstraint;
@property (weak, nonatomic) IBOutlet UILabel *videoTimerLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *videoDurationLabelTopConstraint;
@property (weak, nonatomic) IBOutlet UILabel *videoDurationLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *messageLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *messageLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet UILabel *messageLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sliderTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sliderHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sliderLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sliderTrailingConstraint;
@property (weak, nonatomic) IBOutlet UISlider *slider;

@property (nonatomic) AVPlayer *videoPlayer;
@property (nonatomic) AVPlayerLayer *playerLayer;
@property id<NSObject> timeObserverToken;

@property (nonatomic) TLVideoDescriptor *videoDescriptor;
@property (nonatomic) AudioSessionManager *audioSessionManager;
@property (nonatomic) BOOL playbackRequested;
@property (nonatomic, nullable) Item *item;
@property (nonatomic) BOOL annotationsHidden;

@end

//
// Implementation: FullScreenVideoCell
//

#undef LOG_TAG
#define LOG_TAG @"FullScreenVideoCell"

@implementation FullScreenVideoCell

+ (void)initialize {

    DESIGN_BAR_COLOR = [UIColor colorWithRed:111./255. green:111./255. blue:111./255. alpha:1];
    
    UIColor* black1 = [UIColor colorWithRed:0/255. green:0/255. blue:0/255. alpha:0];
    UIColor* black2 = [UIColor colorWithRed:0/255. green:0/255. blue:0/255. alpha:0.58];
    DESIGN_BACKGROUND_GRADIENT_COLORS_BLACK = @[(id)black1.CGColor, (id)black2.CGColor];
}

- (void)awakeFromNib {
    DDLogVerbose(@"%@ awakeFromNib", LOG_TAG);
    
    [super awakeFromNib];
    
    UITapGestureRecognizer *tapContentGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTouchUpInsideContentView:)];
    tapContentGesture.cancelsTouchesInView = NO;
    [self.contentView addGestureRecognizer:tapContentGesture];
    
    self.actionViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.actionView.backgroundColor = [UIColor clearColor];
    self.actionContainerLeadingConstraint.constant = DESIGN_ACTION_CONTAINER_INSET * Design.WIDTH_RATIO;
    self.actionContainerTrailingConstraint.constant = DESIGN_ACTION_CONTAINER_INSET * Design.WIDTH_RATIO;
    self.actionContainerView.clipsToBounds = YES;

    if (@available(iOS 26.0, *)) {
        self.actionContainerView.backgroundColor = [UIColor clearColor];
        UIVisualEffect *actionContainerEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *actionEffectView = [[UIVisualEffectView alloc] initWithEffect:actionContainerEffect];
        actionEffectView.frame = self.actionContainerView.bounds;
        actionEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        actionEffectView.userInteractionEnabled = NO;
        actionEffectView.layer.cornerRadius = DESIGN_ACTION_CONTAINER_RADIUS * Design.HEIGHT_RATIO;
        actionEffectView.clipsToBounds = YES;
        [self.actionContainerView insertSubview:actionEffectView atIndex:0];
        
        self.playImageView.tintColor = Design.BLACK_COLOR;
        self.videoTimerLabel.textColor = Design.BLACK_COLOR;
        self.videoDurationLabel.textColor = Design.BLACK_COLOR;
    } else {
        self.actionContainerView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
        self.actionContainerView.layer.cornerRadius = DESIGN_ACTION_CONTAINER_RADIUS * Design.HEIGHT_RATIO;
        self.playImageView.tintColor = [UIColor whiteColor];
        self.videoTimerLabel.textColor = [UIColor whiteColor];
        self.videoDurationLabel.textColor = [UIColor whiteColor];
    }
        
    self.playViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.playViewBottomConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.playView.userInteractionEnabled = YES;
    UITapGestureRecognizer *playPauseTapGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handlePlayViewTapGestureRecognizer:)];
    playPauseTapGesture.cancelsTouchesInView = NO;
    [self.playView addGestureRecognizer:playPauseTapGesture];
    
    self.playImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.playImageView.image = [UIImage imageNamed:@"AudioItemPlayerPlay"];
    
    self.videoTimerLabelTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.videoTimerLabel.font = Design.FONT_REGULAR28;
    self.videoTimerLabel.text = @"";
    
    self.videoDurationLabelTopConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.videoDurationLabel.font = Design.FONT_REGULAR28;
    self.videoDurationLabel.text = @"";
    
    self.messageLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.messageLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.messageLabel.textColor = [UIColor whiteColor];
    self.messageLabel.font = Design.FONT_REGULAR32;
    self.messageLabel.text = TwinmeLocalizedString(@"conversation_view_unsupported_media", nil);
    self.messageLabel.hidden = YES;
    
    self.sliderTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.sliderHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.sliderLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.sliderTrailingConstraint.constant *= Design.WIDTH_RATIO;
        
    UIView *currentPositionView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.sliderHeightConstraint.constant, self.sliderHeightConstraint.constant)];
    currentPositionView.layer.backgroundColor = [UIColor whiteColor].CGColor;
    currentPositionView.layer.borderColor = [UIColor blackColor].CGColor;
    currentPositionView.layer.borderWidth = 2;
    currentPositionView.layer.masksToBounds = YES;
    currentPositionView.layer.cornerRadius = self.sliderHeightConstraint.constant * 0.5f;

    UIGraphicsBeginImageContextWithOptions(currentPositionView.bounds.size, NO, 0.0);
    [currentPositionView.layer renderInContext:UIGraphicsGetCurrentContext()];
    UIImage *thumbImage = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();

    [self.slider setThumbImage:thumbImage forState:UIControlStateNormal];
    
    self.slider.minimumTrackTintColor = [UIColor whiteColor];
    self.slider.maximumTrackTintColor = DESIGN_BAR_COLOR;
    [self.slider addTarget:self action:@selector(sliderValueChanged:) forControlEvents:UIControlEventValueChanged];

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
    
    [self resetVideo];
    self.actionView.hidden = NO;
    self.item = nil;
    self.annotationsHidden = NO;
    self.annotationCollectionView.hidden = YES;

    [super prepareForReuse];
}

- (void)resetVideo {
    DDLogVerbose(@"%@ resetVideo", LOG_TAG);

    [self stopVideo];
    
    if (self.timeObserverToken) {
        [self.videoPlayer removeTimeObserver:self.timeObserverToken];
        self.timeObserverToken = nil;
    }
    
    [[NSNotificationCenter defaultCenter] removeObserver:self name:AVPlayerItemDidPlayToEndTimeNotification object:self.videoPlayer.currentItem];
    
    self.playerLayer.player = nil;
    [self.playerLayer removeFromSuperlayer];
    self.playerLayer = nil;
    [self.videoPlayer replaceCurrentItemWithPlayerItem:nil];
    self.videoPlayer = nil;
    self.videoDescriptor = nil;
    self.audioSessionManager = nil;
}

- (void)layoutSubviews {
    DDLogVerbose(@"%@ layoutSubviews", LOG_TAG);
    
    [super layoutSubviews];
    
    if (self.playerLayer) {
        self.playerLayer.frame = self.bounds;
    }
}

- (void)bindWithItem:(Item *)item {
    DDLogVerbose(@"%@ bindWithItem: %@", LOG_TAG, item);

    self.item = item;
    
    [self resetVideo];
    
    if (item.isPeerItem) {
        PeerVideoItem *peerVideoItem = (PeerVideoItem *)item;
        self.videoDescriptor = peerVideoItem.videoDescriptor;
    } else {
        VideoItem *videoItem = (VideoItem *)item;
        self.videoDescriptor = videoItem.videoDescriptor;
    }
    
    [self reloadAnnotations];

    if (self.videoDescriptor) {
        self.messageLabel.hidden = YES;
        NSURL *videoURL = [self.videoDescriptor getURL];
        
        self.videoPlayer = [AVPlayer playerWithURL:videoURL];
        if (!self.playerLayer) {
            self.playerLayer = [AVPlayerLayer playerLayerWithPlayer:self.videoPlayer];
            self.playerLayer.frame = self.bounds;
            self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspect;
            [self.contentView.layer addSublayer:self.playerLayer];
            [self.contentView bringSubviewToFront:self.actionView];
            [self.contentView bringSubviewToFront:self.annotationCollectionView];
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(itemDidFinishPlaying) name:AVPlayerItemDidPlayToEndTimeNotification object:self.videoPlayer.currentItem];
        }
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

    [self resetVideo];
    self.item = nil;
    self.annotationCollectionView.hidden = YES;
    
    NSURL *videoURL = previewMedia.url;
    
    self.actionViewHeightConstraint.constant = DESIGN_ACTION_PREVIEW_HEIGHT * Design.HEIGHT_RATIO;
    
    self.videoPlayer = [AVPlayer playerWithURL:videoURL];
    if (!self.playerLayer) {
        self.playerLayer = [AVPlayerLayer playerLayerWithPlayer:self.videoPlayer];
        self.playerLayer.frame = self.bounds;
        self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspect;
        [self.contentView.layer addSublayer:self.playerLayer];
        [self.contentView bringSubviewToFront:self.actionView];
        
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(itemDidFinishPlaying) name:AVPlayerItemDidPlayToEndTimeNotification object:self.videoPlayer.currentItem];
        
        if (CMTIME_IS_NUMERIC([self.videoPlayer.currentItem.asset duration])) {
            float duration = CMTimeGetSeconds([self.videoPlayer.currentItem.asset duration]);
            if (duration != 0) {
                CGFloat sliderWidth = Design.DISPLAY_WIDTH - (2 * DESIGN_ACTION_CONTAINER_INSET * Design.WIDTH_RATIO) - (self.sliderLeadingConstraint.constant + self.sliderTrailingConstraint.constant);
                float interval = 0.5f * duration / sliderWidth;
                
                FullScreenVideoCell __weak *weakSelf = self;
                self.timeObserverToken = [self.videoPlayer addPeriodicTimeObserverForInterval:CMTimeMakeWithSeconds(interval, NSEC_PER_SEC) queue:dispatch_get_main_queue() usingBlock:
                                          ^(CMTime time) {
                    [weakSelf updateProgressTime];
                }];
                
                self.slider.value = 0;
                self.slider.minimumValue = 0.0;
                self.slider.maximumValue = duration;
                
                self.videoDurationLabel.text = [NSString convertWithInterval:duration format:@"mm:ss"];
                self.videoTimerLabel.text = [NSString convertWithInterval:0 format:@"mm:ss"];
            } else {
                self.videoDurationLabel.text = @"";
                self.videoTimerLabel.text = @"";
            }
            self.playImageView.image = [UIImage imageNamed:@"AudioItemPlayerPlay"];
        } else {
            self.videoDurationLabel.text = @"";
            self.videoTimerLabel.text = @"";
        }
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

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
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

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ sizeForItemAtIndexPath: %@", LOG_TAG, collectionView, collectionViewLayout, indexPath);

    AnnotationWithCount *annotation = self.item.likeDescriptorAnnotations[indexPath.item];
    CGFloat width = annotation.count == 1 ? Design.ANNOTATION_CELL_WIDTH_NORMAL : Design.ANNOTATION_CELL_WIDTH_LARGE;
    return CGSizeMake(width, self.annotationCollectionViewHeightConstraint.constant);
}

#pragma mark - AnnotationActionDelegate

- (void)didTapAnnotation:(TLDescriptorId *)descriptorId {
    DDLogVerbose(@"%@ didTapAnnotation: %@", LOG_TAG, descriptorId);

    [self.fullScreenMediaDelegate didTapAnnotationWithDescriptorId:descriptorId];
}

- (IBAction)sliderValueChanged:(UISlider *)sender {
    DDLogVerbose(@"%@ sliderValueChanged: %@", LOG_TAG, sender);
    
    if (self.videoPlayer) {
        [self.videoPlayer seekToTime:CMTimeMakeWithSeconds(self.slider.value, NSEC_PER_SEC)];
    }
}

- (void)stopVideo {
    DDLogVerbose(@"%@ stopVideo", LOG_TAG);

    self.playbackRequested = NO;
    
    if (self.videoPlayer) {
        [self.videoPlayer pause];
        [self.videoPlayer.currentItem seekToTime:kCMTimeZero completionHandler:nil];
        self.playImageView.image = [UIImage imageNamed:@"AudioItemPlayerPlay"];
    }
    [self.audioSessionManager releaseAudioSession];
}

- (void)muteVideo {
    DDLogVerbose(@"%@ muteVideo", LOG_TAG);
    
    if (self.videoPlayer) {
        self.videoPlayer.muted = !self.videoPlayer.muted;
    }
}

- (BOOL)isVideoFormatSupported {
    DDLogVerbose(@"%@ isVideoFormatSupported", LOG_TAG);
    
    if (self.videoPlayer && self.videoPlayer.currentItem.status == AVPlayerItemStatusReadyToPlay) {
        return YES;
    }
    
    return NO;
}

- (BOOL)isPlayerControlVisible {
    DDLogVerbose(@"%@ isPlayerControlVisible", LOG_TAG);
    
    return !self.actionView.hidden;
}

- (void)onTouchUpInsideContentView:(UITapGestureRecognizer *)tapGesture {
    DDLogVerbose(@"%@ onTouchUpInsideContentView: %@", LOG_TAG, tapGesture);
    
    if ([self.fullScreenMediaDelegate respondsToSelector:@selector(didTapContent)]) {
        [self.fullScreenMediaDelegate didTapContent];
    }
    
    self.actionView.hidden = !self.actionView.hidden;
}

- (void)handlePlayViewTapGestureRecognizer:(UITapGestureRecognizer *)recognizer {
    DDLogVerbose(@"%@ handlePlayViewTapGestureRecognizer: %@", LOG_TAG, recognizer);
    
    if ([self videoPlayerIsPlaying]) {
        self.playbackRequested = NO;
        [self.videoPlayer pause];
        self.playImageView.image = [UIImage imageNamed:@"AudioItemPlayerPlay"];
    } else {
        [self.videoPlayer play];
        self.playImageView.image = [UIImage imageNamed:@"AudioItemPlayerPause"];
    }
}

#pragma mark - Video

- (CMTime)currentTime {
    DDLogVerbose(@"%@ currentTime", LOG_TAG);
    
    return self.videoPlayer.currentTime;
}

- (void)itemDidFinishPlaying {
    DDLogVerbose(@"%@ itemDidFinishPlaying", LOG_TAG);

    self.playbackRequested = NO;
    
    [self.videoPlayer.currentItem seekToTime:kCMTimeZero completionHandler:nil];
    [self.audioSessionManager releaseAudioSession];
    self.playImageView.image = [UIImage imageNamed:@"AudioItemPlayerPlay"];
}

- (BOOL)videoPlayerIsPlaying {
    DDLogVerbose(@"%@ videoPlayerIsPlaying", LOG_TAG);
    
    if ((self.videoPlayer.rate != 0) && (self.videoPlayer.error == nil)) {
        return YES;
    } else {
        return NO;
    }
}

- (void)playVideoWithAudioSession:(nonnull AudioSessionManager *)audioSession isMuted:(BOOL)isMuted {
    DDLogVerbose(@"%@ playVideoWithAudioSession: %@", LOG_TAG, audioSession);
    
    self.audioSessionManager = audioSession;
    self.videoPlayer.muted = isMuted;
    self.playbackRequested = YES;
    AVPlayer *player = self.videoPlayer;
    __weak FullScreenVideoCell *weakCell = self;
    [audioSession startAudioSessionWithCompletion:^{
        FullScreenVideoCell *strongSelf = weakCell;
        if (strongSelf.playbackRequested && strongSelf.videoPlayer == player) {
            [player play];
        }
    }];
    self.playImageView.image = [UIImage imageNamed:@"AudioItemPlayerPause"];
    
    if (CMTIME_IS_NUMERIC([self.videoPlayer.currentItem.asset duration])) {
        float duration = CMTimeGetSeconds([self.videoPlayer.currentItem.asset duration]);
        if (duration != 0) {
            CGFloat sliderWidth = Design.DISPLAY_WIDTH - (2 * DESIGN_ACTION_CONTAINER_INSET * Design.WIDTH_RATIO) - (self.sliderLeadingConstraint.constant + self.sliderTrailingConstraint.constant);
            float interval = 0.5f * duration / sliderWidth;
            
            FullScreenVideoCell __weak *weakSelf = self;
            if (self.timeObserverToken) {
                [self.videoPlayer removeTimeObserver:self.timeObserverToken];
            }
            self.timeObserverToken = [self.videoPlayer addPeriodicTimeObserverForInterval:CMTimeMakeWithSeconds(interval, NSEC_PER_SEC) queue:dispatch_get_main_queue() usingBlock:
                                      ^(CMTime time) {
                [weakSelf updateProgressTime];
            }];
            
            self.slider.value = 0;
            self.slider.minimumValue = 0.0;
            self.slider.maximumValue = duration;
            
            self.videoDurationLabel.text = [NSString convertWithInterval:duration format:@"mm:ss"];
            self.messageLabel.hidden = YES;
        } else {
            self.videoDurationLabel.text = @"";
            self.videoTimerLabel.text = @"";
            self.messageLabel.hidden = NO;
        }
    } else {
        self.videoDurationLabel.text = @"";
        self.videoTimerLabel.text = @"";
    }
}

- (void)updateProgressTime {
    DDLogVerbose(@"%@ updateProgressTime", LOG_TAG);
    
    if (CMTIME_IS_NUMERIC(self.videoPlayer.currentTime)) {
        double time = CMTimeGetSeconds(self.videoPlayer.currentTime);
        self.slider.value = time;
        self.videoTimerLabel.text = [NSString convertWithInterval:time format:@"mm:ss"];
    } else {
        self.slider.value = 0;
        self.videoTimerLabel.text = @"";
    }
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
