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

import Foundation
import Network
import XCTest
@testable import SellwildPrebid

class ServerConnectionTest : XCTestCase {
    
    let strPostData = "TEST"
    let strResponse = "{\"foo\":\"bar\"}"
    let expectedJSONDict = ["foo":"bar"]
    let invalidURL = "\u{1F44D}"
    
    var didTalkToServerExpectation:XCTestExpectation!
    var responseHandledExpectation:XCTestExpectation!
    
    override func setUp() {
        MockServer.shared.reset()
    }
    
    override func tearDown() {
        MockServer.shared.reset()
        self.didTalkToServerExpectation = nil
        self.responseHandledExpectation = nil
        SellwildPrebid.shared.clearCustomHeaders()
    }
    
    func testSharedCreation() {
        let serverConnectionShared = PrebidServerConnection.shared
        XCTAssertNotNil(serverConnectionShared)
        
        XCTAssert(serverConnectionShared === PrebidServerConnection.shared)

        let serverConnectionInstance = PrebidServerConnection()
        XCTAssert(serverConnectionShared !== serverConnectionInstance)
    }
    
    func testFireAndForget() {
        self.didTalkToServerExpectation = self.expectation(description: "didTalkToServerExpectation")

        let connection = getMockedServerConnection()
        
        //Mock a server to respond with JSON (the response will be ignored by fireAndForget)
        let rule = MockServerRule(urlNeedle: "foo.com", mimeType:  MockServerMimeType.JS.rawValue, connectionID: connection.internalID, strResponse: strResponse)
        rule.statusCode = 123
        rule.responseHeaderFields["key"] = "val"
        rule.mockServerReceivedRequestHandler = { (urlRequest:URLRequest) in
            XCTAssertEqual(urlRequest.httpMethod, "GET")
            XCTAssertEqual(urlRequest.httpBody, nil)
            XCTAssertEqual(urlRequest.url?.absoluteString, "http://foo.com/bo?param_key=abc123")
            XCTAssertEqual(urlRequest.allHTTPHeaderFields!, [
                PrebidServerConnection.userAgentHeaderKey  : MockUserAgentService.mockUserAgent,
                PrebidServerConnection.isSWPBMRequestKey     : "True",
                PrebidServerConnection.internalIDKey       : connection.internalID.uuidString
                ])
            
            self.didTalkToServerExpectation.fulfill()
        }
        MockServer.shared.resetRules([rule])

        //Test
        connection.fireAndForget("http://foo.com/bo?param_key=abc123")
        
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }
    
    func testFireAndForgetWithInvalidURL() {
        self.didTalkToServerExpectation = self.expectation(description: "didTalkToServerExpectation")
        self.didTalkToServerExpectation.isInverted = true
        
        let connection = getMockedServerConnection()

        //Mock a server to respond with JSON (the response will be ignored by fireAndForget)
        let rule = MockServerRule(urlNeedle: "foo.com", mimeType:  MockServerMimeType.JS.rawValue, connectionID: connection.internalID, strResponse: strResponse)
        rule.statusCode = 123
        rule.responseHeaderFields["key"] = "val"
        rule.mockServerReceivedRequestHandler = { (urlRequest:URLRequest) in
            self.didTalkToServerExpectation.fulfill()
        }
        MockServer.shared.resetRules([rule])
        
        //Test
        connection.fireAndForget("http://foo.com/bo?param_key={abc123}")
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }

