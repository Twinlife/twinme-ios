/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "AuthenticatorRequestViewController.h"

#import <Utils/NSString+Utils.h>

#import <TwinmeCommon/AlertMessageView.h>
#import <TwinmeCommon/AuthenticateService.h>
#import <Twinlife/TLImageService.h>
#import <Twinme/TLAuthenticatorProtocol.h>
#import <Twinme/TLTwinmeContext.h>

#import <TwinmeCommon/DefaultConfirmView.h>
#import "TwinmeTextField.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static const CGFloat DESIGN_TEXTFIELD_MARGIN = 20;

#define ICON_BACKGROUND_COLOR [UIColor colorWithRed:213./255. green:213./255. blue:213./255. alpha:1.0]

//
// Interface: AuthenticatorRequestViewController
//

@interface AuthenticatorRequestViewController () <UITextFieldDelegate, AlertMessageViewDelegate, AuthenticateServiceDelegate>

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *avatarContainerViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *avatarContainerViewTopConstraint;
@property (weak, nonatomic) IBOutlet UIView *avatarContainerView;
@property (weak, nonatomic) IBOutlet UIImageView *avatarView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *iconViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIView *iconView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *iconImageViewHeightConstraint;
@property (weak, nonatomic) IBOutlet UIImageView *iconImageView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *titleLabelTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *titleLabelWidthConstraint;
@property (weak, nonatomic) IBOutlet UILabel *titleLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *messageLabelTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *messageLabelWidthConstraint;
@property (weak, nonatomic) IBOutlet UILabel *messageLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCodeViewTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCodeViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCodeViewWidthConstraint;
@property (weak, nonatomic) IBOutlet UIView *enterCodeView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCode1TextFieldWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCode1TextFieldTrailingConstraint;
@property (weak, nonatomic) IBOutlet TwinmeTextField *enterCode1TextField;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCode2TextFieldWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCode2TextFieldTrailingConstraint;
@property (weak, nonatomic) IBOutlet TwinmeTextField *enterCode2TextField;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCode3TextFieldWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCode3TextFieldTrailingConstraint;
@property (weak, nonatomic) IBOutlet TwinmeTextField *enterCode3TextField;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCode4TextFieldWidthConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCode4TextFieldTrailingConstraint;
@property (weak, nonatomic) IBOutlet TwinmeTextField *enterCode4TextField;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCode5TextFieldWidthConstraint;
@property (weak, nonatomic) IBOutlet TwinmeTextField *enterCode5TextField;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterCode6TextFieldWidthConstraint;
@property (weak, nonatomic) IBOutlet TwinmeTextField *enterCode6TextField;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *confirmViewTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *confirmViewHeightConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *confirmViewWidthConstraint;
@property (weak, nonatomic) IBOutlet UIView *confirmView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *confirmLabelWidthConstraint;
@property (weak, nonatomic) IBOutlet UILabel *confirmLabel;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterMessageLabelTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *enterMessageLabelWidthConstraint;
@property (weak, nonatomic) IBOutlet UILabel *enterMessageLabel;
@property (nonatomic) UIView *overlayView;
@property (nonatomic) UIActivityIndicatorView *activityIndicatorView;

@property (nonatomic) BOOL enableConfirmView;

@property (nonatomic) AuthenticateService *authenticateService;
@property (nonatomic) NSString *requestId;
@property (nonatomic) int64_t deadline;
@property (nonatomic) NSString *serviceName;
@property (nonatomic) BOOL isBindRequest;
@property (nonatomic) BOOL requestInProgress;
@property (nonatomic) BOOL finishAlert;
@property (nonatomic, nullable) NSTimer *deadlineTimer;
@property (nonatomic, nullable) TLImageId *avatarId;

@end

//
// Implementation: AuthenticatorRequestViewController
//

#undef LOG_TAG
#define LOG_TAG @"AuthenticatorRequestViewController"

