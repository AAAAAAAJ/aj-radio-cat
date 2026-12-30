// Built with the pinned miniaudio header in Scripts/windows.ps1. Playback only.
#define MINIAUDIO_IMPLEMENTATION
#define MA_NO_ENCODING
#define MA_NO_GENERATION
#define MA_NO_NULL
#include "miniaudio.h"

#define API __declspec(dllexport)
typedef struct {
    ma_engine engine;
    ma_decoder decoder;
    ma_sound sound;
    int offline;
} radio_track;

API radio_track *radio_open(const wchar_t *file, int offline)
{
    radio_track *t = (radio_track *)calloc(1, sizeof(*t));
    ma_engine_config config = ma_engine_config_init();
    if (!t) return NULL;
    t->offline = offline;
    if (offline) {
        config.noDevice = MA_TRUE;
        config.channels = 2;
        config.sampleRate = 48000;
    }
    if (ma_decoder_init_file_w(file, NULL, &t->decoder) != MA_SUCCESS) goto fail;
    if (ma_engine_init(&config, &t->engine) != MA_SUCCESS) goto decoder;
    if (ma_sound_init_from_data_source(&t->engine, &t->decoder, MA_SOUND_FLAG_NO_SPATIALIZATION,
                                      NULL, &t->sound) != MA_SUCCESS) goto engine;
    return t;
engine:
    ma_engine_uninit(&t->engine);
decoder:
    ma_decoder_uninit(&t->decoder);
fail:
    free(t);
    return NULL;
}

API void radio_close(radio_track *t)
{
    if (!t) return;
    ma_sound_uninit(&t->sound);
    ma_engine_uninit(&t->engine);
    ma_decoder_uninit(&t->decoder);
    free(t);
}
API void radio_play(radio_track *t) { ma_sound_start(&t->sound); }
API void radio_pause(radio_track *t) { ma_sound_stop(&t->sound); }
API void radio_seek(radio_track *t, float seconds) { ma_sound_seek_to_second(&t->sound, seconds); }
API void radio_volume(radio_track *t, float level) { ma_sound_set_volume(&t->sound, level); }
API int radio_end(radio_track *t) { return ma_sound_at_end(&t->sound); }
API float radio_duration(radio_track *t)
{
    float seconds = 0;
    ma_sound_get_length_in_seconds(&t->sound, &seconds);
    return seconds;
}
API float radio_position(radio_track *t)
{
    float seconds = 0;
    ma_sound_get_cursor_in_seconds(&t->sound, &seconds);
    return seconds;
}

// Only the CLI self-test calls this. Use the identical decoder, mixer and transport
// without requiring an audio endpoint on a hosted Windows runner.
API float radio_render_test(radio_track *t, int blocks)
{
    float frames[960], peak = 0;
    if (!t->offline) return -1;
    while (blocks-- > 0) {
        if (ma_engine_read_pcm_frames(&t->engine, frames, 480, NULL) != MA_SUCCESS) return -1;
        for (int i = 0; i < 960; ++i) if (fabsf(frames[i]) > peak) peak = fabsf(frames[i]);
    }
    return peak;
}
