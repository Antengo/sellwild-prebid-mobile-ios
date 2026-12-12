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

import XCTest
import StoreKit

@_spi(SWPBMInternal) @testable import SellwildPrebid

class SWPBMAbstractCreativeTest: XCTestCase, CreativeResolutionDelegate {
    
    var expectation:XCTestExpectation?
    var swpbmAbstractCreative: SWPBMAbstractCreative_Objc!
    let msgAbstractFunctionCalled = "Abstract function called"
    
    private var logToFile: LogToFileLock?
    
    override func setUp() {
        super.setUp()
        self.swpbmAbstractCreative = SWPBMAbstractCreative_Objc(creativeModel:CreativeModel(), transaction:UtilitiesForTesting.createEmptyTransaction())
        self.swpbmAbstractCreative.creativeResolutionDelegate = self
    }
    
    override func tearDown() {
        logToFile = nil
        self.swpbmAbstractCreative = nil;
        
        super.tearDown()
    }
    
    func testIsOpened() {
        XCTAssertFalse(self.swpbmAbstractCreative.isOpened)
    }
    
    func testSetupViewBackground() {
        logToFile = .init()
        
        self.swpbmAbstractCreative.setupView(withThread: MockNSThread(mockIsMainThread: false))
        
        UtilitiesForTesting.checkLogContains("Attempting to set up view on background thread")
    }
    
    func testModalManagerDidFinishPop() {
        logToFile = .init()
        let state = Factory.createModalState(view: SWPBMWebView(),
                                             adConfiguration:AdConfiguration(),
                                             displayProperties:InterstitialDisplayProperties())
        self.swpbmAbstractCreative.modalManagerDidFinishPop(state)
        let log = Log.getLogFileAsString() ?? ""
        XCTAssertTrue(log.contains(msgAbstractFunctionCalled))
    }

    func testModalManagerDidLeaveApp() {
        logToFile = .init()
        let state = Factory.createModalState(view: SWPBMWebView(),
                                             adConfiguration:AdConfiguration(),
                                             displayProperties:InterstitialDisplayProperties())
        swpbmAbstractCreative.modalManagerDidLeaveApp(state)
        let log = Log.getLogFileAsString() ?? ""
        XCTAssertTrue(log.contains(msgAbstractFunctionCalled))
    }
    
    func testOnResolutionCompleted() {
        expectation = self.expectation(description: "Expected downloadCompleted to be called")
        swpbmAbstractCreative.isDownloaded = false
        swpbmAbstractCreative.onResolutionCompleted()
        waitForExpectations(timeout: 4, handler: { _ in
            XCTAssertTrue(self.swpbmAbstractCreative.isDownloaded)
        })
    }
    
    func testOnResolutionFailed() {
        self.expectation = self.expectation(description: "Expected downloadFailed to be called")
        swpbmAbstractCreative.isDownloaded = false
        swpbmAbstractCreative.onResolutionFailed(NSError(domain: "OpenXSDK", code: 123, userInfo: [:]))
        waitForExpectations(timeout: 4, handler: { _ in
            XCTAssertTrue(self.swpbmAbstractCreative.isDownloaded)
        })
    }
    
    //MARK - SWPBMCreativeResolutionDelegate
    
    func creativeReady(_ creative: AbstractCreative) {
        expectation?.fulfill()
        XCTAssertTrue(creative.isDownloaded)
    }
    
    func creativeFailed(_ error: Error) {
        expectation?.fulfill()
        XCTAssertTrue(self.swpbmAbstractCreative.isDownloaded)
    }
    
    //MARK - Open Measurement

    func testOpenMeasurement() {
        logToFile = .init()
        self.swpbmAbstractCreative.createOpenMeasurementSession()
        UtilitiesForTesting.checkLogContains("Abstract function called")
    }

    //MARK - SKStoreProductViewControllerDelegate

