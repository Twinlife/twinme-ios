/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>
#import <QuartzCore/QuartzCore.h>

#import "MenuReactionView.h"

#import "ReactionCell.h"

#import <TwinmeCommon/UIReaction.h>
#import <TwinmeCommon/ApplicationDelegate.h>
#import <TwinmeCommon/TwinmeApplication.h>

#import <TwinmeCommon/Design.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_COLLECTION_CELL_WIDTH = 76;
static const CGFloat DESIGN_MENU_VIEW_HEIGHT = 100;
static const CGFloat DESIGN_LEADING_MENU = 96;
static const CGFloat DESIGN_TRAILING_MENU = 52;

static const int VISIBLE_REACTIONS = 8;
static const CGFloat DESIGN_GRADIENT_WIDTH = 32;

static NSString *REACTION_CELL_IDENTIFIER = @"ReactionCellIdentifier";

//
// Interface: MenuReactionView ()
//

@interface MenuReactionView()<UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout>

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *reactionContainerViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *reactionContainerViewWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *reactionContainerViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *reactionContainerView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *reactionCollectionViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *reactionCollectionViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet UICollectionView *reactionCollectionView;

@property (nonatomic) NSMutableArray *reactions;
@property (nonatomic) CAGradientLayer *leftGradientLayer;
@property (nonatomic) CAGradientLayer *rightGradientLayer;
@property (nonatomic) NSInteger selectedReactionType;

@end

//
// Implementation: MenuReactionView
//

#undef LOG_TAG
#define LOG_TAG @"MenuReactionView"

@implementation MenuReactionView

#pragma mark - UIView

- (instancetype)init {
    DDLogVerbose(@"%@ init", LOG_TAG);
    
    self = [super init];
    
    self.frame = CGRectMake(0, 0, Design.DISPLAY_WIDTH, DESIGN_MENU_VIEW_HEIGHT * Design.HEIGHT_RATIO);
    
    self.reactions = [[NSMutableArray alloc]init];
    self.selectedReactionType = -1;
    if (self) {
        [self initViews];
    }
    
    return self;
}

- (void)openMenu:(BOOL)isPeerItem displayAvatar:(BOOL)displayAvatar reactionType:(NSInteger)reactionType {
    DDLogVerbose(@"%@ openMenu", LOG_TAG);

    self.selectedReactionType = reactionType;
    [self initReactions];
    
    if (reactionType != -1) {
        NSInteger insertIndex = VISIBLE_REACTIONS - 2;
        for (NSInteger index = insertIndex; index < self.reactions.count; index++) {
            UIReaction *reaction = self.reactions[index];
            if (reaction.reactionType == reactionType) {
                [self.reactions removeObjectAtIndex:index];
                [self.reactions insertObject:reaction atIndex:insertIndex];
                break;
            }
        }
    }
    
    self.reactionContainerViewWidthConstraint.constant = self.reactionCollectionViewLeadingConstraint.constant + self.reactionCollectionViewTrailingConstraint.constant + (VISIBLE_REACTIONS * (DESIGN_COLLECTION_CELL_WIDTH * Design.WIDTH_RATIO));
    
    if (isPeerItem) {
        if (displayAvatar) {
            self.reactionContainerViewLeadingConstraint.constant = DESIGN_LEADING_MENU * Design.WIDTH_RATIO;
        } else {
            self.reactionContainerViewLeadingConstraint.constant = Design.AVATAR_CONVERSATION_LEADING;
        }
    } else {
        self.reactionContainerViewLeadingConstraint.constant = Design.DISPLAY_WIDTH - (self.reactionContainerViewWidthConstraint.constant + DESIGN_TRAILING_MENU * Design.WIDTH_RATIO);
    }
    
    CGFloat gradientWidth = DESIGN_GRADIENT_WIDTH * Design.WIDTH_RATIO;
    self.leftGradientLayer.frame = CGRectMake(0, 0, gradientWidth, self.reactionContainerViewHeightConstraint.constant);
    self.rightGradientLayer.frame = CGRectMake(self.reactionContainerViewWidthConstraint.constant - gradientWidth, 0, gradientWidth, self.reactionContainerViewHeightConstraint.constant);
    
    [self updateColor];
    [self.reactionCollectionView reloadData];
    [self.reactionCollectionView setContentOffset:CGPointZero animated:NO];
}

#pragma mark - UICollectionViewDataSource

- (NSInteger)numberOfSectionsInCollectionView:(UICollectionView *)collectionView {
    DDLogVerbose(@"%@ numberOfSectionsInCollectionView: %@", LOG_TAG, collectionView);
    
    return 1;
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ numberOfItemsInSection: %ld", LOG_TAG, collectionView, (long)section);
    
    return self.reactions.count;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ sizeForItemAtIndexPath: %@", LOG_TAG, collectionView, collectionViewLayout, indexPath);
        
    CGFloat widthCell = DESIGN_COLLECTION_CELL_WIDTH * Design.WIDTH_RATIO;
    return CGSizeMake(widthCell, self.reactionCollectionView.frame.size.height);
}