@implementation AuthenticatorRequestViewController

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    
    if (self) {
        _enableConfirmView = NO;
        _finishAlert = NO;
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
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(didPasteItemNotification:) name:TwinmeTextFieldDidPasteItemNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(deleteBackwardNotification:) name:TwinmeTextFieldDeleteBackWardNotification object:nil];
    
    [self checkRequestDeadLine];
    
    if (!self.finishAlert && self.deadline > 0) {
        NSTimeInterval interval = (self.deadline - [[NSDate date] timeIntervalSince1970] * 1000) / 1000.0;
        self.deadlineTimer = [NSTimer scheduledTimerWithTimeInterval:interval + 1
                                                             target:self
                                                           selector:@selector(checkRequestDeadLine)
                                                           userInfo:nil
                                                            repeats:NO];
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    DDLogVerbose(@"%@ viewWillDisappear: %@", LOG_TAG, animated ? @"YES" : @"NO");
    
    [super viewWillDisappear:animated];

    [self.deadlineTimer invalidate];
    self.deadlineTimer = nil;
    
    [[NSNotificationCenter defaultCenter] removeObserver:self name:TwinmeTextFieldDidPasteItemNotification object:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:TwinmeTextFieldDeleteBackWardNotification object:nil];
}

- (void)viewDidAppear:(BOOL)animated {
    DDLogVerbose(@"%@ viewDidAppear", LOG_TAG);
    
    [super viewDidAppear:animated];

    if (!self.finishAlert) {
        [self.enterCode1TextField becomeFirstResponder];
    }
}

- (void)initWithAuthRequest:(nonnull NSString *)requestId isBindRequest:(BOOL)isBindRequest
               serviceName:(nonnull NSString *)serviceName avatarId:(nullable TLImageId *)avatarId
                  deadline:(int64_t)deadline {
    DDLogVerbose(@"%@ initWithAuthRequest: %@ isBindRequest: %@ serviceName: %@ avatarId: %@ deadline: %lld", LOG_TAG,
                 requestId, isBindRequest ? @"YES" : @"NO", serviceName, avatarId, deadline);
    
    self.authenticateService = [[AuthenticateService alloc] initWithTwinmeContext:self.twinmeContext delegate:self authRequestId:requestId];
   
    self.requestId = requestId;
    self.deadline = deadline;
    self.isBindRequest = isBindRequest;
    self.serviceName = serviceName;
    self.avatarId = avatarId;
}

- (void)didPasteItemNotification:(NSNotification *)notification {
    DDLogVerbose(@"%@ didPasteItemNotification: %@", LOG_TAG, notification);
    
    if (![notification.object isKindOfClass:[NSString class]]) {
        return;
    }
    NSString *pastedContent = (NSString *)notification.object;
    if (pastedContent.length > 5) {
        self.enterCode1TextField.text = [pastedContent substringWithRange:NSMakeRange(0, 1)].uppercaseString;
        self.enterCode2TextField.text = [pastedContent substringWithRange:NSMakeRange(1, 1)].uppercaseString;
        self.enterCode3TextField.text = [pastedContent substringWithRange:NSMakeRange(2, 1)].uppercaseString;
        self.enterCode4TextField.text = [pastedContent substringWithRange:NSMakeRange(3, 1)].uppercaseString;
        self.enterCode5TextField.text = [pastedContent substringWithRange:NSMakeRange(4, 1)].uppercaseString;
        self.enterCode6TextField.text = [pastedContent substringWithRange:NSMakeRange(5, 1)].uppercaseString;
        [self updateViews];
    }
}

- (void)deleteBackwardNotification:(NSNotification *)notification {
    DDLogVerbose(@"%@ deleteBackwardNotification: %@", LOG_TAG, notification);
    
    if (![notification.object isKindOfClass:[TwinmeTextField class]]) {
        return;
    }
    TwinmeTextField *twinmeTextField = (TwinmeTextField *)notification.object;
    
    if (twinmeTextField == self.enterCode1TextField) {
        self.enterCode1TextField.text = @"";
    } else if (twinmeTextField == self.enterCode2TextField) {
        if ([self.enterCode2TextField.text isEqualToString:@""]) {
            [self.enterCode1TextField becomeFirstResponder];
            self.enterCode1TextField.text = @"";
        } else {
            self.enterCode2TextField.text = @"";
        }
    } else if (twinmeTextField == self.enterCode3TextField) {
        if ([self.enterCode3TextField.text isEqualToString:@""]) {
            [self.enterCode2TextField becomeFirstResponder];
            self.enterCode2TextField.text = @"";
        } else {
            self.enterCode3TextField.text = @"";
        }
    } else if (twinmeTextField == self.enterCode4TextField) {
        if ([self.enterCode4TextField.text isEqualToString:@""]) {
            [self.enterCode3TextField becomeFirstResponder];
            self.enterCode3TextField.text = @"";
        } else {
            self.enterCode4TextField.text = @"";
        }
    } else if (twinmeTextField == self.enterCode5TextField) {
        if ([self.enterCode5TextField.text isEqualToString:@""]) {
            [self.enterCode4TextField becomeFirstResponder];
            self.enterCode4TextField.text = @"";
        } else {
            self.enterCode5TextField.text = @"";
        }
    } else if (twinmeTextField == self.enterCode6TextField) {
        if ([self.enterCode6TextField.text isEqualToString:@""]) {
            [self.enterCode5TextField becomeFirstResponder];
            self.enterCode5TextField.text = @"";
        } else {
            self.enterCode6TextField.text = @"";
        }
    }
    
    [self updateViews];
}

