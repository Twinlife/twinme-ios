/*
 *  Copyright (c) 2024-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (fabrice.trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinme/TLSpace.h>

#import <Utils/NSString+Utils.h>

#import "AbstractPreviewViewController.h"
#import "MenuSendOptionsView.h"
#import "MenuSelectValueView.h"
#import "UITimeout.h"

#import <TwinmeCommon/DefaultConfirmView.h>

#import "SpaceSetting.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static UIColor *DESIGN_PLACEHOLDER_COLOR;
static UIColor *DESIGN_TEXTFIELD_CONVERSATION_BACKGROUND_COLOR;
static UIColor *DESIGN_BORDER_COLOR;

static const int WARNING_ORIGINAL_SIZE_TAG = 1001;
static const CGFloat DESIGN_HEIGHT_INSET = 24;
static const int MAX_VISIBLE_LINES = 5;
static const long long WARNING_ORIGINAL_SIZE = 1024 * 1024 * 10;

//
// Interface: AbstractPreviewViewController ()
//

@interface AbstractPreviewViewController ()<UITextViewDelegate, SwitchViewDelegate, MenuSendOptionsDelegate, BottomSheetViewDelegate, MenuSelectValueDelegate>

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *headerViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *headerView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *closeViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *closeViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet UIView *closeView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *closeImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *closeImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *certifiedImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *avatarViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *avatarViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameLabelTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *nameViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *nameView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *qualityViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *qualityViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *qualityView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *qualityImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *qualityImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *textContainerViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *textContainerLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *textContainerBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *messageTextViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *messageTextViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *messageTextViewTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *messageTextViewBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sendViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sendViewLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sendViewTrailingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *sendImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *sendImageView;

@property (nonatomic) BOOL keyboardHidden;

@property (nonatomic) BOOL menuSendOptionsOpen;
@property (nonatomic) BOOL allowCopy;
@property (nonatomic) BOOL allowEphemeralMessage;
@property (nonatomic) int64_t expireTimeout;

@property (nonatomic) NSString *contactName;
@property (nonatomic) UIImage *contactAvatar;
@property (nonatomic) BOOL certified;
@property (nonatomic) NSString *message;

@end

//
// Implementation: AbstractPreviewViewController
//

#undef LOG_TAG
#define LOG_TAG @"AbstractPreviewViewController"

@implementation AbstractPreviewViewController

+ (void)initialize {
    DDLogVerbose(@"%@ initialize", LOG_TAG);
    
    DESIGN_PLACEHOLDER_COLOR = [UIColor colorWithRed:162./255. green:162./255 blue:162./255 alpha:255./255];
    DESIGN_TEXTFIELD_CONVERSATION_BACKGROUND_COLOR = [UIColor colorWithRed:72./255. green:72./255. blue:72./255. alpha:1];
    DESIGN_BORDER_COLOR = [UIColor colorWithRed:78./255. green:78./255. blue:78./255. alpha:1];
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _keyboardHidden = YES;
        _menuSendOptionsOpen = NO;
        _allowEphemeralMessage = NO;
        _expireTimeout = 0;
        _startWithMedia = NO;
        _isQualityMediaOriginal = self.twinmeApplication.qualityMedia == QualityMediaOrginal;
    }
    return self;
}

- (void)viewDidLoad {
    DDLogVerbose(@"%@ viewDidLoad", LOG_TAG);
    
    [super viewDidLoad];
    
    [self initViews];
}

- (void)viewWillAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillAppear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
    [super viewWillAppear:animated];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillShow:) name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillChangeFrame:) name:UIKeyboardWillChangeFrameNotification object:nil];
    
    self.qualityView.hidden = !self.startWithMedia;
    if (self.contactName) {
        self.nameLabel.text = self.contactName;
    }
    
    if (self.contactAvatar) {
        self.avatarView.image = self.contactAvatar;
    }
    
    self.certifiedImageView.hidden = !self.certified;
    
    if (self.message && ![self.message isEqualToString:@""]) {
        self.messageTextView.text = self.message;
        self.message = @"";
    }
    
    [self centerTextViewContent];
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
    [super viewWillDisappear:animated];
    
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillHideNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillChangeFrameNotification object:nil];
}

- (long long)totalFilesSize {
    DDLogVerbose(@"%@ totalFilesSize", LOG_TAG);
    
    return 0;
}

- (void)initWithURL:(NSURL *)url {
    DDLogVerbose(@"%@ initWithURL: %@", LOG_TAG, url);
    
}

- (void)initWithName:(NSString *)name avatar:(UIImage *)avatar certified:(BOOL)certified message:(NSString *)message {
    DDLogVerbose(@"%@ initWithName: %@ avatar: %@ certified: %@", LOG_TAG, name, avatar, certified ? @"YES":@"NO");
    
    self.contactName = name;
    self.contactAvatar = avatar;
    self.certified = certified;
    self.message = message;
}

- (void)close {
    DDLogVerbose(@"%@ close", LOG_TAG);
}

- (void)send:(BOOL)allowCopyText allowCopyFile:(BOOL)allowCopyFile timeout:(int64_t)timeout {
    DDLogVerbose(@"%@ send: %@ allowCopyFile: %@ timeout: %lld", LOG_TAG, allowCopyText ? @"YES" : @"NO", allowCopyFile ? @"YES" : @"NO", timeout);
    
}

- (BOOL)shareLocation {
    DDLogVerbose(@"%@ shareLocation", LOG_TAG);
    
    return NO;
}

- (void)keyboardWillShow:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillShow: %@", LOG_TAG, notification);
    
    if (!self.keyboardHidden) {
        return;
    }
    
    self.keyboardHidden = NO;
    NSDictionary *info = [notification userInfo];
    CGSize keyboardSize = [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].size;
    CGRect frame = CGRectMake(0, 0, Design.DISPLAY_WIDTH, Design.DISPLAY_HEIGHT);
    frame.origin.y = -keyboardSize.height;
    self.view.frame = frame;
    
    if ([self.twinmeApplication getDefaultKeyboardHeight] != keyboardSize.height) {
        [self.twinmeApplication setDefaultKeyboardHeight:keyboardSize.height];
    }
}

- (void)keyboardWillHide:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillHide: %@", LOG_TAG, notification);
    
    self.keyboardHidden = YES;
    
    CGRect frame = self.view.frame;
    frame.origin.y = 0;
    self.view.frame = frame;
}

- (void)keyboardWillChangeFrame:(NSNotification *)notification {
    DDLogVerbose(@"%@ keyboardWillChangeFrame: %@", LOG_TAG, notification);
    
    NSDictionary *info = [notification userInfo];
    CGSize keyboardSize = [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue].size;
    CGRect frame = CGRectMake(0, 0, Design.DISPLAY_WIDTH, Design.DISPLAY_HEIGHT);
    frame.origin.y = -keyboardSize.height;
    self.view.frame = frame;
}

#pragma mark - UITextViewDelegate

- (void)textViewDidBeginEditing:(UITextView *)textView {
    DDLogVerbose(@"%@ textViewDidBeginEditing: %@", LOG_TAG, textView);
    
    if ([textView.text isEqualToString:TwinmeLocalizedString(@"conversation_view_message", nil)]) {
        textView.text = @"";
        textView.textColor = [UIColor whiteColor];
    }
}

- (void)textViewDidChange:(UITextView *)textView {
    DDLogVerbose(@"%@ textViewDidChange: %@", LOG_TAG, textView);
    
    [self centerTextViewContent];
}

- (void)textViewDidEndEditing:(UITextView *)textView {
    DDLogVerbose(@"%@ textViewDidEndEditing: %@", LOG_TAG, textView);
    
    if ([textView.text isEqualToString:@""]) {
        textView.text = TwinmeLocalizedString(@"conversation_view_message", nil);
        textView.textColor = Design.PLACEHOLDER_COLOR;
    }
}

- (void)centerTextViewContent {
    DDLogVerbose(@"%@ centerTextViewContent", LOG_TAG);
    
    CGFloat textViewWidth = Design.DISPLAY_WIDTH - self.textContainerLeadingConstraint.constant - self.messageTextViewLeadingConstraint.constant - self.messageTextViewTrailingConstraint.constant - self.sendViewLeadingConstraint.constant - self.sendViewHeightConstraint.constant - self.sendViewTrailingConstraint.constant;
    
    CGRect textRect = [self.messageTextView.text boundingRectWithSize:CGSizeMake(textViewWidth, MAXFLOAT) options:NSStringDrawingUsesLineFragmentOrigin|NSStringDrawingUsesFontLeading attributes:@{
        NSFontAttributeName : Design.FONT_REGULAR32
    } context:nil];
    
    int countLines = textRect.size.height / Design.FONT_REGULAR32.lineHeight;
    
    float containerHeight = Design.FONT_REGULAR32.lineHeight * countLines + (DESIGN_HEIGHT_INSET * Design.HEIGHT_RATIO * 2);
    float minHeight = Design.FONT_REGULAR32.lineHeight + (DESIGN_HEIGHT_INSET * Design.HEIGHT_RATIO * 2);
    float maxHeight = Design.FONT_REGULAR32.lineHeight * MAX_VISIBLE_LINES + (DESIGN_HEIGHT_INSET * Design.HEIGHT_RATIO * 2);
    if (containerHeight < minHeight) {
        containerHeight = minHeight;
    } else if (containerHeight > maxHeight) {
        containerHeight = maxHeight;
    }
    
    self.textContainerViewHeightConstraint.constant = containerHeight;
    
    [UIView animateWithDuration:0.2 animations:^{
        [self.view layoutIfNeeded];
    } completion:^(BOOL finished) {
        CGFloat emptySize = ([self.messageTextView bounds].size.height - [self.messageTextView contentSize].height);
        CGFloat inset = MAX(0, emptySize / 2.0);
        self.messageTextView.contentInset = UIEdgeInsetsMake(inset, self.messageTextView.contentInset.left, inset, self.messageTextView.contentInset.right);
    }];
}

#pragma mark - MenuSendOptionsDelegate

- (void)cancelMenuSendOptions:(MenuSendOptionsView *)menuSendOptionsView {
    DDLogVerbose(@"%@ cancelMenuSendOptions", LOG_TAG);
    
    self.menuSendOptionsOpen = NO;
    [menuSendOptionsView removeFromSuperview];
}

- (void)sendFromOptionsMenu:(MenuSendOptionsView *)menuSendOptionsView allowCopy:(BOOL)allowCopy allowEphemeral:(BOOL)allowEphemeral expireTimeout:(int64_t) expireTimeout {
    DDLogVerbose(@"%@ sendFromOptionsMenu: %@ allowEphemeral: %@ expireTimeout: %lld", LOG_TAG, allowCopy ? @"YES" : @"NO", allowEphemeral ? @"YES" : @"NO", expireTimeout);
    
    [menuSendOptionsView removeFromSuperview];
    
    if ((!allowCopy || allowEphemeral) && !self.startWithMedia) {
        self.expireTimeout = expireTimeout;
        self.allowCopy = allowCopy;
        self.allowEphemeralMessage = allowEphemeral;
        if ([self shareLocation]) {
            [self send:allowCopy allowCopyFile:allowCopy timeout:expireTimeout];
        } else {
            [self showWarningFile];
        }
    } else {
        long long totalSize = [self totalFilesSize];
        if (totalSize > WARNING_ORIGINAL_SIZE) {
            [self showWarningOriginalSize:totalSize];
        } else {
            [self send:allowCopy allowCopyFile:allowCopy timeout:expireTimeout];
        }
    }
}

#pragma mark - BottomSheetViewDelegate

- (void)didTapConfirm:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didTapConfirm: %@", LOG_TAG, abstractBottomSheetView);
    
    if ([abstractBottomSheetView isKindOfClass:[DefaultConfirmView class]]) {
        if (abstractBottomSheetView.tag == WARNING_ORIGINAL_SIZE_TAG) {
            [self.twinmeApplication setQualityMediaWithQuality:QualityMediaStandard];
        }
        
        [self send];
    }
    [abstractBottomSheetView closeConfirmView];
}

- (void)didTapCancel:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didTapCancel: %@", LOG_TAG, abstractBottomSheetView);
    
    [abstractBottomSheetView closeConfirmView];
    
    if (abstractBottomSheetView.tag == WARNING_ORIGINAL_SIZE_TAG) {
        [self send];
    }
}

- (void)didClose:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didClose: %@", LOG_TAG, abstractBottomSheetView);
    
    [abstractBottomSheetView closeConfirmView];
}

- (void)didFinishCloseAnimation:(nonnull AbstractBottomSheetView *)abstractBottomSheetView {
    DDLogVerbose(@"%@ didFinishCloseAnimation: %@", LOG_TAG, abstractBottomSheetView);
    
    self.menuSendOptionsOpen = NO;
    [abstractBottomSheetView removeFromSuperview];
}

#pragma mark - MenuSelectValueDelegate

- (void)selectValue:(MenuSelectValueView *)menuSelectValueView value:(int)value {
    DDLogVerbose(@"%@ selectValue: %d", LOG_TAG, value);

    [menuSelectValueView removeFromSuperview];
    
    self.isQualityMediaOriginal = value == QualityMediaOrginal;
    self.qualityImageView.image = self.isQualityMediaOriginal ? [UIImage imageNamed:@"MediaHDIcon"]: [UIImage imageNamed:@"MediaSDIcon"];
}

- (void)cancelMenuSelectValue:(MenuSelectValueView *)menuSelectValueView {
    DDLogVerbose(@"%@ cancelMenuSelectValue: %@", LOG_TAG, menuSelectValueView);
    
    [menuSelectValueView removeFromSuperview];
}

#pragma mark - Private methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    [self.view setBackgroundColor:[UIColor blackColor]];
    
    UITapGestureRecognizer *tapGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tapGesture.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:tapGesture];
    
    self.headerViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.closeViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.closeView.userInteractionEnabled = YES;
    self.closeView.isAccessibilityElement = YES;
    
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
    
    self.closeView.accessibilityLabel = TwinmeLocalizedString(@"application_cancel", nil);
    [self.closeView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleCloseTapGesture:)]];
    
    self.closeImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.closeImageView.tintColor = [UIColor whiteColor];
    
    self.certifiedImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.avatarViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.avatarViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.avatarView.clipsToBounds = YES;
    self.avatarView.layer.cornerRadius = self.avatarViewHeightConstraint.constant * 0.5f;
    
    self.nameLabelLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.nameLabelTrailingConstraint.constant *= Design.WIDTH_RATIO;
    
    self.nameLabel.font = Design.FONT_MEDIUM34;
    self.nameLabel.textColor = [UIColor whiteColor];
    
    self.nameViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.nameViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.nameViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.nameView.clipsToBounds = YES;
    
    if (@available(iOS 26.0, *)) {
        self.nameView.backgroundColor = [UIColor clearColor];
        UIVisualEffect *nameContainerEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *nameEffectView = [[UIVisualEffectView alloc] initWithEffect:nameContainerEffect];
        nameEffectView.frame = self.nameView.bounds;
        nameEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        nameEffectView.userInteractionEnabled = NO;
        nameEffectView.layer.cornerRadius = self.nameViewHeightConstraint.constant * 0.5;
        nameEffectView.clipsToBounds = YES;
        [self.nameView insertSubview:nameEffectView atIndex:0];
    } else {
        self.nameView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
        self.nameView.layer.cornerRadius = self.nameViewHeightConstraint.constant * 0.5;
    }
    
    self.qualityViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.qualityView.userInteractionEnabled = YES;
    self.qualityView.isAccessibilityElement = YES;
    self.qualityView.clipsToBounds = YES;
    [self.qualityView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleMediaQualityTapGesture:)]];
    
    if (@available(iOS 26.0, *)) {
        self.qualityView.backgroundColor = [UIColor clearColor];
        UIVisualEffect *qualityEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        UIVisualEffectView *qualityEffectView = [[UIVisualEffectView alloc] initWithEffect:qualityEffect];
        qualityEffectView.frame = self.qualityView.bounds;
        qualityEffectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        qualityEffectView.userInteractionEnabled = NO;
        qualityEffectView.layer.cornerRadius = self.qualityViewHeightConstraint.constant * 0.5;
        qualityEffectView.clipsToBounds = YES;
        [self.qualityView insertSubview:qualityEffectView atIndex:0];
    } else {
        self.qualityView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.3];
        self.qualityView.layer.cornerRadius = self.qualityViewHeightConstraint.constant * 0.5;
        self.qualityView.clipsToBounds = YES;
    }
    
    self.qualityImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.qualityImageView.image = self.isQualityMediaOriginal ? [UIImage imageNamed:@"MediaHDIcon"]: [UIImage imageNamed:@"MediaSDIcon"];
    
    CGFloat sendViewHeight = Design.FONT_REGULAR32.lineHeight + (DESIGN_HEIGHT_INSET * Design.HEIGHT_RATIO * 2);
    
    self.textContainerViewHeightConstraint.constant = sendViewHeight;
    self.textContainerLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.textContainerBottomConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.textContainerView.backgroundColor = [UIColor blackColor];
    self.textContainerView.clipsToBounds = YES;
    self.textContainerView.layer.cornerRadius = self.textContainerViewHeightConstraint.constant * 0.5;
    self.textContainerView.layer.borderColor = DESIGN_BORDER_COLOR.CGColor;
    self.textContainerView.layer.borderWidth = 1.0f;
    
    self.messageTextViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.messageTextViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.messageTextViewTopConstraint.constant = 0;
    self.messageTextViewBottomConstraint.constant = 0;
    
    self.messageTextView.textContainerInset = UIEdgeInsetsMake(DESIGN_HEIGHT_INSET * 0.5 * Design.HEIGHT_RATIO, 0, DESIGN_HEIGHT_INSET * 0.5 * Design.HEIGHT_RATIO, 0);
    self.messageTextView.textColor = [UIColor whiteColor];
    self.messageTextView.font = Design.FONT_REGULAR32;
    self.messageTextView.autocapitalizationType = UITextAutocapitalizationTypeSentences;
    self.messageTextView.returnKeyType = UIReturnKeyDefault;
    self.messageTextView.keyboardAppearance = UIKeyboardAppearanceDark;
    self.messageTextView.delegate = self;
    self.messageTextView.text = TwinmeLocalizedString(@"conversation_view_message", nil);
    self.messageTextView.textColor = Design.PLACEHOLDER_COLOR;
    
    self.sendViewLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.sendViewTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.sendViewHeightConstraint.constant = sendViewHeight;
    
    self.sendView.backgroundColor = Design.MAIN_COLOR;
    self.sendView.clipsToBounds = YES;
    self.sendView.layer.cornerRadius =  self.sendViewHeightConstraint.constant * 0.5f;
    self.sendView.accessibilityLabel = TwinmeLocalizedString(@"feedback_view_send", nil);
    self.sendView.isAccessibilityElement = YES;
    [self.sendView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleSendTapGesture:)]];
    
    UILongPressGestureRecognizer *longPressGestureRecognizer = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleSendLongPress:)];
    [self.sendView addGestureRecognizer:longPressGestureRecognizer];
    
    self.sendImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.sendImageView.image =  [self.sendImageView.image imageFlippedForRightToLeftLayoutDirection];
    
    [self updateViews];
    [self centerTextViewContent];
}

- (void)updateViews {
    DDLogVerbose(@"%@ updateViews", LOG_TAG);
    
}

- (void)finish {
    DDLogVerbose(@"%@ finish", LOG_TAG);
    
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)dismissKeyboard {
    DDLogVerbose(@"%@ dismissKeyboard", LOG_TAG);
    
    [self.messageTextView resignFirstResponder];
}

- (void)handleMediaQualityTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleMediaQualityTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        MenuSelectValueView *menuSelectValueView = [[MenuSelectValueView alloc]init];
        menuSelectValueView.forceDarkMode = YES;
        menuSelectValueView.menuSelectValueDelegate = self;
        [self.view addSubview:menuSelectValueView];
        [menuSelectValueView setMenuSelectValueTypeWithType:MenuSelectValueTypeQualityMedia defaultValue:self.isQualityMediaOriginal ? QualityMediaOrginal : QualityMediaStandard];
        [menuSelectValueView openMenu];
    }
}

- (void)handleCloseTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleCloseTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self close];
    }
}

- (void)handleSendTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleSendTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        
        [self hapticFeedBack:UIImpactFeedbackStyleMedium];
        
        if (self.startWithMedia && self.isQualityMediaOriginal) {
            
            long long totalSize = [self totalFilesSize];
            if (totalSize > WARNING_ORIGINAL_SIZE) {
                [self showWarningOriginalSize:totalSize];
                return;
            }
        }
        
        TLSpaceSettings *spaceSettings = self.currentSpace.settings;
        if ([self.currentSpace.settings getBooleanWithName:PROPERTY_DEFAULT_MESSAGE_SETTINGS defaultValue:YES]) {
            spaceSettings = self.twinmeContext.defaultSpaceSettings;
        }
        
        BOOL allowCopyFile = spaceSettings.fileCopyAllowed;
        BOOL allowEphemeral = [spaceSettings getBooleanWithName:PROPERTY_ALLOW_EPHEMERAL_MESSAGE defaultValue:NO];
        
        if ((!allowCopyFile || allowEphemeral) && !self.startWithMedia && ![self shareLocation]) {
            [self showWarningFile];
        } else {
            [self send];
        }
    }
}

- (void)handleSendLongPress:(UITapGestureRecognizer *)recognizer {
    DDLogVerbose(@"%@ handleSendLongPress: %@", LOG_TAG, recognizer);
    
    if (!self.menuSendOptionsOpen) {
        [self hapticFeedBack:UIImpactFeedbackStyleMedium];
        
        if ([self.messageTextView isFirstResponder]) {
            [self.messageTextView resignFirstResponder];
        }
        
        MenuSendOptionsView *menuSendOptionsView = [[MenuSendOptionsView alloc] init];
        menuSendOptionsView.menuSendOptionsDelegate = self;
        menuSendOptionsView.forceDarkMode = YES;
        [self.view addSubview:menuSendOptionsView];
        
        self.menuSendOptionsOpen = YES;
        
        self.allowCopy = NO;
        
        TLSpaceSettings *spaceSettings = self.currentSpace.settings;
        if ([self.currentSpace.settings getBooleanWithName:PROPERTY_DEFAULT_MESSAGE_SETTINGS defaultValue:YES]) {
            spaceSettings = self.twinmeContext.defaultSpaceSettings;
        }
        
        BOOL allowCopyText = spaceSettings.messageCopyAllowed;
        BOOL allowCopyFile = spaceSettings.fileCopyAllowed;
        BOOL allowEphemeral = [spaceSettings getBooleanWithName:PROPERTY_ALLOW_EPHEMERAL_MESSAGE defaultValue:NO];
        
        BOOL isTextToSend = NO;
        
        if ([self.messageTextView.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]].length > 0) {
            isTextToSend = YES;
        }
        
        if (isTextToSend) {
            if (allowCopyText || allowCopyFile) {
                self.allowCopy = YES;
            }
        } else {
            self.allowCopy = allowCopyFile;
        }
        
        int64_t timeout = [[spaceSettings getStringWithName:PROPERTY_TIMEOUT_EPHEMERAL_MESSAGE defaultValue:[NSString stringWithFormat:@"%d", DEFAULT_TIMEOUT_MESSAGE]] integerValue];
        self.expireTimeout = timeout;
        [menuSendOptionsView openMenu:self.allowCopy allowEphemeralMessage:allowEphemeral timeout:timeout];
    }
}

- (void)send {
    DDLogVerbose(@"%@ send", LOG_TAG);
    
    TLSpaceSettings *spaceSettings = self.currentSpace.settings;
    if ([self.currentSpace.settings getBooleanWithName:PROPERTY_DEFAULT_MESSAGE_SETTINGS defaultValue:YES]) {
        spaceSettings = self.twinmeContext.defaultSpaceSettings;
    }
    
    BOOL allowCopyText = spaceSettings.messageCopyAllowed;
    BOOL allowCopyFile = spaceSettings.fileCopyAllowed;
    BOOL allowEphemeral = [spaceSettings getBooleanWithName:PROPERTY_ALLOW_EPHEMERAL_MESSAGE defaultValue:NO];
    int64_t timeout = [[spaceSettings getStringWithName:PROPERTY_TIMEOUT_EPHEMERAL_MESSAGE defaultValue:[NSString stringWithFormat:@"%d", DEFAULT_TIMEOUT_MESSAGE]]integerValue];
    if (self.menuSendOptionsOpen) {
        allowCopyText = self.allowCopy;
        allowCopyFile = self.allowCopy;
        allowEphemeral = self.allowEphemeralMessage;
        timeout = self.expireTimeout;
    }
    
    if (!allowEphemeral) {
        timeout = 0;
    }
    
    [self send:allowCopyText allowCopyFile:allowCopyFile timeout:timeout];
}

- (void)showWarningFile {
    DDLogVerbose(@"%@ showWarningFile", LOG_TAG);
    
    DefaultConfirmView *defaultConfirmView = [[DefaultConfirmView alloc] init];
    defaultConfirmView.bottomSheetViewDelegate = self;
    defaultConfirmView.forceDarkMode = YES;
    
    [defaultConfirmView initWithTitle:TwinmeLocalizedString(@"account_migration_view_state_send_files", nil) message:TwinmeLocalizedString(@"conversation_view_send_file_warning", nil) image:nil avatar:nil action: TwinmeLocalizedString(@"application_confirm", nil) actionColor:nil cancel:TwinmeLocalizedString(@"application_cancel", nil)];

    [self.view addSubview:defaultConfirmView];
    [defaultConfirmView showConfirmView];
}

- (void)showWarningOriginalSize:(long long)size {
    DDLogVerbose(@"%@ showWarningOriginalSize", LOG_TAG);
    
    DefaultConfirmView *defaultConfirmView = [[DefaultConfirmView alloc] init];
    defaultConfirmView.bottomSheetViewDelegate = self;
    defaultConfirmView.forceDarkMode = YES;
    defaultConfirmView.tag = WARNING_ORIGINAL_SIZE_TAG;
    
    NSByteCountFormatter *formatter = [[NSByteCountFormatter alloc] init];
    formatter.countStyle = NSByteCountFormatterCountStyleFile;
    
    NSMutableString *message = [[NSMutableString alloc] initWithString:[NSString stringWithFormat: TwinmeLocalizedString(@"conversation_view_send_quality_size", nil), [formatter stringFromByteCount:size]]];
    [message appendString:@"\n\n"];
    [message appendString:TwinmeLocalizedString(@"conversation_view_send_quality_warning", nil)];
    
    [defaultConfirmView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil) message:message image:nil avatar:nil action: TwinmeLocalizedString(@"conversation_view_send_quality_standard", nil) actionColor:nil cancel:TwinmeLocalizedString(@"conversation_view_media_quality_original", nil)];

    [self.view addSubview:defaultConfirmView];
    [defaultConfirmView showConfirmView];
}
    
@end
