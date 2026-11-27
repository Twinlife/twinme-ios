/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

typedef NS_OPTIONS(NSUInteger, ConversationPastableMediaType) {
    ConversationPastableMediaTypeNone = 0,
    ConversationPastableMediaTypePNG = 1 << 0,
    ConversationPastableMediaTypeJPEG = 1 << 1,
    ConversationPastableMediaTypeTIFF = 1 << 2,
    ConversationPastableMediaTypeGIF = 1 << 3,
    ConversationPastableMediaTypeMOV = 1 << 4,
    ConversationPastableMediaTypeAll = NSUIntegerMax
};

static NSString * const ConversationTextViewPastedItemMediaType = @"ConversationTextViewPastedItemMediaType";
static NSString * const ConversationTextViewPastedItemData = @"ConversationTextViewPastedItemData";
static NSString * const ConversationTextViewPastedItemSendAutomatically = @"ConversationTextViewPastedItemSendAutomatically";

@protocol ConversationTextViewPasteDelegate <NSObject>

- (void)didPasteStringContent:(NSString *)text;

- (void)didPasteMediaContent:(NSDictionary *)userInfo;

@end

//
// Interface: ConversationTextView
//

@interface ConversationTextView : UITextView

@property (nonatomic, copy) NSString *placeholder;
@property (nonatomic) ConversationPastableMediaType pastableMediaTypes;
@property (nonatomic, weak) id<ConversationTextViewPasteDelegate> conversationPasteDelegate;


- (void)clearTextAndUndo:(BOOL)clearUndo;

@end