#pragma mark - InvitationCodeServiceDelegate

- (void)onCreateAuthenticator:(nonnull TLAuthenticator *)authenticator {
    DDLogVerbose(@"%@ onCreateAuthenticator: %@", LOG_TAG, authenticator);

    [self hideProgress];
    [self finish];
}

- (void)onCreateAuthenticatorError:(TLBaseServiceErrorCode)errorCode {
    DDLogVerbose(@"%@ onCreateAuthenticatorError: %u", LOG_TAG, errorCode);

    [self hideProgress];

    if (errorCode == TLBaseServiceErrorCodeExpired) {
        [self showExpirationAlert];
        return;
    }

    AlertMessageView *alertMessageView = [[AlertMessageView alloc] init];
    alertMessageView.alertMessageViewDelegate = self;
    [alertMessageView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil)
                           message:TwinmeLocalizedString(@"enter_invitation_code_view_error_message", nil)];
    [self.navigationController.view addSubview:alertMessageView];
    [alertMessageView showAlertView];
}

#pragma mark - AlertMessageViewDelegate

- (void)didCloseAlertMessage:(nonnull AlertMessageView *)alertMessageView {
    DDLogVerbose(@"%@ didCloseAlertMessage: %@", LOG_TAG, alertMessageView);
    
    [alertMessageView closeAlertView];
}

- (void)didFinishCloseAlertMessageAnimation:(nonnull AlertMessageView *)alertMessageView {
    DDLogVerbose(@"%@ didFinishCloseAlertMessageAnimation: %@", LOG_TAG, alertMessageView);
    
    [alertMessageView removeFromSuperview];
    
    if (self.finishAlert) {
        [self finish];
    } else {
        self.enterCode1TextField.text = @"";
        self.enterCode2TextField.text = @"";
        self.enterCode3TextField.text = @"";
        self.enterCode4TextField.text = @"";
        self.enterCode5TextField.text = @"";
        self.enterCode6TextField.text = @"";
        [self.enterCode1TextField becomeFirstResponder];
        [self updateViews];
    }
}

#pragma mark - UITextFieldDelegate

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    DDLogVerbose(@"%@ textFieldShouldReturn: %@", LOG_TAG, textField);
    
    [textField resignFirstResponder];
    return NO;
}

- (BOOL)textField:(UITextField *)textField shouldChangeCharactersInRange:(NSRange)range replacementString:(NSString *)string {
    DDLogVerbose(@"%@ textView: %@ shouldChangeCharactersInRange: %lu replacementString: %@", LOG_TAG, textField, (unsigned long)range.length, string);
    
    NSMutableCharacterSet *alphanumericCharacterSet = [NSMutableCharacterSet alphanumericCharacterSet];
    NSCharacterSet *characterSet = [NSCharacterSet characterSetWithCharactersInString:string];    
    return [alphanumericCharacterSet isSupersetOfSet:characterSet] && textField.text.length + (string.length - range.length) <= 1;
}

- (void)textFieldDidChange:(UITextField *)textField {
    DDLogVerbose(@"%@ textFieldDidChange: %@", LOG_TAG, textField);
    
    textField.text = [textField.text uppercaseString];
    
    if (textField == self.enterCode1TextField) {
        self.enterCode2TextField.keyboardType = [self getKeyboardType:textField.text];
        [self.enterCode2TextField becomeFirstResponder];
    } else if (textField == self.enterCode2TextField) {
        self.enterCode3TextField.keyboardType = [self getKeyboardType:textField.text];
        [self.enterCode3TextField becomeFirstResponder];
    } else if (textField == self.enterCode3TextField) {
        self.enterCode4TextField.keyboardType = [self getKeyboardType:textField.text];
        [self.enterCode4TextField becomeFirstResponder];
    } else if (textField == self.enterCode4TextField) {
        self.enterCode5TextField.keyboardType = [self getKeyboardType:textField.text];
        [self.enterCode5TextField becomeFirstResponder];
    } else if (textField == self.enterCode5TextField) {
        self.enterCode6TextField.keyboardType = [self getKeyboardType:textField.text];
        [self.enterCode6TextField becomeFirstResponder];
    }
    
    [self updateViews];
}

