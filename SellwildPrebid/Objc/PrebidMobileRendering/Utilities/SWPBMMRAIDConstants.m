/*   Copyright 2018-2021 Prebid.org, Inc.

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

// NS_TYPED_ENUM constant definitions — class implementations moved to SWPBMMRAIDConstants.swift

#import "SWPBMMRAIDConstants.h"

//MARK: MRAID Actions
SWPBMMRAIDAction const SWPBMMRAIDActionLog                          = @"log";
SWPBMMRAIDAction const SWPBMMRAIDActionOpen                         = @"open";
SWPBMMRAIDAction const SWPBMMRAIDActionClose                        = @"close";
SWPBMMRAIDAction const SWPBMMRAIDActionExpand                       = @"expand";
SWPBMMRAIDAction const SWPBMMRAIDActionResize                       = @"resize";
SWPBMMRAIDAction const SWPBMMRAIDActionStorePicture                 = @"storepicture";
SWPBMMRAIDAction const SWPBMMRAIDActionCreateCalendarEvent          = @"createCalendarevent";
SWPBMMRAIDAction const SWPBMMRAIDActionPlayVideo                    = @"playVideo";
SWPBMMRAIDAction const SWPBMMRAIDActionOnOrientationPropertiesChanged = @"onOrientationPropertiesChanged";
SWPBMMRAIDAction const SWPBMMRAIDActionUnload                       = @"unload";

SWPBMMRAIDPlacementType const SWPBMMRAIDPlacementTypeInline         = @"inline";
SWPBMMRAIDPlacementType const SWPBMMRAIDPlacementTypeInterstitial   = @"interstitial";

SWPBMMRAIDFeature const SWPBMMRAIDFeatureSMS                        = @"sms";
SWPBMMRAIDFeature const SWPBMMRAIDFeaturePhone                      = @"tel";
SWPBMMRAIDFeature const SWPBMMRAIDFeatureCalendar                   = @"calendar";
SWPBMMRAIDFeature const SWPBMMRAIDFeatureSavePicture                = @"storePicture";
SWPBMMRAIDFeature const SWPBMMRAIDFeatureInlineVideo                = @"inlineVideo";
SWPBMMRAIDFeature const SWPBMMRAIDFeatureLocation                   = @"location";
SWPBMMRAIDFeature const SWPBMMRAIDFeatureVPAID                      = @"vpaid";
