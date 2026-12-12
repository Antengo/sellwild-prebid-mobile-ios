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
#import <CoreLocation/CoreLocation.h>
#import "SWSwiftImport.h"

@interface TargetingObjCTests : XCTestCase

@end

@implementation TargetingObjCTests

- (void)setUp {
    // Put setup code here. This method is called before the invocation of each test method in the class.
}

- (void)tearDown {
    SWPBTargeting.shared.coppa = nil;
    SWPBTargeting.shared.subjectToGDPR = nil;
    SWPBTargeting.shared.gdprConsentString = nil;
    SWPBTargeting.shared.purposeConsents = nil;
    
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"IABConsent_SubjectToGDPR"];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"IABConsent_SubjectToGDPR"];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"IABTCF_gdprApplies"];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"IABConsent_ConsentString"];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"IABTCF_TCString"];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"IABTCF_PurposeConsents"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    
    [SWPBTargeting.shared clearAppExtData];
    [SWPBTargeting.shared clearAppKeywords];
    [SWPBTargeting.shared clearAccessControlList];
}

- (void)testStoreURL {
    //given
    NSString *storeURL = @"https://itunes.apple.com/app/id123456789";
    
    //when
    SWPBTargeting.shared.storeURL = storeURL;
    NSString *result = SWPBTargeting.shared.storeURL;

    //then
    XCTAssertEqualObjects(storeURL, result);
}

- (void)testDomain {
    //given
    NSString *domain = @"appdomain.com";
    
    //when
    SWPBTargeting.shared.domain = domain;
    NSString *result = SWPBTargeting.shared.domain;

    //then
    XCTAssertEqualObjects(domain, result);
}

- (void)testItunesID {
    //given
    NSString *itunesID = @"54673893";
    
    //when
    SWPBTargeting.shared.itunesID = itunesID;
    NSString *result = SWPBTargeting.shared.itunesID;

    //then
    XCTAssertEqualObjects(itunesID, result);
}

- (void)testOmidPartnerNameAndVersion {
    //given
    NSString *partnerName = @"PartnerName";
    NSString *partnerVersion = @"1.0";
    
    //when
    SWPBTargeting.shared.omidPartnerName = partnerName;
    SWPBTargeting.shared.omidPartnerVersion = partnerVersion;

    //then
    XCTAssertEqualObjects(partnerName, SWPBTargeting.shared.omidPartnerName);
    XCTAssertEqualObjects(partnerVersion, SWPBTargeting.shared.omidPartnerVersion);
}

- (void)testLocation {
    
    //given
    CLLocation *location = [[CLLocation alloc] initWithLatitude:100 longitude:100];
    
    //when
    SWPBTargeting.shared.location = location;
    
    //then
    XCTAssertEqual(location, SWPBTargeting.shared.location);
    
}

//MARK: - COPPA
- (void)testSubjectToCOPPA {
    //given
    SWPBTargeting.shared.coppa = @(1);
    
    //then
    XCTAssertTrue([SWPBTargeting.shared.coppa isEqual:@(1)]);
    
    //defer
    SWPBTargeting.shared.coppa = nil;
}

//MARK: - GDPR Subject

- (void)testSubjectToGDPR_PB {
    //given
    NSNumber *subjectToGDPR1 = @YES;
    BOOL subjectToGDPR2 = YES;
    NSNumber *subjectToGDPR3 = @YES;
    NSNumber *subjectToGDPR4 = nil;
    
    //when
    [SWPBTargeting.shared setSubjectToGDPR:subjectToGDPR1];
    NSNumber *result1 = [SWPBTargeting.shared getSubjectToGDPR];
    
    [SWPBTargeting.shared setSubjectToGDPR:[NSNumber numberWithBool:subjectToGDPR2]];
    BOOL result2 = [[SWPBTargeting.shared getSubjectToGDPR] boolValue];
    
    [SWPBTargeting.shared setSubjectToGDPR:subjectToGDPR3];
    BOOL result3 = [SWPBTargeting.shared getSubjectToGDPR];
    
    [SWPBTargeting.shared setSubjectToGDPR:subjectToGDPR4];
    NSNumber *result4 = [SWPBTargeting.shared getSubjectToGDPR];

    //then
    XCTAssertEqualObjects(subjectToGDPR1, result1);
    XCTAssertEqual(subjectToGDPR2, result2);
    XCTAssertEqual(YES, result3);
    XCTAssertNil(result4);
    
}

//MARK: - GDPR Consent
- (void)testGdprConsentStringPB {
    //given
    SWPBTargeting.shared.gdprConsentString = @"testconsent PB";
    
    //when
    NSString *gdprConsent = SWPBTargeting.shared.gdprConsentString;

    //then
    XCTAssertEqualObjects(@"testconsent PB", gdprConsent);
    
    //defer
    SWPBTargeting.shared.gdprConsentString = nil;
}

//MARK: - PurposeConsents
- (void)testPurposeConsentsPB {
    //given
    NSString *purposeConsents = @"100000000000000000000000";
    SWPBTargeting.shared.purposeConsents = purposeConsents;
    
    //when
    NSString *result = SWPBTargeting.shared.purposeConsents;

    //then
    XCTAssertEqualObjects(purposeConsents, result);
    
    //defer
    SWPBTargeting.shared.purposeConsents = nil;
}

- (void)testGetDeviceAccessConsent {
    //given
    SWPBTargeting.shared.purposeConsents = @"100000000000000000000000";

    //when
    NSNumber *deviceAccessConsent = [SWPBTargeting.shared getDeviceAccessConsentObjc];

    //then
    XCTAssertEqual(1, deviceAccessConsent.intValue);
    
    //defer
    SWPBTargeting.shared.purposeConsents = nil;
}

- (void)testAccessControlList {
    //given
    NSString *bidderName = @"test-bidder";
    
    //when
    [SWPBTargeting.shared addBidderToAccessControlList:bidderName];
    [SWPBTargeting.shared removeBidderFromAccessControlList:bidderName];
    [SWPBTargeting.shared clearAccessControlList];
}

// MARK: - app.ext.data

- (void)testExtData {
     //given
     NSString *key = @"key1";
     NSString *value = @"value10";
     NSMutableSet *set = [[NSMutableSet alloc] initWithArray:@[@"a", @"b"]];

     //when
     [SWPBTargeting.shared addAppExtDataWithKey:key value:value];
     [SWPBTargeting.shared updateAppExtDataWithKey:key value:set];
     [SWPBTargeting.shared removeAppExtDataFor:key];
     [SWPBTargeting.shared clearAppExtData];
 }

- (void)testUserKeyword {
    //given
    NSString *keyword = @"keyword";
    NSMutableSet *set = [[NSMutableSet alloc] initWithArray:@[@"a", @"b"]];
    
    //when
    [SWPBTargeting.shared addUserKeyword:keyword];
    [SWPBTargeting.shared addUserKeywords:set];
    [SWPBTargeting.shared removeUserKeyword:keyword];
    [SWPBTargeting.shared clearUserKeywords];
}

// MARK: - app.keywords

- (void)testExtKeyword {
    //given
    NSString *keyword = @"keyword";
    NSMutableSet *set = [[NSMutableSet alloc] initWithArray:@[@"a", @"b"]];
    
    //when
    [SWPBTargeting.shared addAppKeyword:keyword];
    [SWPBTargeting.shared addAppKeywords:set];
    [SWPBTargeting.shared removeAppKeyword:keyword];
    [SWPBTargeting.shared clearAppKeywords];
}

@end