#pragma mark - Private Methods

- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    [self.view setBackgroundColor:Design.GREY_BACKGROUND_COLOR];
    
    UITapGestureRecognizer *tapGesture = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismissKeyboard)];
    tapGesture.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:tapGesture];
    
    UIBarButtonItem *cancelBarButtonItem = [[UIBarButtonItem alloc]initWithTitle:TwinmeLocalizedString(@"application_cancel", nil) style:UIBarButtonItemStylePlain target:self action:@selector(cancel:)];
    self.navigationItem.leftBarButtonItem = cancelBarButtonItem;
        
    if (self.isBindRequest) {
        [self setNavigationTitle:TwinmeLocalizedString(@"authenticator_view_pairing_request", nil)];
    } else {
        [self setNavigationTitle:TwinmeLocalizedString(@"authenticator_view_authentication", nil)];
    }
    
    self.avatarContainerViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.avatarContainerViewTopConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.avatarContainerView.clipsToBounds = YES;
    self.avatarContainerView.layer.cornerRadius = self.avatarContainerViewHeightConstraint.constant * 0.5f;
    self.avatarContainerView.layer.borderWidth = 3.f;
    self.avatarContainerView.layer.borderColor = [UIColor whiteColor].CGColor;
    
    self.avatarContainerView.layer.shadowOpacity = Design.SHADOW_OPACITY;
    self.avatarContainerView.layer.shadowOffset = Design.SHADOW_OFFSET;
    self.avatarContainerView.layer.shadowRadius = Design.SHADOW_RADIUS;
    self.avatarContainerView.layer.shadowColor = [UIColor blackColor].CGColor;
    self.avatarContainerView.layer.masksToBounds = NO;
    
    self.avatarView.clipsToBounds = YES;
    self.avatarView.layer.cornerRadius = self.avatarContainerViewHeightConstraint.constant * 0.5f;
    
    self.iconViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
   
    self.iconView.layer.cornerRadius = self.iconViewHeightConstraint.constant * 0.5f;
    self.iconView.layer.borderWidth = 3.f;
    self.iconView.layer.borderColor = [UIColor whiteColor].CGColor;
    
    self.iconView.layer.shadowOpacity = Design.SHADOW_OPACITY;
    self.iconView.layer.shadowOffset = Design.SHADOW_OFFSET;
    self.iconView.layer.shadowRadius = Design.SHADOW_RADIUS;
    self.iconView.layer.shadowColor = [UIColor blackColor].CGColor;
    self.iconView.layer.masksToBounds = NO;
    self.iconView.backgroundColor = ICON_BACKGROUND_COLOR;
    
    self.iconImageViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.iconImageView.image = [self.iconImageView.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    self.iconImageView.tintColor = [UIColor whiteColor];
    
    if (self.avatarId) {
        [[self.twinmeContext getImageService] getImageWithImageId:self.avatarId kind:TLImageServiceKindThumbnail
                                                        withBlock:^(TLBaseServiceErrorCode errorCode, UIImage *image) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (errorCode == TLBaseServiceErrorCodeSuccess && image) {
                    self.avatarView.image = image;
                } else {
                    [self hideAvatar];
                }
            });
        }];
    } else {
        [self hideAvatar];
    }
        
    self.titleLabelTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.titleLabelWidthConstraint.constant *= Design.WIDTH_RATIO;
    
    self.titleLabel.textColor = Design.FONT_COLOR_DEFAULT;
    self.titleLabel.font = Design.FONT_BOLD36;
    self.titleLabel.text = self.serviceName;
    
    self.messageLabelTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.messageLabelWidthConstraint.constant *= Design.WIDTH_RATIO;
    
    self.messageLabel.textColor = Design.FONT_COLOR_DEFAULT;
    self.messageLabel.font = Design.FONT_REGULAR34;
    
    if (self.isBindRequest) {
        self.messageLabel.text = [NSString stringWithFormat:TwinmeLocalizedString(@"authenticator_view_pairing_request_message", nil), self.serviceName];
    } else {
        self.messageLabel.text = [NSString stringWithFormat:TwinmeLocalizedString(@"authenticator_view_authenticate_message", nil), self.serviceName];
    }
    
    self.confirmViewTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.confirmViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.confirmViewWidthConstraint.constant *= Design.WIDTH_RATIO;
    
    self.confirmView.backgroundColor = Design.MAIN_COLOR;
    self.confirmView.userInteractionEnabled = YES;
    self.confirmView.isAccessibilityElement = YES;
    self.confirmView.alpha = 0.5;
    self.confirmView.layer.cornerRadius = Design.CONTAINER_RADIUS;
    self.confirmView.clipsToBounds = YES;
    self.confirmView.accessibilityLabel = TwinmeLocalizedString(@"application_confirm", nil);
    [self.confirmView addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleConfirmTapGesture:)]];
    
    self.confirmLabelWidthConstraint.constant *= Design.WIDTH_RATIO;
    self.confirmLabel.font = Design.FONT_BOLD36;
    self.confirmLabel.textColor = [UIColor whiteColor];
    self.confirmLabel.text = TwinmeLocalizedString(@"application_confirm", nil);
    
    self.enterMessageLabelTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.enterMessageLabelWidthConstraint.constant *= Design.WIDTH_RATIO;
    
    self.enterMessageLabel.font = Design.FONT_REGULAR32;
    self.enterMessageLabel.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterMessageLabel.text = TwinmeLocalizedString(@"authenticator_view_enter_code_message", nil);
    
    self.enterCodeViewTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.enterCodeViewHeightConstraint.constant *= Design.HEIGHT_RATIO;
    self.enterCodeViewWidthConstraint.constant *= Design.WIDTH_RATIO;
    
    self.enterCodeView.backgroundColor = [UIColor clearColor];
    
    CGFloat textFieldMargin = DESIGN_TEXTFIELD_MARGIN * Design.WIDTH_RATIO;
    CGFloat textFieldWith = (self.confirmViewWidthConstraint.constant - (textFieldMargin * 5)) / 6;
    
    self.enterCode1TextFieldWidthConstraint.constant = textFieldWith;
    self.enterCode1TextFieldTrailingConstraint.constant = DESIGN_TEXTFIELD_MARGIN * Design.WIDTH_RATIO;
    
    self.enterCode1TextField.clipsToBounds = YES;
    self.enterCode1TextField.delegate = self;
    self.enterCode1TextField.overrideDeleteBackWard = YES;
    self.enterCode1TextField.keyboardType = UIKeyboardTypePhonePad;
    self.enterCode1TextField.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    self.enterCode1TextField.font = Design.FONT_BOLD68;
    self.enterCode1TextField.textAlignment = NSTextAlignmentCenter;
    self.enterCode1TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode1TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode1TextField.tintColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode1TextField.layer.cornerRadius = Design.CONTAINER_RADIUS;
    self.enterCode1TextField.layer.borderWidth = 1;
    self.enterCode1TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    [self.enterCode1TextField addTarget:self action:@selector(textFieldDidChange:) forControlEvents:UIControlEventEditingChanged];
    
    self.enterCode2TextFieldWidthConstraint.constant = textFieldWith;
    self.enterCode2TextFieldTrailingConstraint.constant = DESIGN_TEXTFIELD_MARGIN * Design.WIDTH_RATIO;
    
    self.enterCode2TextField.clipsToBounds = YES;
    self.enterCode2TextField.delegate = self;
    self.enterCode2TextField.overrideDeleteBackWard = YES;
    self.enterCode2TextField.keyboardType = UIKeyboardTypePhonePad;
    self.enterCode2TextField.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    self.enterCode2TextField.font = Design.FONT_BOLD68;
    self.enterCode2TextField.textAlignment = NSTextAlignmentCenter;
    self.enterCode2TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode2TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode2TextField.tintColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode2TextField.layer.cornerRadius = Design.CONTAINER_RADIUS;
    self.enterCode2TextField.layer.borderWidth = 1;
    self.enterCode2TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    [self.enterCode2TextField addTarget:self action:@selector(textFieldDidChange:) forControlEvents:UIControlEventEditingChanged];
    
    self.enterCode3TextFieldWidthConstraint.constant = textFieldWith;
    self.enterCode3TextFieldTrailingConstraint.constant = DESIGN_TEXTFIELD_MARGIN * Design.WIDTH_RATIO;
    
    self.enterCode3TextField.clipsToBounds = YES;
    self.enterCode3TextField.delegate = self;
    self.enterCode3TextField.overrideDeleteBackWard = YES;
    self.enterCode3TextField.keyboardType = UIKeyboardTypePhonePad;
    self.enterCode3TextField.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    self.enterCode3TextField.font = Design.FONT_BOLD68;
    self.enterCode3TextField.textAlignment = NSTextAlignmentCenter;
    self.enterCode3TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode3TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode3TextField.tintColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode3TextField.layer.cornerRadius = Design.CONTAINER_RADIUS;
    self.enterCode3TextField.layer.borderWidth = 1;
    self.enterCode3TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    [self.enterCode3TextField addTarget:self action:@selector(textFieldDidChange:) forControlEvents:UIControlEventEditingChanged];
    
    self.enterCode4TextFieldWidthConstraint.constant = textFieldWith;
    self.enterCode4TextFieldTrailingConstraint.constant = DESIGN_TEXTFIELD_MARGIN * Design.WIDTH_RATIO;
    
    self.enterCode4TextField.clipsToBounds = YES;
    self.enterCode4TextField.delegate = self;
    self.enterCode4TextField.overrideDeleteBackWard = YES;
    self.enterCode4TextField.keyboardType = UIKeyboardTypePhonePad;
    self.enterCode4TextField.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    self.enterCode4TextField.font = Design.FONT_BOLD68;
    self.enterCode4TextField.textAlignment = NSTextAlignmentCenter;
    self.enterCode4TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode4TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode4TextField.tintColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode4TextField.layer.cornerRadius = Design.CONTAINER_RADIUS;
    self.enterCode4TextField.layer.borderWidth = 1;
    self.enterCode4TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    [self.enterCode4TextField addTarget:self action:@selector(textFieldDidChange:) forControlEvents:UIControlEventEditingChanged];
    
    self.enterCode5TextFieldWidthConstraint.constant = textFieldWith;
    
    self.enterCode5TextField.clipsToBounds = YES;
    self.enterCode5TextField.delegate = self;
    self.enterCode5TextField.overrideDeleteBackWard = YES;
    self.enterCode5TextField.keyboardType = UIKeyboardTypePhonePad;
    self.enterCode5TextField.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    self.enterCode5TextField.font = Design.FONT_BOLD68;
    self.enterCode5TextField.textAlignment = NSTextAlignmentCenter;
    self.enterCode5TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode5TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode5TextField.tintColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode5TextField.layer.cornerRadius = Design.CONTAINER_RADIUS;
    self.enterCode5TextField.layer.borderWidth = 1;
    self.enterCode5TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    [self.enterCode5TextField addTarget:self action:@selector(textFieldDidChange:) forControlEvents:UIControlEventEditingChanged];
    
    self.enterCode6TextFieldWidthConstraint.constant = textFieldWith;
    
    self.enterCode6TextField.clipsToBounds = YES;
    self.enterCode6TextField.delegate = self;
    self.enterCode6TextField.overrideDeleteBackWard = YES;
    self.enterCode6TextField.keyboardType = UIKeyboardTypePhonePad;
    self.enterCode6TextField.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    self.enterCode6TextField.font = Design.FONT_BOLD68;
    self.enterCode6TextField.textAlignment = NSTextAlignmentCenter;
    self.enterCode6TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode6TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode6TextField.tintColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode6TextField.layer.cornerRadius = Design.CONTAINER_RADIUS;
    self.enterCode6TextField.layer.borderWidth = 1;
    self.enterCode6TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    [self.enterCode6TextField addTarget:self action:@selector(textFieldDidChange:) forControlEvents:UIControlEventEditingChanged];
    
    self.overlayView = [[UIView alloc]initWithFrame:CGRectMake(0, 0, Design.DISPLAY_WIDTH, Design.DISPLAY_HEIGHT)];
    self.overlayView.backgroundColor = Design.OVERLAY_COLOR;
    self.overlayView.hidden = YES;
    
    self.activityIndicatorView = [[UIActivityIndicatorView alloc]initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.activityIndicatorView.color = [UIColor whiteColor];
    self.activityIndicatorView.hidesWhenStopped = YES;
    
    [self.overlayView addSubview:self.activityIndicatorView];
    
    [self.activityIndicatorView setCenter:CGPointMake(Design.DISPLAY_WIDTH * 0.5, Design.DISPLAY_HEIGHT * 0.5)];
    [self.navigationController.view addSubview:self.overlayView];
}