    func testGet() {
        self.didTalkToServerExpectation = self.expectation(description: "didTalkToServerExpectation")
        self.responseHandledExpectation = self.expectation(description: "responseHandledExpectation")
        
        let connection = getMockedServerConnection()

        //Mock a server to respond with JSON
        let rule = MockServerRule(urlNeedle: "foo.com", mimeType:  MockServerMimeType.JSON.rawValue, connectionID: connection.internalID, strResponse: self.strResponse)
        rule.statusCode = 123
        rule.responseHeaderFields["responseHeaderKey"] = "responseHeaderVal"
        rule.mockServerReceivedRequestHandler = { (urlRequest:URLRequest) in
            XCTAssertEqual(urlRequest.httpMethod, "GET")
            XCTAssertEqual(urlRequest.httpBody, nil)
            XCTAssertEqual(urlRequest.url?.absoluteString, "http://foo.com/bo?param_key=abc123")
            
            let expectedRequestHeaders = [
                PrebidServerConnection.userAgentHeaderKey  : MockUserAgentService.mockUserAgent,
                PrebidServerConnection.contentTypeKey      : PrebidServerConnection.contentTypeVal,
                PrebidServerConnection.isSWPBMRequestKey     : "True",
                PrebidServerConnection.internalIDKey       : connection.internalID.uuidString
            ]
            
            let actualRequestHeaders = urlRequest.allHTTPHeaderFields!
            XCTAssertEqual(expectedRequestHeaders, actualRequestHeaders, "expected \(expectedRequestHeaders), got \(actualRequestHeaders)")
            self.didTalkToServerExpectation.fulfill()
        }
        MockServer.shared.resetRules([rule])
        
        //Test
        connection.get("http://foo.com/bo?param_key=abc123", timeout:3.0, callback:{ (serverResponse:PrebidServerResponse) in
            XCTAssertNil(serverResponse.error, "\(String(describing: serverResponse.error))")
            XCTAssertEqual(serverResponse.statusCode, 123)

            let expectedResponseHeaders = [
                "responseHeaderKey":"responseHeaderVal",
                "Content-Type":"application/json",
                "Content-Length":"\(self.strResponse.count)"
            ]
            let actualResponseHeaders = serverResponse.responseHeaders!
            XCTAssertEqual(expectedResponseHeaders, actualResponseHeaders, "Expected \(expectedResponseHeaders), got \(actualResponseHeaders)")
            
            guard let jsonDict = serverResponse.jsonDict else {
                XCTFail("jsonDict is nil")
                return
            }
            
            guard let comparableJsonDict = jsonDict as? [String:String] else {
                XCTFail("Could not cast")
                return
            }
            
            SWPBMAssertEq(comparableJsonDict, self.expectedJSONDict)
            self.responseHandledExpectation.fulfill()
        })
        
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }

    func testGETWithInvalidURL() {
        self.didTalkToServerExpectation = unfulfilledExpectation(self, description: "didTalkToServerExpectation")

        let serverConnection = getMockedServerConnection()
        serverConnection.get(self.invalidURL, timeout: 0.5, callback: { (serverResponse) in
            XCTFail("PrebidServerConnection should not allow an HTTP request with invalid URL")
            self.didTalkToServerExpectation.fulfill()
        })

        self.waitForExpectations(timeout: 1, handler: nil)
    }

    func testHead() {
        self.didTalkToServerExpectation = self.expectation(description: "didTalkToServerExpectation")
        self.responseHandledExpectation = self.expectation(description: "responseHandledExpectation")
        
        let connection = getMockedServerConnection()

        //Mock a server to respond with JSON
        let rule = MockServerRule(urlNeedle: "foo.com", mimeType:  MockServerMimeType.JSON.rawValue, connectionID: connection.internalID, strResponse: self.strResponse)
        rule.statusCode = 123
        rule.responseHeaderFields["responseHeaderKey"] = "responseHeaderVal"
        
        rule.mockServerReceivedRequestHandler = { (urlRequest:URLRequest) in
            XCTAssertEqual(urlRequest.httpMethod, "HEAD")
            XCTAssertEqual(urlRequest.httpBody, nil)
            XCTAssertEqual(urlRequest.url?.absoluteString, "http://foo.com/bo?param_key=abc123")
            let expectedRequestHeaders = [
                PrebidServerConnection.userAgentHeaderKey  : MockUserAgentService.mockUserAgent,
                PrebidServerConnection.contentTypeKey      : PrebidServerConnection.contentTypeVal,
                PrebidServerConnection.isSWPBMRequestKey     : "True",
                PrebidServerConnection.internalIDKey       : connection.internalID.uuidString
            ]
            
            let actualRequestHeaders = urlRequest.allHTTPHeaderFields!
            XCTAssertEqual(expectedRequestHeaders, actualRequestHeaders, "expected \(expectedRequestHeaders), got \(actualRequestHeaders)")
            self.didTalkToServerExpectation.fulfill()
        }
        MockServer.shared.resetRules([rule])
        
        //Test
        connection.head("http://foo.com/bo?param_key=abc123", timeout:3.0, callback:{ (serverResponse:PrebidServerResponse) in
            XCTAssertNil(serverResponse.error, "\(String(describing: serverResponse.error))")
            XCTAssertEqual(serverResponse.statusCode, 123)
            let expectedResponseHeaders = [
                "responseHeaderKey":"responseHeaderVal",
                "Content-Type":"application/json",
                "Content-Length":"\(self.strResponse.count)"
            ]
            let actualResponseHeaders = serverResponse.responseHeaders!
            XCTAssertEqual(expectedResponseHeaders, actualResponseHeaders, "Expected \(expectedResponseHeaders), got \(actualResponseHeaders)")

            //There should be no body response even if the server audaciously responds with data.
            XCTAssertNil(serverResponse.rawData)
            XCTAssertNil(serverResponse.jsonDict)
            self.responseHandledExpectation.fulfill()
        })
        
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }

