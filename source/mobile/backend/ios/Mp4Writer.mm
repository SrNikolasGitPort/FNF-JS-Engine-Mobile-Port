#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#include "srmp4.h"

static AVAssetWriter *writer = nil;
static AVAssetWriterInput *videoInput = nil;
static AVAssetWriterInput *audioInput = nil;
static AVAssetWriterInputPixelBufferAdaptor *adaptor = nil;
static int videoWidth = 0;
static int videoHeight = 0;
static int videoFps = 60;
static long long audioSamples = 0;

static void reset(void)
{
	writer = nil;
	videoInput = nil;
	audioInput = nil;
	adaptor = nil;
	audioSamples = 0;
}

static BOOL waitReady(AVAssetWriterInput *input)
{
	for (int i = 0; i < 5000; i++)
	{
		if (writer.status != AVAssetWriterStatusWriting)
			return NO;
		if (input.readyForMoreMediaData)
			return YES;
		[NSThread sleepForTimeInterval:0.001];
	}
	return NO;
}

int srMp4Begin(const char* path, int width, int height, int fps, int bitrate, int withAudio)
{
	@autoreleasepool
	{
		reset();
		videoWidth = width;
		videoHeight = height;
		videoFps = fps > 0 ? fps : 60;

		NSURL *url = [NSURL fileURLWithPath:[NSString stringWithUTF8String:path]];
		[[NSFileManager defaultManager] removeItemAtURL:url error:nil];

		NSError *error = nil;
		writer = [[AVAssetWriter alloc] initWithURL:url fileType:AVFileTypeMPEG4 error:&error];
		if (writer == nil)
			return 0;

		NSDictionary *videoSettings = @{
			AVVideoCodecKey: AVVideoCodecTypeH264,
			AVVideoWidthKey: @(width),
			AVVideoHeightKey: @(height),
			AVVideoCompressionPropertiesKey: @{
				AVVideoAverageBitRateKey: @(bitrate),
				AVVideoMaxKeyFrameIntervalKey: @(videoFps),
				AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
			}
		};
		videoInput = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeVideo outputSettings:videoSettings];
		videoInput.expectsMediaDataInRealTime = NO;

		NSDictionary *pixelSettings = @{
			(id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA),
			(id)kCVPixelBufferWidthKey: @(width),
			(id)kCVPixelBufferHeightKey: @(height)
		};
		adaptor = [AVAssetWriterInputPixelBufferAdaptor assetWriterInputPixelBufferAdaptorWithAssetWriterInput:videoInput sourcePixelBufferAttributes:pixelSettings];

		if (![writer canAddInput:videoInput])
		{
			reset();
			return 0;
		}
		[writer addInput:videoInput];

		if (withAudio)
		{
			AudioChannelLayout layout;
			memset(&layout, 0, sizeof(layout));
			layout.mChannelLayoutTag = kAudioChannelLayoutTag_Stereo;
			NSDictionary *audioSettings = @{
				AVFormatIDKey: @(kAudioFormatMPEG4AAC),
				AVSampleRateKey: @(44100),
				AVNumberOfChannelsKey: @(2),
				AVEncoderBitRateKey: @(192000),
				AVChannelLayoutKey: [NSData dataWithBytes:&layout length:sizeof(layout)]
			};
			audioInput = [AVAssetWriterInput assetWriterInputWithMediaType:AVMediaTypeAudio outputSettings:audioSettings];
			audioInput.expectsMediaDataInRealTime = NO;
			if ([writer canAddInput:audioInput])
				[writer addInput:audioInput];
			else
				audioInput = nil;
		}

		if (![writer startWriting])
		{
			reset();
			return 0;
		}
		[writer startSessionAtSourceTime:kCMTimeZero];
		return 1;
	}
}

int srMp4Frame(const unsigned char* rgba, int index)
{
	@autoreleasepool
	{
		if (writer == nil || !waitReady(videoInput))
			return 0;

		CVPixelBufferRef buffer = NULL;
		if (CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, adaptor.pixelBufferPool, &buffer) != kCVReturnSuccess || buffer == NULL)
			return 0;

		CVPixelBufferLockBaseAddress(buffer, 0);
		unsigned char *dst = (unsigned char *)CVPixelBufferGetBaseAddress(buffer);
		size_t stride = CVPixelBufferGetBytesPerRow(buffer);
		for (int y = 0; y < videoHeight; y++)
		{
			const unsigned char *from = rgba + (size_t)y * videoWidth * 4;
			unsigned char *to = dst + y * stride;
			for (int x = 0; x < videoWidth; x++, from += 4, to += 4)
			{
				to[0] = from[2];
				to[1] = from[1];
				to[2] = from[0];
				to[3] = 255;
			}
		}
		CVPixelBufferUnlockBaseAddress(buffer, 0);

		BOOL ok = [adaptor appendPixelBuffer:buffer withPresentationTime:CMTimeMake(index, videoFps)];
		CVPixelBufferRelease(buffer);
		return ok ? 1 : 0;
	}
}

int srMp4Audio(const unsigned char* pcm, int bytes)
{
	@autoreleasepool
	{
		if (audioInput == nil || bytes <= 0)
			return 1;
		if (!waitReady(audioInput))
			return 0;

		AudioStreamBasicDescription format;
		memset(&format, 0, sizeof(format));
		format.mSampleRate = 44100;
		format.mFormatID = kAudioFormatLinearPCM;
		format.mFormatFlags = kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked;
		format.mBytesPerPacket = 4;
		format.mFramesPerPacket = 1;
		format.mBytesPerFrame = 4;
		format.mChannelsPerFrame = 2;
		format.mBitsPerChannel = 16;

		CMAudioFormatDescriptionRef description = NULL;
		if (CMAudioFormatDescriptionCreate(kCFAllocatorDefault, &format, 0, NULL, 0, NULL, NULL, &description) != noErr)
			return 0;

		CMBlockBufferRef block = NULL;
		if (CMBlockBufferCreateWithMemoryBlock(kCFAllocatorDefault, NULL, bytes, kCFAllocatorDefault, NULL, 0, bytes, kCMBlockBufferAssureMemoryNowFlag, &block) != kCMBlockBufferNoErr)
		{
			CFRelease(description);
			return 0;
		}
		CMBlockBufferReplaceDataBytes(pcm, block, 0, bytes);

		int frames = bytes / 4;
		CMSampleBufferRef sample = NULL;
		OSStatus status = CMAudioSampleBufferCreateWithPacketDescriptions(kCFAllocatorDefault, block, true, NULL, NULL, description, frames, CMTimeMake(audioSamples, 44100), NULL, &sample);
		BOOL ok = NO;
		if (status == noErr && sample != NULL)
		{
			ok = [audioInput appendSampleBuffer:sample];
			audioSamples += frames;
			CFRelease(sample);
		}
		CFRelease(block);
		CFRelease(description);
		return ok ? 1 : 0;
	}
}

int srMp4Finish(void)
{
	@autoreleasepool
	{
		if (writer == nil)
			return 0;

		[videoInput markAsFinished];
		if (audioInput != nil)
			[audioInput markAsFinished];

		dispatch_semaphore_t done = dispatch_semaphore_create(0);
		[writer finishWritingWithCompletionHandler:^{
			dispatch_semaphore_signal(done);
		}];
		dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 120 * NSEC_PER_SEC));

		BOOL ok = writer.status == AVAssetWriterStatusCompleted;
		reset();
		return ok ? 1 : 0;
	}
}