- (CGFloat)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout minimumLineSpacingForSectionAtIndex:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ minimumLineSpacingForSectionAtIndex: %ld", LOG_TAG, collectionView, collectionViewLayout, (long)section);
    
    return 0;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(nonnull UICollectionViewLayout *)collectionViewLayout referenceSizeForHeaderInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ referenceSizeForHeaderInSection: %ld", LOG_TAG, collectionView, collectionViewLayout, (long)section);
    
    return CGSizeMake(DESIGN_GRADIENT_WIDTH * Design.WIDTH_RATIO * 0.5, self.reactionCollectionView.frame.size.height);
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout referenceSizeForFooterInSection:(NSInteger)section {
    DDLogVerbose(@"%@ collectionView: %@ layout: %@ referenceSizeForFooterInSection: %ld", LOG_TAG, collectionView, collectionViewLayout, (long)section);
    
    return CGSizeMake(DESIGN_GRADIENT_WIDTH * Design.WIDTH_RATIO * 0.5, self.reactionCollectionView.frame.size.height);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(nonnull NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ cellForItemAtIndexPath: %@", LOG_TAG, collectionView, indexPath);
    
    ReactionCell *reactionCell = [collectionView dequeueReusableCellWithReuseIdentifier:REACTION_CELL_IDENTIFIER forIndexPath:indexPath];
    
    UIReaction *uiReaction = self.reactions[indexPath.row];
    [reactionCell bindWithReaction:uiReaction selected:uiReaction.reactionType == self.selectedReactionType];
    
    return reactionCell;
}

#pragma mark - UICollectionViewDelegate

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    DDLogVerbose(@"%@ collectionView: %@ didSelectItemAtIndexPath: %@", LOG_TAG, collectionView, indexPath);
        
    if ([self.menuReactionDelegate respondsToSelector:@selector(selectReaction:)]) {
        UIReaction *uiReaction = self.reactions[indexPath.row];
        [self.menuReactionDelegate selectReaction:uiReaction];
    }
}

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    NSArray *objects = [[NSBundle mainBundle] loadNibNamed:@"MenuReactionView" owner:self options:nil];
    UIView *view = [objects objectAtIndex:0];
    view.frame = CGRectMake(0, 0, Design.DISPLAY_WIDTH, DESIGN_MENU_VIEW_HEIGHT * Design.HEIGHT_RATIO);
    [self addSubview:[objects objectAtIndex:0]];
        
    self.backgroundColor = [UIColor clearColor];
    
    self.reactionContainerViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.reactionContainerViewWidthConstraint.constant *= Design.WIDTH_RATIO;
    self.reactionContainerViewHeightConstraint.constant *= Design.HEIGHT_RATIO;

    self.reactionContainerView.clipsToBounds = YES;
    self.reactionContainerView.layer.cornerRadius = Design.CONTAINER_RADIUS;
    self.reactionContainerView.backgroundColor = Design.MENU_REACTION_BACKGROUND_COLOR;
    
    self.reactionCollectionViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.reactionCollectionViewTrailingConstraint.constant *= Design.HEIGHT_RATIO;
        
    UICollectionViewFlowLayout* viewFlowLayout = [[UICollectionViewFlowLayout alloc] init];
    [viewFlowLayout setScrollDirection:UICollectionViewScrollDirectionHorizontal];
    [viewFlowLayout setMinimumInteritemSpacing:0];
    [viewFlowLayout setMinimumLineSpacing:0];
    CGFloat heightCell = round(self.reactionContainerViewHeightConstraint.constant);
    CGFloat widthCell = DESIGN_COLLECTION_CELL_WIDTH * Design.WIDTH_RATIO;
    [viewFlowLayout setItemSize:CGSizeMake(widthCell, heightCell)];
    [self.reactionCollectionView setCollectionViewLayout:viewFlowLayout];
    
    self.reactionCollectionView.dataSource = self;
    self.reactionCollectionView.delegate = self;
    self.reactionCollectionView.backgroundColor = [UIColor clearColor];
    [self.reactionCollectionView registerNib:[UINib nibWithNibName:@"ReactionCell" bundle:nil] forCellWithReuseIdentifier:REACTION_CELL_IDENTIFIER];

    self.leftGradientLayer = [CAGradientLayer layer];
    self.leftGradientLayer.startPoint = CGPointMake(0, 0.5);
    self.leftGradientLayer.endPoint = CGPointMake(1, 0.5);
    [self.reactionContainerView.layer addSublayer:self.leftGradientLayer];

    self.rightGradientLayer = [CAGradientLayer layer];
    self.rightGradientLayer.startPoint = CGPointMake(0, 0.5);
    self.rightGradientLayer.endPoint = CGPointMake(1, 0.5);
    [self.reactionContainerView.layer addSublayer:self.rightGradientLayer];

    [self updateColor];
    
    [self initReactions];
}
    
- (void)initReactions {
    DDLogVerbose(@"%@ initReactions", LOG_TAG);

    [self.reactions removeAllObjects];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeLike]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeLove]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeHunger]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeSurprised]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeCry]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeThanks]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeFire]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeApplause]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeCelebration]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeAngry]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeScreaming]];
    [self.reactions addObject:[[UIReaction alloc] initWithReaction:ReactionTypeUnlike]];
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    UIColor *backgroundColor = Design.MENU_REACTION_BACKGROUND_COLOR;
    
    if (self.forceDarkMode) {
        backgroundColor = [UIColor colorWithRed:72./255. green:72./255. blue:72./255. alpha:1];
    }

    UIColor *transparentBackgroundColor = [backgroundColor colorWithAlphaComponent:0];
    CGColorRef opaqueColor = backgroundColor.CGColor;
    CGColorRef transparentColor = transparentBackgroundColor.CGColor;
    self.reactionContainerView.backgroundColor = backgroundColor;
    self.leftGradientLayer.colors = @[(__bridge id)opaqueColor, (__bridge id)transparentColor];
    self.rightGradientLayer.colors = @[(__bridge id)transparentColor, (__bridge id)opaqueColor];
}

@end
