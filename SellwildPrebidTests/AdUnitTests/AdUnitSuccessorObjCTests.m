/*   Copyright 2018-2019 Prebid.org, Inc.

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

#import <XCTest/XCTest.h>
#import "SWSwiftImport.h"

@interface AdUnitSuccessorObjCTests : XCTestCase

@end

@implementation AdUnitSuccessorObjCTests

NSString * const configId = @"1001-1";


//MARK: - SWPBBannerAdUnit
- (void)testBannerAdUnitCreation {
    SWPBAdUnit *adunit = [[SWPBBannerAdUnit alloc] initWithConfigId:configId size:CGSizeMake(300, 250)];
    XCTAssertNotNil(adunit);
}

- (void)testBannerParametersCreation {

    //given
    SWPBBannerAdUnit *bannerAdUnit = [[SWPBBannerAdUnit alloc] initWithConfigId:@"6ace8c7d-88c0-4623-8117-75bc3f0a2e45" size:CGSizeMake(300, 250)];
    
    SWPBBannerParameters* parameters = [[SWPBBannerParameters alloc] init];
    parameters.api = @[PBApi.VPAID_1, PBApi.VPAID_2];
    
    bannerAdUnit.bannerParameters = parameters;
    
    //when
    SWPBBannerParameters* testedBannerParameters = bannerAdUnit.bannerParameters;
    
    //then
    XCTAssertNotNil(testedBannerParameters);
    XCTAssertNotNil(testedBannerParameters.api);
    XCTAssertEqual(2, testedBannerParameters.api.count);
    XCTAssert([testedBannerParameters.api containsObject:[[PBApi alloc] initWithIntegerLiteral: 1]] && [testedBannerParameters.api containsObject:[[PBApi alloc] initWithIntegerLiteral: 2]]);

}

//MARK: - SWPBInterstitialAdUnit
- (void)testInterstitialAdUnitCreation {
    SWPBAdUnit *adunit = [[SWPBInterstitialAdUnit alloc] initWithConfigId:configId];
    XCTAssertNotNil(adunit);
}

- (void)testInterstitialAdUnitConvenienceCreation {
    SWPBAdUnit *adunit = [[SWPBInterstitialAdUnit alloc] initWithConfigId:configId minWidthPerc:50 minHeightPerc:70];
    XCTAssertNotNil(adunit);
}

- (void)testInstreamVideoAdUnitCreation {
    //when
    SWPBAdUnit *adunit = [[SWPBInstreamVideoAdUnit alloc] initWithConfigId:configId size:CGSizeMake(300, 250)];
    XCTAssertNotNil(adunit);
}

//MARK: - SWPBRewardedVideoAdUnit
- (void)testRewardedVideoAdUnitCreation {
    //when
    SWPBAdUnit *adunit = [[SWPBRewardedVideoAdUnit alloc] initWithConfigId:configId];
    XCTAssertNotNil(adunit);
}

//MARK: - VideoBaseAdUnit
- (void)testVideoParametersCreation {
    SWPBVideoParameters *parameters = [[SWPBVideoParameters alloc] initWithMimes:@[@"video/x-flv", @"video/mp4"]];
    
    parameters.api = @[PBApi.VPAID_1, PBApi.VPAID_2];
    parameters.maxBitrate = [[SWPBSingleContainerInt alloc] initWithIntegerLiteral: 1500];
    parameters.minBitrate = [[SWPBSingleContainerInt alloc] initWithIntegerLiteral: 300];;
    parameters.maxDuration = [[SWPBSingleContainerInt alloc] initWithIntegerLiteral: 30];
    parameters.minDuration = [[SWPBSingleContainerInt alloc] initWithIntegerLiteral: 5];
    parameters.playbackMethod = @[PBPlaybackMethod.AutoPlaySoundOn, PBPlaybackMethod.ClickToPlay];
    parameters.protocols = @[PBProtocols.VAST_2_0, PBProtocols.VAST_3_0];
    parameters.startDelay = PBStartDelay.PreRoll;
    
    //given
    SWPBBannerAdUnit *videoAdUnit = [[SWPBBannerAdUnit alloc] initWithConfigId:@"6ace8c7d-88c0-4623-8117-75bc3f0a2e45" size:CGSizeMake(300, 250)];
    videoAdUnit.adFormats = [NSSet setWithObject:SWPBAdFormat.video];
    videoAdUnit.videoParameters = parameters;
    
    SWPBInterstitialAdUnit *videoInterstitialAdUnit = [[SWPBInterstitialAdUnit alloc] initWithConfigId:@"6ace8c7d-88c0-4623-8117-75bc3f0a2e45"];
    videoInterstitialAdUnit.adFormats = [NSSet setWithObject:SWPBAdFormat.video];
    videoInterstitialAdUnit.videoParameters = parameters;
    
    SWPBRewardedVideoAdUnit *rewardedVideoAdUnit = [[SWPBRewardedVideoAdUnit alloc] initWithConfigId:@"6ace8c7d-88c0-4623-8117-75bc3f0a2e45"];
    rewardedVideoAdUnit.videoParameters = parameters;
    
    XCTAssert(videoAdUnit.videoParameters == parameters);
    XCTAssert(videoInterstitialAdUnit.videoParameters == parameters);
    XCTAssert(rewardedVideoAdUnit.videoParameters == parameters);
}

- (void)testVideoParametersSkippableIsWritable {
    SWPBVideoParameters *parameters = [[SWPBVideoParameters alloc] initWithMimes:@[@"video/mp4"]];

    XCTAssertNil(parameters.rawSkippable);

    [parameters setSkippable:YES];

    XCTAssertEqualObjects(parameters.rawSkippable, @1);

    [parameters setSkippable:NO];

    XCTAssertEqualObjects(parameters.rawSkippable, @0);
}

@end