- (IBAction)cancel:(id)sender {
    DDLogVerbose(@"%@ cancel: %@", LOG_TAG, sender);
    
    if (self.isBindRequest) {
        [self.authenticateService declineBindRequest];
    }
    
    [self finish];
}

- (void)handleConfirmTapGesture:(UITapGestureRecognizer *)sender {
    DDLogVerbose(@"%@ handleConfirmTapGesture: %@", LOG_TAG, sender);
    
    if (sender.state == UIGestureRecognizerStateEnded) {
        [self hapticFeedBack:UIImpactFeedbackStyleHeavy];
        
        if (self.enableConfirmView) {
            if (self.requestInProgress) {
                return;
            }

            self.requestInProgress = YES;
            self.enableConfirmView = NO;
            self.confirmView.alpha = 0.5f;
            
            self.overlayView.hidden = NO;
            [self.activityIndicatorView startAnimating];
            
            [self dismissKeyboard];
            
            NSMutableString *invitationCode = [[NSMutableString alloc]initWithString:self.enterCode1TextField.text];
            [invitationCode appendString:self.enterCode2TextField.text];
            [invitationCode appendString:self.enterCode3TextField.text];
            [invitationCode appendString:self.enterCode4TextField.text];
            [invitationCode appendString:self.enterCode5TextField.text];
            [invitationCode appendString:self.enterCode6TextField.text];

            if (self.isBindRequest) {
                [self.authenticateService acceptBindRequestWithChallengeCode:invitationCode];
            } else {
                [self.authenticateService acceptAuthenticateRequestWithChallengeCode:invitationCode];
            }
        }
    }
}