    func testHEADWithInvalidURL() {
        self.didTalkToServerExpectation = unfulfilledExpectation(self, description: "didTalkToServerExpectation")

        let serverConnection = getMockedServerConnection()
        serverConnection.head(self.invalidURL, timeout: 0.5, callback: { (serverResponse) in
            XCTFail("PrebidServerConnection should not allow an HTTP request with invalid URL")
            self.didTalkToServerExpectation.fulfill()
        })

        self.waitForExpectations(timeout: 1, handler: nil)
    }
    
    func testPost() {
        self.didTalkToServerExpectation = self.expectation(description: "didTalkToServerExpectation")
        self.responseHandledExpectation = self.expectation(description: "responseHandledExpectation")
        
        let connection = getMockedServerConnection()

        //Mock a server to respond with JSON
        let rule = MockServerRule(urlNeedle: "foo.com", mimeType:  MockServerMimeType.JSON.rawValue, connectionID: connection.internalID, strResponse: self.strResponse)
        rule.statusCode = 123
        rule.responseHeaderFields["responseHeaderKey"] = "responseHeaderVal"
        
        rule.mockServerReceivedRequestHandler = { (urlRequest:URLRequest) in
            self.didTalkToServerExpectation.fulfill()
            XCTAssertEqual(urlRequest.httpMethod, "POST")
            XCTAssertNil(urlRequest.httpBody)
            XCTAssertEqual(urlRequest.url?.absoluteString, "http://foo.com/bo?param_key=abc123")
            
            let expectedRequestHeaders = [
                PrebidServerConnection.userAgentHeaderKey  : MockUserAgentService.mockUserAgent,
                PrebidServerConnection.contentTypeKey      : PrebidServerConnection.contentTypeVal,
                PrebidServerConnection.isSWPBMRequestKey     :  "True",
                PrebidServerConnection.internalIDKey       : connection.internalID.uuidString,
                "Content-Length"                     : "\(self.strPostData.count)",
            ]
            let actualRequestHeaders = urlRequest.allHTTPHeaderFields!
            XCTAssertEqual(expectedRequestHeaders, actualRequestHeaders, "expected \(actualRequestHeaders), got \(actualRequestHeaders)")
        }
        MockServer.shared.resetRules([rule])
        
        let postData = strPostData.data(using: .utf8)!
        connection.post("http://foo.com/bo?param_key=abc123", data:postData, timeout:3.0, callback:{ (serverResponse:PrebidServerResponse) in
            XCTAssertNil(serverResponse.error, "\(String(describing: serverResponse.error))")
            XCTAssertEqual(serverResponse.statusCode, 123)
            let expectedResponseHeaderDict:[String:String] = [
                "responseHeaderKey":"responseHeaderVal",
                "Content-Type":"application/json",
                "Content-Length":"\(self.strResponse.count)",
            ]
            let actualResponseHeaderDict = serverResponse.responseHeaders!
            XCTAssertEqual(expectedResponseHeaderDict, actualResponseHeaderDict, "expected \(expectedResponseHeaderDict), got \(actualResponseHeaderDict)")
            
            guard let jsonDict = serverResponse.jsonDict else {
                XCTFail("jsonDict is nil")
                return
            }
            
            guard let comparableJsonDict = jsonDict as? [String:String] else {
                XCTFail("Could not cast")
                return
            }
            
            SWPBMAssertEq(comparableJsonDict, self.expectedJSONDict)
            self.responseHandledExpectation.fulfill()
        })
        
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }

    func testPOSTWithInvalidURL() {
        self.didTalkToServerExpectation = unfulfilledExpectation(self, description: "didTalkToServerExpectation")

        let serverConnection = getMockedServerConnection()
        serverConnection.post(self.invalidURL, data: strPostData.data(using: .utf8)!,timeout: 0.5, callback: { (serverResponse) in
            XCTFail("PrebidServerConnection should not allow an HTTP request with invalid URL")
            self.didTalkToServerExpectation.fulfill()
        })

        self.waitForExpectations(timeout: 1, handler: nil)
    }
    
