#include "MixerDSP.h"

#include <math.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>

// Lama penghalusan gain. Tanpa ini, geser fader bunyi "kresek".
#define RAMP_SECONDS 0.02
#define MAX_BUFFERS 64

struct MixerJalur {
    _Atomic float target;
    float current;  // cuma disentuh thread audio
    float step;     // koefisien penghalusan per frame
    uint32_t left;
    uint32_t right;
};

MixerJalur *mixer_jalur_create(double sample_rate, uint32_t left, uint32_t right) {
    MixerJalur *jalur = calloc(1, sizeof(MixerJalur));
    if (!jalur) return NULL;
    if (!(sample_rate > 0)) sample_rate = 48000;
    atomic_init(&jalur->target, 0.0f);
    jalur->step = (float)(1.0 - exp(-1.0 / (sample_rate * RAMP_SECONDS)));
    jalur->left = left;
    jalur->right = right;
    return jalur;
}

void mixer_jalur_destroy(MixerJalur *jalur) { free(jalur); }

void mixer_jalur_set_gain(MixerJalur *jalur, float gain) {
    // !(gain > 0) juga nangkep NaN.
    if (!(gain > 0.0f)) gain = 0.0f;
    if (gain > 1.0f) gain = 1.0f;
    atomic_store_explicit(&jalur->target, gain, memory_order_relaxed);
}

void mixer_jalur_render(MixerJalur *jalur, const float *input, uint32_t input_channels, uint32_t input_frames,
                        const MixerBuffer *outputs, uint32_t output_count) {
    float *left = NULL, *right = NULL;
    uint32_t left_stride = 0, right_stride = 0, frames = input_frames, first = 0;

    for (uint32_t i = 0; i < output_count; i++) {
        const MixerBuffer *buffer = &outputs[i];
        if (!buffer->data || !buffer->channels) continue;
        memset(buffer->data, 0, sizeof(float) * buffer->channels * buffer->frames);
        if (jalur->left >= first && jalur->left - first < buffer->channels) {
            left = buffer->data + (jalur->left - first);
            left_stride = buffer->channels;
            if (buffer->frames < frames) frames = buffer->frames;
        }
        if (jalur->right >= first && jalur->right - first < buffer->channels) {
            right = buffer->data + (jalur->right - first);
            right_stride = buffer->channels;
            if (buffer->frames < frames) frames = buffer->frames;
        }
        first += buffer->channels;
    }
    if (!input || !input_channels || (!left && !right)) return;

    // Output mono: kiri & kanan nunjuk kanal yang sama (atau salah satunya nggak ada) → dicampur rata.
    const int mono = !left || !right || left == right;
    float *single = left ? left : right;
    const uint32_t single_stride = left ? left_stride : right_stride;
    const uint32_t second = input_channels > 1 ? 1 : 0;
    const float target = atomic_load_explicit(&jalur->target, memory_order_relaxed);
    const float step = jalur->step;
    float gain = jalur->current;

    for (uint32_t f = 0; f < frames; f++) {
        gain += (target - gain) * step;
        const float l = input[f * input_channels] * gain;
        const float r = input[f * input_channels + second] * gain;
        if (mono) {
            single[f * single_stride] = (l + r) * 0.5f;
        } else {
            left[f * left_stride] = l;
            right[f * right_stride] = r;
        }
    }
    // Rapihin ekornya biar nggak ngejar target selamanya (dan nggak jadi angka denormal).
    if (fabsf(target - gain) < 1e-5f) gain = target;
    jalur->current = gain;
}

#ifdef __APPLE__
static uint32_t frames_in(const AudioBuffer *buffer) {
    return buffer->mNumberChannels ? buffer->mDataByteSize / (uint32_t)(sizeof(float) * buffer->mNumberChannels) : 0;
}

OSStatus mixer_jalur_ioproc(AudioObjectID device, const AudioTimeStamp *now, const AudioBufferList *input,
                            const AudioTimeStamp *input_time, AudioBufferList *output,
                            const AudioTimeStamp *output_time, void *client) {
    (void)device, (void)now, (void)input_time, (void)output_time;
    if (!output || !client) return noErr;

    MixerBuffer outputs[MAX_BUFFERS];
    uint32_t count = output->mNumberBuffers < MAX_BUFFERS ? output->mNumberBuffers : MAX_BUFFERS;
    for (uint32_t i = 0; i < count; i++) {
        const AudioBuffer *buffer = &output->mBuffers[i];
        outputs[i] = (MixerBuffer){buffer->mData, buffer->mNumberChannels, frames_in(buffer)};
    }

    // Kalau perangkatnya punya input sendiri (mis. audio interface), stream-nya duluan; tap selalu paling akhir.
    const AudioBuffer *tap = NULL;
    if (input && input->mNumberBuffers) tap = &input->mBuffers[input->mNumberBuffers - 1];
    mixer_jalur_render(client, tap ? tap->mData : NULL, tap ? tap->mNumberChannels : 0, tap ? frames_in(tap) : 0,
                       outputs, count);
    return noErr;
}
#endif
