/*   Copyright 2018-2021 Prebid.org, Inc.

 Licensed under the Apache License, Version 2.0 (the "License");
 you may not use this file except in compliance with the License.
 You may obtain a copy of the License at

 http://www.apache.org/licenses/LICENSE-2.0

 Unless required by applicable law or agreed to in writing, software
 distributed under the License is distributed on an "AS IS" BASIS,
 WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 See the License for the specific language governing permissions and
 limitations under the License.
 */

#import <Foundation/Foundation.h>

//MARK: MRAID Actions
typedef NSString * _Nonnull SWPBMMRAIDAction NS_TYPED_ENUM;
// Debug
FOUNDATION_EXPORT SWPBMMRAIDAction const SWPBMMRAIDActionLog;
// MRAID 1
FOUNDATION_EXPORT SWPBMMRAIDAction const SWPBMMRAIDActionOpen;
FOUNDATION_EXPORT SWPBMMRAIDAction const SWPBMMRAIDActionClose;
FOUNDATION_EXPORT SWPBMMRAIDAction const SWPBMMRAIDActionExpand;
// MRAID 2
FOUNDATION_EXPORT SWPBMMRAIDAction const SWPBMMRAIDActionResize;
FOUNDATION_EXPORT SWPBMMRAIDAction const SWPBMMRAIDActionStorePicture;
FOUNDATION_EXPORT SWPBMMRAIDAction const SWPBMMRAIDActionCreateCalendarEvent;
FOUNDATION_EXPORT SWPBMMRAIDAction const SWPBMMRAIDActionPlayVideo;
FOUNDATION_EXPORT SWPBMMRAIDAction const SWPBMMRAIDActionOnOrientationPropertiesChanged;
// MRAID 3
FOUNDATION_EXPORT SWPBMMRAIDAction const SWPBMMRAIDActionUnload;
// ---- end MRAID Actions

// mraid enums and structs
typedef NSString * _Nonnull SWPBMMRAIDPlacementType NS_TYPED_ENUM;
FOUNDATION_EXPORT SWPBMMRAIDPlacementType const SWPBMMRAIDPlacementTypeInline;
FOUNDATION_EXPORT SWPBMMRAIDPlacementType const SWPBMMRAIDPlacementTypeInterstitial;

typedef NSString * _Nonnull SWPBMMRAIDFeature NS_TYPED_ENUM;
FOUNDATION_EXPORT SWPBMMRAIDFeature const SWPBMMRAIDFeatureSMS;
FOUNDATION_EXPORT SWPBMMRAIDFeature const SWPBMMRAIDFeaturePhone;
FOUNDATION_EXPORT SWPBMMRAIDFeature const SWPBMMRAIDFeatureCalendar;
FOUNDATION_EXPORT SWPBMMRAIDFeature const SWPBMMRAIDFeatureSavePicture;
FOUNDATION_EXPORT SWPBMMRAIDFeature const SWPBMMRAIDFeatureInlineVideo;
FOUNDATION_EXPORT SWPBMMRAIDFeature const SWPBMMRAIDFeatureLocation;
FOUNDATION_EXPORT SWPBMMRAIDFeature const SWPBMMRAIDFeatureVPAID;

// Class interfaces moved to SWPBMMRAIDConstants.swift (available via PrebidMobile-Swift.h).
// Import SWSwiftImport.h to use SWPBMMRAIDParseKeys, SWPBMMRAIDValues,
// SWPBMMRAIDCloseButtonPosition, SWPBMMRAIDCloseButtonSize,
// SWPBMMRAIDExpandProperties (NS_SWIFT_NAME SWPBMMRAIDExpandProperties),
// SWPBMMRAIDResizeProperties (NS_SWIFT_NAME SWPBMMRAIDResizeProperties),
// and SWPBMMRAIDConstants.