    func testCustomHeaders() {
        let headerField = "X-JamboJambo"
        let headerValue = "value-of-the-header-field"
        
        SellwildPrebid.shared.clearCustomHeaders()
        SellwildPrebid.shared.addCustomHeader(name: headerField, value: headerValue)
        
        self.didTalkToServerExpectation = self.expectation(description: "didTalkToServerExpectation")
        self.responseHandledExpectation = self.expectation(description: "responseHandledExpectation")
        
        let connection = getMockedServerConnection()

        //Mock a server to respond with JSON
        let rule = MockServerRule(urlNeedle: "foo.com", mimeType:  MockServerMimeType.JSON.rawValue, connectionID: connection.internalID, strResponse: self.strResponse)
        rule.statusCode = 123
        rule.responseHeaderFields["responseHeaderKey"] = "responseHeaderVal"
        rule.mockServerReceivedRequestHandler = { (urlRequest:URLRequest) in
            XCTAssertEqual(urlRequest.httpMethod, "GET")
            XCTAssertEqual(urlRequest.httpBody, nil)
            XCTAssertEqual(urlRequest.url?.absoluteString, "http://foo.com/bo?param_key=abc123")
            
            var expectedRequestHeaders = [
                PrebidServerConnection.userAgentHeaderKey  : MockUserAgentService.mockUserAgent,
                PrebidServerConnection.contentTypeKey      : PrebidServerConnection.contentTypeVal,
                PrebidServerConnection.isSWPBMRequestKey     : "True",
                PrebidServerConnection.internalIDKey       : connection.internalID.uuidString
            ]
            
            expectedRequestHeaders.merge(dict: SellwildPrebid.shared.customHeaders)
            
            let actualRequestHeaders = urlRequest.allHTTPHeaderFields!
            XCTAssertEqual(expectedRequestHeaders, actualRequestHeaders, "expected \(expectedRequestHeaders), got \(actualRequestHeaders)")
            self.didTalkToServerExpectation.fulfill()
        }
        MockServer.shared.resetRules([rule])
        
        //Test
        connection.get("http://foo.com/bo?param_key=abc123", timeout:3.0, callback:{ (serverResponse:PrebidServerResponse) in
            XCTAssertNil(serverResponse.error, "\(String(describing: serverResponse.error))")
            XCTAssertEqual(serverResponse.statusCode, 123)

            let expectedResponseHeaders = [
                "responseHeaderKey":"responseHeaderVal",
                "Content-Type":"application/json",
                "Content-Length":"\(self.strResponse.count)"
            ]
            let actualResponseHeaders = serverResponse.responseHeaders!
            XCTAssertEqual(expectedResponseHeaders, actualResponseHeaders, "Expected \(expectedResponseHeaders), got \(actualResponseHeaders)")
            
            guard let jsonDict = serverResponse.jsonDict else {
                XCTFail("jsonDict is nil")
                return
            }
            
            guard let comparableJsonDict = jsonDict as? [String:String] else {
                XCTFail("Could not cast")
                return
            }
            
            SWPBMAssertEq(comparableJsonDict, self.expectedJSONDict)
            self.responseHandledExpectation.fulfill()
        })
        
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }

}

//Make a request for some arbitrary JSON and make sure it gets parsed.
class ServerConnectionTestJSON : XCTestCase {
    
    var callbackCalledExpectation:XCTestExpectation!
    
    func testJSON() {
        
        //Create a server connection
        let conn = UtilitiesForTesting.createConnectionForMockedTest()
        
        //Make a "server" that will respond with json specifying empty html as the ad content
        MockServer.shared.reset()
        let rule = MockServerRule(urlNeedle: "foo.com", mimeType:  MockServerMimeType.JSON.rawValue, connectionID: conn.internalID, fileName: "ACJEmptyHTML.json")
        rule.statusCode = 200
        MockServer.shared.resetRules([rule])

        //Run the test
        self.callbackCalledExpectation = self.expectation(description: "Expected PrebidServerConnection to fire callback")
        conn.post("http://foo.com", data:Data(), timeout:3.0, callback:{ (response:PrebidServerResponse) in
            self.callbackCalledExpectation.fulfill()
            XCTAssertEqual(response.statusCode, 200)

            guard let jsonDict = response.jsonDict else {
                XCTFail()
                return
            }
            
            guard let adsDict = jsonDict["ads"] as? JsonDictionary else {
                XCTFail()
                return
            }
            
            guard let adunits = adsDict["adunits"] as? [JsonDictionary] else {
                XCTFail()
                return
            }
            
            guard let adunit = adunits.first else {
                XCTFail()
                return
            }
            
            guard let chain = adunit["chain"] as? [JsonDictionary] else {
                XCTFail()
                return
            }
            
            guard let chainElement = chain.first else {
                XCTFail()
                return
            }
            
            guard let html = chainElement["html"] as? String else {
                XCTFail()
                return
            }
            
            XCTAssertEqual(html, "<div></div>")
        })
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }

    func testInvalidJSON() {
        self.callbackCalledExpectation = self.expectation(description: "Expected PrebidServerConnection to fire callback")

        let connection = getMockedServerConnection()

        let testURL = "test.com"
        let invalidJSONData = "{".data(using: .utf8)!
        let invalidJSONRule = MockServerRule(urlNeedle: testURL, mimeType:  MockServerMimeType.JSON.rawValue, connectionID: connection.internalID, data: invalidJSONData)
        MockServer.shared.resetRules([invalidJSONRule])

        connection.post(testURL, data: Data(), timeout: 0.5, callback: { (serverResponse) in
            guard let error = serverResponse.error else {
                XCTFail("Invalid JSON should generate an error")
                return
            }
            XCTAssertTrue(error.localizedDescription.SWPBMdoesMatch("JSON Parsing Error:"))
            XCTAssertNil(serverResponse.jsonDict)

            self.callbackCalledExpectation.fulfill()
        })

        self.waitForExpectations(timeout: 1, handler: nil)
    }
    
    func testValidResponseContentTypeJSON() {
        let connection = UtilitiesForTesting.createConnectionForMockedTest()
        
        MockServer.shared.reset()
        
        let rule = MockServerRule(
            urlNeedle: "foo.com",
            mimeType:  MockServerMimeType.JSON.rawValue,
            connectionID: connection.internalID,
            fileName: "ACJEmptyHTML.json"
        )
        
        rule.statusCode = 200
        MockServer.shared.resetRules([rule])

        self.callbackCalledExpectation = self.expectation(description: "Expected PrebidServerConnection to fire callback")
        
        connection.post("http://foo.com", data:Data(), timeout:3.0, callback:{ (response: PrebidServerResponse) in
            self.callbackCalledExpectation.fulfill()
            
            XCTAssertTrue(response.responseHeaders!.values.contains(MockServerMimeType.JSON.rawValue))
            
            XCTAssertNotNil(response.jsonDict)
        })
        
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }
    
    func testValidResponseContentTypeJSONWithCharsetInfo() {
        let connection = UtilitiesForTesting.createConnectionForMockedTest()
        
        MockServer.shared.reset()
        
        let rule = MockServerRule(
            urlNeedle: "foo.com",
            mimeType: MockServerMimeType.jsonCharset.rawValue,
            connectionID: connection.internalID,
            fileName: "ACJEmptyHTML.json"
        )
        
        rule.statusCode = 200
        
        MockServer.shared.resetRules([rule])

        self.callbackCalledExpectation = self.expectation(description: "Expected PrebidServerConnection to fire callback")
        
        connection.post("http://foo.com", data:Data(), timeout:3.0, callback:{ (response: PrebidServerResponse) in
            self.callbackCalledExpectation.fulfill()
            
            XCTAssertTrue(response.responseHeaders!.values.contains(MockServerMimeType.jsonCharset.rawValue))
        
            XCTAssertNotNil(response.jsonDict)
        })
        
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }
    
    func testInvalidResponseContentType() {
        let connection = UtilitiesForTesting.createConnectionForMockedTest()
        
        MockServer.shared.reset()
        
        let rule = MockServerRule(
            urlNeedle: "foo.com",
            mimeType: MockServerMimeType.XML.rawValue,
            connectionID: connection.internalID,
            data: "".data(using: .utf8)!
        )
        
        MockServer.shared.resetRules([rule])

        self.callbackCalledExpectation = self.expectation(description: "Expected PrebidServerConnection to fire callback")
        
        connection.post("http://foo.com", data:Data(), timeout:3.0, callback:{ (response: PrebidServerResponse) in
            self.callbackCalledExpectation.fulfill()
            
            XCTAssertTrue(response.responseHeaders!.values.contains(MockServerMimeType.XML.rawValue))
            
            XCTAssertNil(response.jsonDict)
        })
        
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }
}



//Make a request for some arbitrary JSON and make sure it gets parsed.
class ServerConnectionTestJSONSlow : XCTestCase {
    
    var callbackCalledExpectation:XCTestExpectation!
    
    func testJSON() {
        
        //Create a server connection
        let conn = UtilitiesForTesting.createConnectionForMockedTest()

        //MockServer that will respond with json specifying empty html as the ad content
        let rule = MockServerRuleSlow(urlNeedle: "foo.com", mimeType:  MockServerMimeType.JSON.rawValue, connectionID: conn.internalID, fileName: "ACJEmptyHTML.json")
        rule.statusCode = 200
        MockServer.shared.resetRules([rule])
        
        //Run the test
        self.callbackCalledExpectation = self.expectation(description: "Expected PrebidServerConnection to fire callback")
        conn.post("http://foo.com", data:Data(), timeout:30.0, callback:{ (response:PrebidServerResponse) in
            self.callbackCalledExpectation.fulfill()
            XCTAssertEqual(response.statusCode, 200)
            
            guard let jsonDict = response.jsonDict else {
                XCTFail()
                return
            }
            
            guard let adsDict = jsonDict["ads"] as? JsonDictionary else {
                XCTFail()
                return
            }
            
            guard let adunits = adsDict["adunits"] as? [JsonDictionary] else {
                XCTFail()
                return
            }
            
            guard let adunit = adunits.first else {
                XCTFail()
                return
            }
            
            guard let chain = adunit["chain"] as? [JsonDictionary] else {
                XCTFail()
                return
            }
            
            guard let chainElement = chain.first else {
                XCTFail()
                return
            }
            
            guard let html = chainElement["html"] as? String else {
                XCTFail()
                return
            }
            
            XCTAssertEqual(html, "<div></div>")
        })
        self.waitForExpectations(timeout: 30.0, handler: nil)
    }
    
}