- (void)finish {
    DDLogVerbose(@"%@ finish", LOG_TAG);

    [self.deadlineTimer invalidate];
    self.deadlineTimer = nil;
    [self.authenticateService dispose];
    
    [self dismissKeyboard];
    if (self.presentingViewController) {
        [self dismissViewControllerAnimated:YES completion:nil];
    } else {
        [self.navigationController popViewControllerAnimated:YES];
    }
}

- (void)dismissKeyboard {
    DDLogVerbose(@"%@ dismissKeyboard", LOG_TAG);
    
    [self.enterCode1TextField resignFirstResponder];
    [self.enterCode2TextField resignFirstResponder];
    [self.enterCode3TextField resignFirstResponder];
    [self.enterCode4TextField resignFirstResponder];
    [self.enterCode5TextField resignFirstResponder];
    [self.enterCode6TextField resignFirstResponder];
}

- (void)updateViews {
    DDLogVerbose(@"%@ updateViews", LOG_TAG);
    
    self.enableConfirmView = NO;
    
    if (![self.enterCode1TextField.text isEqual:@""]
        && ![self.enterCode2TextField.text isEqual:@""]
        && ![self.enterCode3TextField.text isEqual:@""]
        && ![self.enterCode4TextField.text isEqual:@""]
        && ![self.enterCode5TextField.text isEqual:@""]
        && ![self.enterCode6TextField.text isEqual:@""]) {
        self.enableConfirmView = YES;
    }
    
    if (self.requestInProgress || self.finishAlert) {
        self.enableConfirmView = NO;
    }
    self.confirmView.alpha = self.enableConfirmView ? 1.0f : 0.5f;
}

