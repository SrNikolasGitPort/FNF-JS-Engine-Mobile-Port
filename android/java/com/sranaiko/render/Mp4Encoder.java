package com.sranaiko.render;

import android.media.Image;
import android.media.MediaCodec;
import android.media.MediaCodecInfo;
import android.media.MediaExtractor;
import android.media.MediaFormat;
import android.media.MediaMuxer;
import android.util.Log;

import java.io.File;
import java.io.FileInputStream;
import java.io.RandomAccessFile;
import java.nio.ByteBuffer;
import java.util.ArrayList;

// Writes the Render Mode video as an H.264 + AAC mp4 with the phone's hardware encoder.
// The game hands over every frame as a raw RGBA file (frame.rgba) because JNI is bad at big arrays.
public class Mp4Encoder
{
	static final String TAG = "Mp4Encoder";

	static MediaCodec codec;
	static MediaMuxer muxer;
	static MediaCodec.BufferInfo info = new MediaCodec.BufferInfo();
	static int track = -1;
	static boolean started;
	static int width, height, fps;
	static byte[] rgba;
	static String videoFile;

	public static boolean begin(String path, int w, int h, int frameRate, int bitrate)
	{
		try
		{
			width = w;
			height = h;
			fps = frameRate;
			rgba = new byte[w * h * 4];
			videoFile = path;
			track = -1;
			started = false;

			MediaFormat format = MediaFormat.createVideoFormat("video/avc", w, h);
			format.setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible);
			format.setInteger(MediaFormat.KEY_BIT_RATE, bitrate);
			format.setInteger(MediaFormat.KEY_FRAME_RATE, frameRate);
			format.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1);

