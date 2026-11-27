/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "ConversationTextView.h"

#import <TwinmeCommon/Design.h>

#import <Utils/NSString+Utils.h>

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

//
// Interface: ConversationTextView
//

@interface ConversationTextView ()

@property (nonatomic, strong) UILabel *placeholderLabel;

- (void)initViews;

@end

//
// Implementation: ConversationTextView
//

#undef LOG_TAG
#define LOG_TAG @"ConversationTextView"

@implementation ConversationTextView

#pragma mark - UIView

- (instancetype)initWithFrame:(CGRect)frame {
    DDLogVerbose(@"%@ initWithFrame", LOG_TAG);
    
    self = [super initWithFrame:frame];
    if (self) {
        [self initViews];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    DDLogVerbose(@"%@ initWithCoder: %@", LOG_TAG, coder);
    
    self = [super initWithCoder:coder];
    if (self) {
        [self initViews];
    }
    return self;
}

- (void)layoutSubviews {
    DDLogVerbose(@"%@ layoutSubviews", LOG_TAG);
    
    [super layoutSubviews];
    
    [self setupPlaceholderFrame];
}

- (void)setText:(NSString *)text {
    DDLogVerbose(@"%@ setText: %@", LOG_TAG, text);
    
    [super setText:text];
    
    [self updatePlaceholder];
}

- (void)setFont:(UIFont *)font {
    DDLogVerbose(@"%@ setFont: %@", LOG_TAG, font);
    
    [super setFont:font];
    
    self.placeholderLabel.font = font;
    [self setupPlaceholderFrame];
}

- (void)setTextContainerInset:(UIEdgeInsets)textContainerInset {
    DDLogVerbose(@"%@ setTextContainerInset", LOG_TAG);
    
    [super setTextContainerInset:textContainerInset];
    [self setupPlaceholderFrame];
}

- (void)setPlaceholder:(NSString *)placeholder {
    DDLogVerbose(@"%@ setPlaceholder: %@", LOG_TAG, placeholder);
    
    self.placeholderLabel.text = placeholder;
    self.accessibilityLabel = placeholder;
    [self updatePlaceholder];
    [self setupPlaceholderFrame];
}

- (void)clearTextAndUndo:(BOOL)clearUndo {
    DDLogVerbose(@"%@ clearTextAndUndo", LOG_TAG);
    
    self.text = @"";
    if (clearUndo) {
        [self.undoManager removeAllActions];
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:UITextViewTextDidChangeNotification object:self];
}

- (void)paste:(id)sender {
    DDLogVerbose(@"%@ paste", LOG_TAG);
    
    UIPasteboard *pasteboard = [UIPasteboard generalPasteboard];
    NSDictionary *mediaUserInfo = [self mediaUserInfoFromPasteboard:pasteboard];

    if (mediaUserInfo) {
        [self.conversationPasteDelegate didPasteMediaContent:mediaUserInfo];
        return;
    }

    if (pasteboard.string.length > 0) {
        [self.conversationPasteDelegate didPasteStringContent:pasteboard.string];
    }

    [super paste:sender];
}

- (BOOL)canPerformAction:(SEL)action withSender:(id)sender {
    DDLogVerbose(@"%@ canPerformAction: %@ withSender: %@", LOG_TAG, NSStringFromSelector(action), sender);

    if (action == @selector(paste:) && self.pastableMediaTypes != ConversationPastableMediaTypeNone) {
        UIPasteboard *pasteboard = [UIPasteboard generalPasteboard];
        if (pasteboard.hasImages || [pasteboard containsPasteboardTypes:@[
            @"public.png",
            @"public.jpeg",
            @"public.tiff",
            @"com.compuserve.gif",
            @"com.apple.quicktime-movie",
            @"public.mpeg-4"
        ]]) {
            return YES;
        }
    }

    return [super canPerformAction:action withSender:sender];
}

#pragma mark - UITextViewDelegate

- (void)textViewDidBeginEditing:(UITextView *)textView {
    DDLogVerbose(@"%@ textViewDidBeginEditing: %@", LOG_TAG, textView);
    
    [self updatePlaceholder];
}

- (void)textViewDidChange:(UITextView *)textView {
    DDLogVerbose(@"%@ textViewDidChange: %@", LOG_TAG, textView);
    
    [self updatePlaceholder];
}

- (void)textViewDidEndEditing:(UITextView *)textView {
    DDLogVerbose(@"%@ textViewDidEndEditing: %@", LOG_TAG, textView);
    
    [self updatePlaceholder];
}

- (void)updatePlaceholder {
    DDLogVerbose(@"%@ updatePlaceholder", LOG_TAG);
    
    self.placeholderLabel.hidden = self.text.length > 0;
}

- (void)textDidChange:(NSNotification *)notification {
    DDLogVerbose(@"%@ textDidChange", LOG_TAG);
    
    [self updatePlaceholder];
}


- (void)initViews {
    DDLogVerbose(@"%@ initViews", LOG_TAG);
    
    self.pastableMediaTypes = ConversationPastableMediaTypeNone;
    self.scrollsToTop = NO;
    
    self.placeholderLabel = [UILabel new];
    self.placeholderLabel.backgroundColor = [UIColor clearColor];
    self.placeholderLabel.font = self.font;
    self.placeholderLabel.text = TwinmeLocalizedString(@"conversation_view_message", nil);
    self.placeholderLabel.textAlignment = self.textAlignment;
    self.placeholderLabel.textColor = Design.PLACEHOLDER_COLOR;
    self.placeholderLabel.numberOfLines = 0;
    self.placeholderLabel.userInteractionEnabled = NO;
    [self addSubview:self.placeholderLabel];
    
    [self updatePlaceholder];
    [self setupPlaceholderFrame];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(textDidChange:) name:UITextViewTextDidChangeNotification object:self];
}