    func testProductViewControllerDidFinish_notifiesDelegateAndCallsExitBlockOnce() {
        let delegate = MockCreativeViewDelegate()
        swpbmAbstractCreative.creativeViewDelegate = delegate

        var clickthroughDidCloseCount = 0
        delegate.creativeClickthroughDidCloseHandler = { _ in
            clickthroughDidCloseCount += 1
        }

        var exitBlockCount = 0
        swpbmAbstractCreative.skStoreProductViewControllerExitBlock = {
            exitBlockCount += 1
        }

        swpbmAbstractCreative.clickthroughVisible = true

        let skadnController = SKStoreProductViewController()
        swpbmAbstractCreative.productViewControllerDidFinish(skadnController)

        XCTAssertEqual(clickthroughDidCloseCount, 1)
        XCTAssertFalse(swpbmAbstractCreative.clickthroughVisible)
        XCTAssertEqual(exitBlockCount, 1)
        XCTAssertNil(swpbmAbstractCreative.skStoreProductViewControllerExitBlock,
                     "Exit block should be released after being called")

        // A repeated delegate callback must not fire the exit block again
        swpbmAbstractCreative.productViewControllerDidFinish(skadnController)
        XCTAssertEqual(clickthroughDidCloseCount, 1)
        XCTAssertEqual(exitBlockCount, 1)
    }

    func testProductViewControllerDidFinish_completesDeferredCloseWhenClickthroughFlagConsumed() {
        logToFile = .init()

        let delegate = MockCreativeViewDelegate()
        swpbmAbstractCreative.creativeViewDelegate = delegate

        var clickthroughDidCloseCount = 0
        delegate.creativeClickthroughDidCloseHandler = { _ in
            clickthroughDidCloseCount += 1
        }

        swpbmAbstractCreative.clickthroughVisible = false
        swpbmAbstractCreative.pendingModalStatePop = Factory.createModalState(
            view: SWPBMWebView(),
            adConfiguration: AdConfiguration(),
            displayProperties: InterstitialDisplayProperties())

        let skadnController = SKStoreProductViewController()
        swpbmAbstractCreative.productViewControllerDidFinish(skadnController)

        XCTAssertEqual(clickthroughDidCloseCount, 0)
        XCTAssertNil(swpbmAbstractCreative.pendingModalStatePop)
        UtilitiesForTesting.checkLogContains(msgAbstractFunctionCalled)
    }

    func testHandleProductClickthrough_presentsOnTopmostViewController() {
        let rootVC = MockPresentedViewController()
        let modalVC = MockPresentedViewController()
        rootVC.presentVC = modalVC

        swpbmAbstractCreative.viewControllerForPresentingModals = rootVC

        let handled = swpbmAbstractCreative.handleProductClickthrough(
            URL(string: "https://example.com")!,
            productParams: [SKStoreProductParameterITunesItemIdentifier: "12345"],
            onExit: {}
        )

        XCTAssertTrue(handled)
        XCTAssertNotNil(swpbmAbstractCreative.skStoreProductViewControllerExitBlock)

        let presentationExpectation = expectation(description: "SKStoreProductViewController presented from topmost view controller")
        DispatchQueue.main.async {
            XCTAssertTrue(modalVC.presentVC is SKStoreProductViewController)
            XCTAssertTrue(rootVC.presentVC === modalVC,
                          "Already presented view controller should not be replaced")
            XCTAssertTrue(self.swpbmAbstractCreative.clickthroughVisible)
            presentationExpectation.fulfill()
        }
        waitForExpectations(timeout: 4)
    }

    func testHandleProductClickthrough_withoutViewController_returnsFalse() {
        logToFile = .init()

        swpbmAbstractCreative.viewControllerForPresentingModals = nil

        let handled = swpbmAbstractCreative.handleProductClickthrough(
            URL(string: "https://example.com")!,
            productParams: [SKStoreProductParameterITunesItemIdentifier: "12345"],
            onExit: {}
        )

        XCTAssertFalse(handled)
        XCTAssertNil(swpbmAbstractCreative.skStoreProductViewControllerExitBlock)
    }
}