- (void)hideProgress {
    DDLogVerbose(@"%@ hideProgress", LOG_TAG);

    self.requestInProgress = NO;
    self.overlayView.hidden = YES;
    [self updateViews];
}

- (void)checkRequestDeadLine {
    DDLogVerbose(@"%@ checkRequestDeadLine", LOG_TAG);
    
    int64_t now = [[NSDate date] timeIntervalSince1970] * 1000;
    if (self.deadline > 0 && self.deadline <= now) {
        [self showExpirationAlert];
    }
}

- (void)showExpirationAlert {
    DDLogVerbose(@"%@ showExpirationAlert", LOG_TAG);

    if (self.finishAlert) {
        return;
    }

    self.finishAlert = YES;
    [self.deadlineTimer invalidate];
    self.deadlineTimer = nil;
    [self hideProgress];
    [self dismissKeyboard];

    AlertMessageView *alertMessageView = [[AlertMessageView alloc] init];
    alertMessageView.alertMessageViewDelegate = self;
    [alertMessageView initWithTitle:TwinmeLocalizedString(@"deleted_account_view_warning", nil)
                           message:TwinmeLocalizedString(@"authenticator_view_deadline_request_message", nil)];
    [self.navigationController.view addSubview:alertMessageView];
    [alertMessageView showAlertView];
}

