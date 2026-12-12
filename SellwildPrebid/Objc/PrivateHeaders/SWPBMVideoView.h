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

#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>

#import "SWPBMVideoViewDelegate.h"
#import "SWPBMVideoViewPlaybackState.h"
@class SWPBMCircularProgressBarView; // moved to Swift (PrebidMobile-Swift.h)

@class SWPBMEventManager;
@class SWPBMVideoModel;
@class SWPBMCreativeModel;
@class SWPBMVideoCreative;
@class SWPBMOpenMeasurementSession;
@protocol SWPBMModalState;
typedef NS_ENUM(NSInteger, SWPBMTrackingEvent); // Forward declaration of Swift-defined enum

NS_ASSUME_NONNULL_BEGIN
@interface SWPBMVideoView : UIView <AVAssetResourceLoaderDelegate>

@property (nonatomic, weak, nullable) id<SWPBMVideoViewDelegate> videoViewDelegate;
@property (nonatomic, strong) AVPlayer *avPlayer;
@property (nonatomic, strong, nullable) SWPBMCircularProgressBarView *progressBar;

@property (nonatomic, assign, getter=isMuted) BOOL muted;
@property (nonatomic, assign) BOOL showLearnMore;

@property (nonatomic, assign, readonly) SWPBMVideoViewPlaybackState playbackState;

@property (nonatomic, assign) BOOL isSoundButtonVisible;

- (instancetype)initWithEventManager:(SWPBMEventManager *)eventManager;

- (instancetype)initWithCreative:(SWPBMVideoCreative *)creative;

- (void)updateLearnMoreButton;

- (void)showMediaFileURL:(NSURL *)mediaFileURL preloadedData:(NSData *)preloadedData;

- (void)startPlayback;
- (void)pause;
- (void)resume;

/// Pauses playback because the ad view left the viewport.
/// Does nothing unless the video is currently playing, so that a pause
/// made for another reason (clickthrough, background) is not overwritten.
- (void)pauseForVisibilityChange;

/// Resumes playback that was paused by `pauseForVisibilityChange`.
/// Does nothing if the video was paused for any other reason.
- (void)resumeAfterVisibilityChange;

- (void)stop;
- (void)stopWithTrackingEvent:(SWPBMTrackingEvent)trackingEvent;

- (void)mute;
- (void)unmute;

- (void)btnLearnMoreClick;
- (void)stopOnCloseButton:(SWPBMTrackingEvent)trackingEvent;

- (void)addFriendlyObstructionsToMeasurementSession:(SWPBMOpenMeasurementSession *)session;
- (void)updateControls;
- (void)initTimeObserver;
- (void)handleDidPlayToEndTime;
- (CGFloat)handlePeriodicTimeEvent;

- (void)modalManagerDidFinishPop:(id<SWPBMModalState>)state;
- (void)modalManagerDidLeaveApp:(id<SWPBMModalState>)state;

@end
NS_ASSUME_NONNULL_END
