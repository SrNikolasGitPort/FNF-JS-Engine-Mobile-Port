#pragma once

#ifdef __cplusplus
extern "C" {
#endif

int srMp4Begin(const char* path, int width, int height, int fps, int bitrate, int withAudio);
int srMp4Frame(const unsigned char* rgba, int index);
int srMp4Audio(const unsigned char* pcm, int bytes);
int srMp4Finish(void);

#ifdef __cplusplus
}
#endif