			codec = MediaCodec.createEncoderByType("video/avc");
			codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE);
			codec.start();
			muxer = new MediaMuxer(path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
			return true;
		}
		catch (Exception e)
		{
			Log.e(TAG, "begin failed", e);
			release();
			return false;
		}
	}

	public static boolean frame(String rgbaPath, int index)
	{
		if (codec == null)
			return false;
		try
		{
			FileInputStream in = new FileInputStream(rgbaPath);
			int read = 0;
			while (read < rgba.length)
			{
				int n = in.read(rgba, read, rgba.length - read);
				if (n < 0)
					break;
				read += n;
			}
			in.close();
			if (read < rgba.length)
				return false;

			int slot;
			while ((slot = codec.dequeueInputBuffer(10000)) < 0)
				drain(false);

			Image image = codec.getInputImage(slot);
			toYuv(image);
			long pts = (long) index * 1000000L / fps;
			codec.queueInputBuffer(slot, 0, width * height * 3 / 2, pts, 0);
			drain(false);
			return true;
		}
		catch (Exception e)
		{
			Log.e(TAG, "frame failed", e);
			return false;
		}
	}

	static void toYuv(Image image)
	{
		Image.Plane[] planes = image.getPlanes();
		ByteBuffer yBuf = planes[0].getBuffer();
		ByteBuffer uBuf = planes[1].getBuffer();
		ByteBuffer vBuf = planes[2].getBuffer();
		int yRow = planes[0].getRowStride(), yPix = planes[0].getPixelStride();
		int uRow = planes[1].getRowStride(), uPix = planes[1].getPixelStride();
		int vRow = planes[2].getRowStride(), vPix = planes[2].getPixelStride();
		byte[] line = new byte[width];

		for (int y = 0; y < height; y++)
		{
			int p = y * width * 4;
			for (int x = 0; x < width; x++, p += 4)
			{
				int r = rgba[p] & 0xFF, g = rgba[p + 1] & 0xFF, b = rgba[p + 2] & 0xFF;
				line[x] = (byte) (((66 * r + 129 * g + 25 * b + 128) >> 8) + 16);
				if (((x | y) & 1) == 0)
				{
					int cx = x >> 1, cy = y >> 1;
					uBuf.put(cy * uRow + cx * uPix, (byte) (((-38 * r - 74 * g + 112 * b + 128) >> 8) + 128));
					vBuf.put(cy * vRow + cx * vPix, (byte) (((112 * r - 94 * g - 18 * b + 128) >> 8) + 128));
				}
			}
			if (yPix == 1)
			{
				yBuf.position(y * yRow);
				yBuf.put(line, 0, width);
			}
			else
				for (int x = 0; x < width; x++)
					yBuf.put(y * yRow + x * yPix, line[x]);
		}
	}

	static void drain(boolean end) throws Exception
	{
		while (true)
		{
			int out = codec.dequeueOutputBuffer(info, end ? 10000 : 0);
			if (out == MediaCodec.INFO_TRY_AGAIN_LATER)
			{
				if (!end)
					return;
				continue;
			}
			if (out == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED)
			{
				track = muxer.addTrack(codec.getOutputFormat());
				muxer.start();
				started = true;
				continue;
			}
			if (out < 0)
				continue;

			ByteBuffer data = codec.getOutputBuffer(out);
			if ((info.flags & MediaCodec.BUFFER_FLAG_CODEC_CONFIG) != 0)
				info.size = 0;
			if (info.size > 0 && started)
			{
				data.position(info.offset);
				data.limit(info.offset + info.size);
				muxer.writeSampleData(track, data, info);
			}
			codec.releaseOutputBuffer(out, false);
			if ((info.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0)
				return;
		}
	}

	static void release()
	{
		try { if (codec != null) { codec.stop(); codec.release(); } } catch (Exception e) {}
		try { if (muxer != null && started) muxer.stop(); } catch (Exception e) {}
		try { if (muxer != null) muxer.release(); } catch (Exception e) {}
		codec = null;
		muxer = null;
		started = false;
	}

	// Ends the video. pcmPath is raw 16 bit little endian audio, finalPath gets video + audio.
	public static boolean finish(String finalPath, String pcmPath, int sampleRate, int channels)
	{
		try
		{
			if (codec != null)
			{
				int slot;
				while ((slot = codec.dequeueInputBuffer(10000)) < 0)
					drain(false);
				codec.queueInputBuffer(slot, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM);
				drain(true);
				release();
			}

			File pcm = new File(pcmPath);
			if (!pcm.exists() || pcm.length() == 0)
				return new File(videoFile).renameTo(new File(finalPath));

			return mix(finalPath, pcm, sampleRate, channels);
		}
		catch (Exception e)
		{
			Log.e(TAG, "finish failed", e);
			release();
			return false;
		}
	}

	static boolean mix(String finalPath, File pcm, int sampleRate, int channels) throws Exception
	{
		MediaFormat aacFormat = MediaFormat.createAudioFormat("audio/mp4a-latm", sampleRate, channels);
		aacFormat.setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC);
		aacFormat.setInteger(MediaFormat.KEY_BIT_RATE, 192000);
		aacFormat.setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 32768);

		MediaCodec aac = MediaCodec.createEncoderByType("audio/mp4a-latm");
		aac.configure(aacFormat, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE);
		aac.start();

		ArrayList<byte[]> samples = new ArrayList<byte[]>();
		ArrayList<long[]> meta = new ArrayList<long[]>(); // time, flags
		MediaFormat outFormat = null;

		RandomAccessFile file = new RandomAccessFile(pcm, "r");
		byte[] chunk = new byte[8192];
		long bytesDone = 0;
		boolean inputDone = false, outputDone = false;
		MediaCodec.BufferInfo ai = new MediaCodec.BufferInfo();

		while (!outputDone)
		{
			if (!inputDone)
			{
				int slot = aac.dequeueInputBuffer(10000);
				if (slot >= 0)
				{
					ByteBuffer in = aac.getInputBuffer(slot);
					in.clear();
					int n = file.read(chunk, 0, Math.min(chunk.length, in.remaining()));
					if (n <= 0)
					{
						aac.queueInputBuffer(slot, 0, 0, bytesDone * 1000000L / (2L * channels * sampleRate), MediaCodec.BUFFER_FLAG_END_OF_STREAM);
						inputDone = true;
					}
					else
					{
						in.put(chunk, 0, n);
						aac.queueInputBuffer(slot, 0, n, bytesDone * 1000000L / (2L * channels * sampleRate), 0);
						bytesDone += n;
					}
				}
			}

			int out = aac.dequeueOutputBuffer(ai, 10000);
			if (out == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED)
				outFormat = aac.getOutputFormat();
			else if (out >= 0)
			{
				ByteBuffer data = aac.getOutputBuffer(out);
				if ((ai.flags & MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0 && ai.size > 0)
				{
					byte[] copy = new byte[ai.size];
					data.position(ai.offset);
					data.get(copy, 0, ai.size);
					samples.add(copy);
					meta.add(new long[] { ai.presentationTimeUs, ai.flags });
				}
				aac.releaseOutputBuffer(out, false);
				if ((ai.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0)
					outputDone = true;
			}
		}
		file.close();
		aac.stop();
		aac.release();

		MediaExtractor extractor = new MediaExtractor();
		extractor.setDataSource(videoFile);
		MediaFormat videoFormat = extractor.getTrackFormat(0);
		extractor.selectTrack(0);

		MediaMuxer finalMux = new MediaMuxer(finalPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
		int vTrack = finalMux.addTrack(videoFormat);
		int aTrack = outFormat == null ? -1 : finalMux.addTrack(outFormat);
		finalMux.start();

		ByteBuffer buf = ByteBuffer.allocate(1 << 20);
		MediaCodec.BufferInfo vi = new MediaCodec.BufferInfo();
		while (true)
		{
			buf.clear();
			int size = extractor.readSampleData(buf, 0);
			if (size < 0)
				break;
			vi.set(0, size, extractor.getSampleTime(), extractor.getSampleFlags());
			finalMux.writeSampleData(vTrack, buf, vi);
			extractor.advance();
		}
		extractor.release();

		if (aTrack >= 0)
			for (int i = 0; i < samples.size(); i++)
			{
				byte[] s = samples.get(i);
				long[] m = meta.get(i);
				ai.set(0, s.length, m[0], (int) m[1]);
				finalMux.writeSampleData(aTrack, ByteBuffer.wrap(s), ai);
			}

		finalMux.stop();
		finalMux.release();
		new File(videoFile).delete();
		return true;
	}
}