- (UIKeyboardType)getKeyboardType:(NSString *)text {
    DDLogVerbose(@"%@ getKeyboardType: %@", LOG_TAG, text);
    
    NSCharacterSet *decimalDigitCharacterSet = [NSCharacterSet decimalDigitCharacterSet];
    NSCharacterSet *characterSet = [NSCharacterSet characterSetWithCharactersInString:text];

    if ([decimalDigitCharacterSet isSupersetOfSet:characterSet]) {
        return UIKeyboardTypePhonePad;
    }
    
    return UIKeyboardTypeDefault;
}

- (void)hideAvatar {
    DDLogVerbose(@"%@ hideAvatar", LOG_TAG);
    
    self.avatarContainerViewHeightConstraint.constant = 0;
    self.avatarContainerViewTopConstraint.constant = 0;
    self.iconViewHeightConstraint.constant = 0;
    self.avatarContainerView.hidden = YES;
    self.iconView.hidden = YES;
}

- (void)updateFont {
    DDLogVerbose(@"%@ updateFont", LOG_TAG);
    
    self.confirmLabel.font = Design.FONT_BOLD36;
    self.enterMessageLabel.font = Design.FONT_REGULAR32;
    
    self.enterCode1TextField.font = Design.FONT_BOLD68;
    self.enterCode2TextField.font = Design.FONT_BOLD68;
    self.enterCode3TextField.font = Design.FONT_BOLD68;
    self.enterCode4TextField.font = Design.FONT_BOLD68;
    self.enterCode5TextField.font = Design.FONT_BOLD68;
    self.enterCode6TextField.font = Design.FONT_BOLD68;
}

- (void)updateColor {
    DDLogVerbose(@"%@ updateColor", LOG_TAG);
    
    [super updateColor];
    
    [self.view setBackgroundColor:Design.GREY_BACKGROUND_COLOR];
    
    self.confirmView.backgroundColor = Design.MAIN_COLOR;
    
    self.enterMessageLabel.textColor = Design.FONT_COLOR_DEFAULT;
    
    self.enterCode1TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode1TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode1TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    self.enterCode2TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode2TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode2TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    self.enterCode3TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode3TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode3TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    self.enterCode4TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode4TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode4TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    self.enterCode5TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode5TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode5TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    self.enterCode6TextField.textColor = Design.FONT_COLOR_DEFAULT;
    self.enterCode6TextField.backgroundColor = Design.BOTTOM_SHEET_BACKGROUND_COLOR;
    self.enterCode6TextField.layer.borderColor = Design.BLACK_COLOR.CGColor;
    
    self.overlayView.backgroundColor = Design.OVERLAY_COLOR;
    
    if ([self.twinmeApplication darkModeEnable:[self currentSpaceSettings]]) {
        self.enterCode1TextField.keyboardAppearance = UIKeyboardAppearanceDark;
        self.enterCode2TextField.keyboardAppearance = UIKeyboardAppearanceDark;
        self.enterCode3TextField.keyboardAppearance = UIKeyboardAppearanceDark;
        self.enterCode4TextField.keyboardAppearance = UIKeyboardAppearanceDark;
        self.enterCode5TextField.keyboardAppearance = UIKeyboardAppearanceDark;
        self.enterCode6TextField.keyboardAppearance = UIKeyboardAppearanceDark;
    } else {
        self.enterCode1TextField.keyboardAppearance = UIKeyboardAppearanceLight;
        self.enterCode2TextField.keyboardAppearance = UIKeyboardAppearanceLight;
        self.enterCode3TextField.keyboardAppearance = UIKeyboardAppearanceLight;
        self.enterCode4TextField.keyboardAppearance = UIKeyboardAppearanceLight;
        self.enterCode5TextField.keyboardAppearance = UIKeyboardAppearanceLight;
        self.enterCode6TextField.keyboardAppearance = UIKeyboardAppearanceLight;
    }
}

@end