class ServerConnectionTest_Redirect: XCTestCase {
    // Test how PrebidServerConnection responds to a 302 - resource moved temporarily
    // Ref: http://www.ietf.org/rfc/rfc2616.txt
    
    override func tearDown() {
        SellwildPrebid.shared.clearCustomHeaders()
    }
    
    func testServerResponse_GetReturns302() {
        
        let firstURL = "http://first.com"
        let secondURL = "http://second.com"
        let expectationFirstRuleHandled = self.expectation(description: "expectationFirstRuleHandled")
        let expectationSecondRuleHandled = self.expectation(description: "expectationSecondRuleHandled")
        let expectationResponseHandled = self.expectation(description: "expectationResponseHandled")
        let strResponse = "{\"foo\":\"bar\"}"
        let expectedJSONDict = ["foo":"bar"]
        
        let connection = getMockedServerConnection()

        //Mock a server to respond with a 302 redirect and then a real response
        MockServer.shared.reset()
        let firstRule = MockServerRuleRedirect(urlNeedle: firstURL, mimeType: MockServerMimeType.HTML.rawValue, connectionID: connection.internalID, strResponse:"")
        firstRule.redirectRequest = URLRequest(url: URL(string:secondURL)!)
        firstRule.redirectRequest?.allHTTPHeaderFields = [
            "foo":"bar",
            PrebidServerConnection.internalIDKey : connection.internalID.uuidString
        ]
        
        firstRule.mockServerReceivedRequestHandler = { (urlRequest:URLRequest) in
            SWPBMAssertEq(urlRequest.url?.absoluteString, firstURL)
            SWPBMAssertEq(urlRequest.httpMethod, "GET")
            SWPBMAssertEq(urlRequest.httpBody, nil)
            
            let expectedRequestHeaders = [
                PrebidServerConnection.userAgentHeaderKey  : MockUserAgentService.mockUserAgent,
                PrebidServerConnection.contentTypeKey      : PrebidServerConnection.contentTypeVal,
                PrebidServerConnection.isSWPBMRequestKey     : "True",
                PrebidServerConnection.internalIDKey       : connection.internalID.uuidString
            ]
            SWPBMAssertEq(expectedRequestHeaders, urlRequest.allHTTPHeaderFields)
            expectationFirstRuleHandled.fulfill()
        }
        
        let secondRule = MockServerRule(urlNeedle: secondURL, mimeType:  MockServerMimeType.JSON.rawValue, connectionID: connection.internalID, strResponse: strResponse)
        secondRule.mockServerReceivedRequestHandler = { (urlRequest:URLRequest) in
            SWPBMAssertEq(urlRequest.url?.absoluteString, secondURL)
            SWPBMAssertEq(urlRequest.httpMethod, "GET")
            SWPBMAssertEq(urlRequest.httpBody, nil)
            SWPBMAssertEq(urlRequest.allHTTPHeaderFields, [
                "foo":"bar",
                PrebidServerConnection.internalIDKey : connection.internalID.uuidString
                ])
            
            expectationSecondRuleHandled.fulfill()
        }
        MockServer.shared.resetRules([firstRule, secondRule])
        
        // Test PrebidServerConnection
        connection.get(firstURL, timeout:3.0, callback:{ (serverResponse: PrebidServerResponse) in
            
            //The result should be that the 302 is handled internally and we get back a 200.
            SWPBMAssertEq(serverResponse.statusCode, 200)
            
            guard let jsonDict = serverResponse.jsonDict as? [String:String] else {
                XCTFail("Unable to cast serverResponse.jsonDict! Value was \(String(describing: serverResponse.jsonDict))")
                return
            }
            SWPBMAssertEq(jsonDict, expectedJSONDict)
            
            SWPBMAssertEq(serverResponse.error as NSError?, nil)
            
            let expectedResponseHeaders = [
                "Content-Type":"application/json",
                "Content-Length":"\(strResponse.count)"
            ]
            SWPBMAssertEq(serverResponse.responseHeaders, expectedResponseHeaders)
            
            expectationResponseHandled.fulfill()
        })
        
        self.waitForExpectations(timeout: 4.0, handler: nil)
    }
}