- (void)setupPlaceholderFrame {
    DDLogVerbose(@"%@ setupPlaceholderFrame", LOG_TAG);
    
    if (!self.placeholderLabel) {
        return;
    }

    CGFloat lineFragmentPadding = self.textContainer.lineFragmentPadding;
    UIEdgeInsets inset = self.textContainerInset;
    CGFloat x = inset.left + lineFragmentPadding;
    CGFloat y = inset.top;
    CGFloat width = CGRectGetWidth(self.bounds) - inset.left - inset.right - (lineFragmentPadding * 2);
    CGSize size = [self.placeholderLabel sizeThatFits:CGSizeMake(MAX(width, 0), CGFLOAT_MAX)];
    self.placeholderLabel.frame = CGRectMake(x, y, MAX(width, 0), size.height);
}

- (NSDictionary *)mediaUserInfoFromPasteboard:(UIPasteboard *)pasteboard {
    DDLogVerbose(@"%@ mediaUserInfoFromPasteboard: %@", LOG_TAG, pasteboard);
    
    if (self.pastableMediaTypes == ConversationPastableMediaTypeNone) {
        return nil;
    }

    if (pasteboard.images.count > 1) {
        return @{};
    }

    if (pasteboard.images.count == 1) {
        NSData *data = UIImageJPEGRepresentation(pasteboard.images.firstObject, 1.0);
        if (data) {
            return @{
                ConversationTextViewPastedItemMediaType: @(ConversationPastableMediaTypeJPEG),
                ConversationTextViewPastedItemData: data
            };
        }
    }

    NSDictionary<NSString *, NSNumber *> *types = @{
        @"public.png": @(ConversationPastableMediaTypePNG),
        @"public.jpeg": @(ConversationPastableMediaTypeJPEG),
        @"public.tiff": @(ConversationPastableMediaTypeTIFF),
        @"com.compuserve.gif": @(ConversationPastableMediaTypeGIF),
        @"com.apple.quicktime-movie": @(ConversationPastableMediaTypeMOV),
        @"public.mpeg-4": @(ConversationPastableMediaTypeMOV)
    };

    for (NSString *type in types) {
        NSData *data = [pasteboard dataForPasteboardType:type];
        if (data.length > 0) {
            return @{
                ConversationTextViewPastedItemMediaType: types[type],
                ConversationTextViewPastedItemData: data
            };
        }
    }

    return nil;
}

- (void)dealloc {
    DDLogVerbose(@"%@ dealloc", LOG_TAG);
    
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

@end
