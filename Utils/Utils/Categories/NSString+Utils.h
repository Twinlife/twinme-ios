/*
 *  Copyright (c) 2018-2023 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 *   Christian Jacquemot (Christian.Jacquemot@twinlife-systems.com)
 *   Stephane Carrez (Stephane.Carrez@twin.life)
 */

#import <UIKit/UIKit.h>

//
// Interface: NSString (Utils)
//

#define TwinmeLocalizedString(key, comment) NSLocalizedString((key), (comment))

#define TwinmeLocalizedStringFromTable(key, table, comment) NSLocalizedStringFromTable((key), (table), (comment))

@interface NSString (Utils)

+ (nonnull NSString *)convertWithLocale:(nonnull NSString *)string;

+ (nonnull NSString *)convertWithInterval:(NSTimeInterval)interval format:(nonnull NSString *)format;

+ (nonnull NSString *)formatTimeInterval:(NSTimeInterval)interval;

+ (nonnull NSString *)formatCallDateInterval:(NSTimeInterval)interval;

+ (nonnull NSString *)formatCallTimeInterval:(NSTimeInterval)interval;

+ (nonnull NSString *)formatBackupTimeInterval:(NSTimeInterval)interval isLastBackup:(BOOL)isLastBackup;

+ (nonnull NSString *)formatItemTimeInterval:(NSTimeInterval)interval;

+ (nonnull NSString *)localizedStringForKey:(nonnull NSString *)key replaceValue:(nullable NSString *)comment;

+ (nonnull NSString *)capitalizedFirstLetter:(nonnull NSString *)string;

+ (nonnull NSString *)formatTimeout:(int64_t)timeout;

+ (nonnull NSString *)firstCharacter:(nonnull NSString *)string;

+ (nonnull NSString *)formatTimeout:(int64_t)timeout;

+ (nonnull NSString *)capitalizeFirstCharacter:(nonnull NSString *)string;

+ (nonnull NSString *)convertEmoji:(nonnull NSString *)string;

+ (nullable NSUUID *)toUUID:(nonnull NSString *)string;

+ (nonnull NSString *)fromUUID:(nonnull NSUUID *)value;

+ (nonnull NSAttributedString *)formatText:(nonnull NSString *)text fontSize:(int)fontSize fontColor:(nonnull UIColor *)fontColor fontSearch:(nullable UIFont *)fontSearch;

+ (nonnull NSString *)copyFileName:(nonnull NSString *)fileName fileExtension:(nonnull NSString *)fileExtension urlToCopy:(nonnull NSURL *)urlToCopy;

@end