// MARK: Utilities

/**
 *  Creates an `XCTestExpectation` that will fail if fulfilled. This is ideal in situations where
 *  test needs to validate an event does not happen.
 *
 *  - returns:
 *      An `XCTestExpectation` with `isInverted` set to `true`.
 *
 *  - parameters:
 *      - testCase: The `XCTestCase` to attach the expectation to.
 *      - description: A string to display in the test log for this expectation, to help diagnose failures.
 */
func unfulfilledExpectation(_ testCase: XCTestCase, description: String) -> XCTestExpectation {
    let expectation = testCase.expectation(description: description)
    expectation.isInverted = true

    return expectation
}

/**
 *  Creates an `PrebidServerConnection` using a `MockUserAgentService` and `MockServerURLProtocol`.
 *
 *  - returns: `PrebidServerConnection`
 */
func getMockedServerConnection() -> PrebidServerConnection {
    let serverConnection = PrebidServerConnection(userAgentService: MockUserAgentService())
    serverConnection.protocolClasses.append(MockServerURLProtocol.self)

    return serverConnection
}

// MARK: - Connection reuse

extension ServerConnectionTest {
    
    /// A session per request gives every request its own connection pool, which costs a
    /// fresh DNS + TCP + TLS handshake each time. The session has to be reused.
    func testSessionIsReusedAcrossRequests() {
        let connection = PrebidServerConnection()
        
        XCTAssert(connection.session === connection.session)
    }
    
    /// `protocolClasses` is copied into the session's configuration when the session is
    /// created, so changing it after the fact has to rebuild the session — otherwise the
    /// mock protocol the tests install would never take effect.
    func testChangingProtocolClassesRebuildsSession() {
        let connection = PrebidServerConnection()
        let initialSession = connection.session
        
        connection.protocolClasses.append(MockServerURLProtocol.self)
        
        XCTAssert(initialSession !== connection.session)
        XCTAssert(connection.session.configuration.protocolClasses?
            .contains { $0 == MockServerURLProtocol.self } == true)
    }
    
    /// Requests to one host share the session's connection pool now, so the per-host cap
    /// bounds how many auctions can be in flight at once against an HTTP/1.1 endpoint.
    /// `AdUnit` arms its demand timeout in wall-clock time from the `fetchDemand` call, so
    /// a request queued for a connection is already spending that budget.
    func testSessionAllowsMoreThanTheDefaultConnectionsPerHost() {
        let cap = PrebidServerConnection().session.configuration.httpMaximumConnectionsPerHost
        
        XCTAssertEqual(cap, PrebidServerConnection.maxConnectionsPerHost)
        XCTAssertGreaterThan(cap, URLSessionConfiguration.ephemeral.httpMaximumConnectionsPerHost)
    }
    
    /// The timeout moved from the session configuration onto the request, so every entry
    /// point has to set it — otherwise it silently inherits the session-wide value.
    func testFireAndForgetAndDownloadCarryTheirOwnTimeout() {
        let connection = getMockedServerConnection()
        let lock = NSLock()
        var timeouts = [String: TimeInterval]()
        let received = expectation(description: "Both requests reached the server")
        received.expectedFulfillmentCount = 2
        
        let rule = MockServerRule(urlNeedle: "foo.com", mimeType: MockServerMimeType.JSON.rawValue,
                                  connectionID: connection.internalID, strResponse: strResponse)
        // Runs on the URL loading thread.
        rule.mockServerReceivedRequestHandler = { request in
            lock.lock()
            timeouts[request.url?.path ?? ""] = request.timeoutInterval
            lock.unlock()
            received.fulfill()
        }
        MockServer.shared.resetRules([rule])
        
        connection.fireAndForget("https://foo.com/fire")
        connection.download("https://foo.com/download") { _ in }
        
        wait(for: [received], timeout: 5)
        
        lock.lock()
        defer { lock.unlock() }
        XCTAssertEqual(timeouts["/fire"], PrebidConstants.FIRE_AND_FORGET_TIMEOUT)
        XCTAssertEqual(timeouts["/download"], PrebidConstants.FIRE_AND_FORGET_TIMEOUT)
    }
    
    /// Impression, click and win trackers repeat URLs. A session per request had an empty
    /// cache every time; the shared session must not answer a repeated GET from memory, or
    /// the tracker never sees the second hit. URL protocols, MockServer's included, bypass
    /// the cache, so this needs a real HTTP server.
    func testRepeatedGetReachesTheServerEveryTime() {
        let server = LoopbackHTTPServer()
        addTeardownBlock { server.stop() }
        guard server.start(timeout: 5) else {
            XCTFail("Could not listen on the loopback interface")
            return
        }

        let connection = PrebidServerConnection(userAgentService: MockUserAgentService())
        let url = server.url(path: "/tracker?id=1")
        
        for attempt in 1...2 {
            let responded = expectation(description: "Response \(attempt)")
            connection.get(url) { response in
                XCTAssertNil(response.error)
                XCTAssertEqual(response.statusCode, 200)
                responded.fulfill()
            }
            wait(for: [responded], timeout: 5)
        }
        
        XCTAssertEqual(server.requestCount, 2)
    }
    
    /// A session per request gave every response a callback queue of its own. The shared
    /// session must not handle responses one at a time, or one slow callback holds up the
    /// others. Each callback waits for the other: on a serial queue the first one to run
    /// cannot see the second.
    func testResponsesAreHandledInParallel() {
        let connection = getMockedServerConnection()
        MockServer.shared.resetRules([
            MockServerRule(urlNeedle: "foo.com", mimeType: MockServerMimeType.JSON.rawValue,
                           connectionID: connection.internalID, strResponse: strResponse)
        ])
        
        let lock = NSLock()
        var sawTheOtherCallback = [Bool]()
        let handled = expectation(description: "Both responses handled")
        handled.expectedFulfillmentCount = 2
        
        func callback(signalling own: DispatchSemaphore,
                      waitingFor other: DispatchSemaphore) -> PrebidServerResponseCallback {
            return { _ in
                own.signal()
                let sawOther = other.wait(timeout: .now() + 2) == .success
                lock.lock()
                sawTheOtherCallback.append(sawOther)
                lock.unlock()
                handled.fulfill()
            }
        }
        
        let first = DispatchSemaphore(value: 0)
        let second = DispatchSemaphore(value: 0)
        connection.get("https://foo.com/first", callback: callback(signalling: first, waitingFor: second))
        connection.get("https://foo.com/second", callback: callback(signalling: second, waitingFor: first))
        
        wait(for: [handled], timeout: 10)
        
        lock.lock()
        defer { lock.unlock() }
        XCTAssertEqual(sawTheOtherCallback, [true, true])
    }
}

// An HTTP/1.1 server on the loopback interface. It answers every request with a 200 that
// may be cached for an hour, and counts the requests it receives.
private final class LoopbackHTTPServer {
    
    private static let response: Data = {
        let body = "ok"
        let head = "HTTP/1.1 200 OK\r\n" +
            "Cache-Control: max-age=3600\r\n" +
            "Content-Type: text/plain\r\n" +
            "Content-Length: \(body.utf8.count)\r\n" +
            "\r\n"
        return Data((head + body).utf8)
    }()
    
    private static let endOfHeaders = Data("\r\n\r\n".utf8)
    
    private let queue = DispatchQueue(label: "LoopbackHTTPServer")
    private let lock = NSLock()
    private var listener: NWListener?
    private var port: UInt16 = 0
    private var requests = 0
    
    var requestCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return requests
    }
    
    func url(path: String) -> String {
        "http://127.0.0.1:\(port)\(path)"
    }
    
    /// Returns false when the listener is not ready within `timeout`.
    func start(timeout: TimeInterval) -> Bool {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: .any)
        guard let listener = try? NWListener(using: parameters) else {
            return false
        }
        self.listener = listener
        
        let ready = DispatchSemaphore(value: 0)
        listener.stateUpdateHandler = { state in
            if case .ready = state {
                ready.signal()
            }
        }
        listener.newConnectionHandler = { [weak self] connection in
            connection.start(queue: self?.queue ?? .global())
            self?.receive(on: connection, buffered: Data())
        }
        listener.start(queue: queue)
        
        guard ready.wait(timeout: .now() + timeout) == .success, let port = listener.port?.rawValue else {
            return false
        }
        self.port = port
        return true
    }
    
    func stop() {
        listener?.cancel()
    }
    
    // A GET has no body, so a request ends with its headers. Answers each request, then
    // waits for the next one on the same connection.
    private func receive(on connection: NWConnection, buffered: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, isComplete, error in
            guard let self else {
                connection.cancel()
                return
            }
            var buffered = buffered
            if let data {
                buffered.append(data)
            }
            while let end = buffered.range(of: Self.endOfHeaders) {
                buffered.removeSubrange(..<end.upperBound)
                self.lock.lock()
                self.requests += 1
                self.lock.unlock()
                connection.send(content: Self.response, completion: .contentProcessed { _ in })
            }
            if isComplete || error != nil {
                connection.cancel()
                return
            }
            self.receive(on: connection, buffered: buffered)
        }
    }
}
