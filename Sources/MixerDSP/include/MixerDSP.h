// Bagian yang jalan di thread audio. Sengaja C: tanpa alokasi, tanpa lock, tanpa runtime Swift.
#ifndef MIXER_DSP_H
#define MIXER_DSP_H

#include <stdint.h>

#ifdef __APPLE__
#include <CoreAudio/CoreAudio.h>
#endif

#ifdef __cplusplus
extern "C" {
#endif

#pragma clang assume_nonnull begin

typedef struct MixerJalur MixerJalur;

/// Satu buffer output: sampel float interleaved.
typedef struct {
    float *_Nullable data;
    uint32_t channels;
    uint32_t frames;
} MixerBuffer;

/// `left`/`right` = nomor kanal output (mulai dari 0) buat kiri & kanan. Mulai dari gain 0 (fade in).
MixerJalur *_Nullable mixer_jalur_create(double sample_rate, uint32_t left, uint32_t right);
/// Panggil cuma setelah IOProc-nya berhenti.
void mixer_jalur_destroy(MixerJalur *jalur);
/// Aman dipanggil dari thread mana pun.
void mixer_jalur_set_gain(MixerJalur *jalur, float gain);

/// Salin input stereo/mono ke dua kanal output dengan gain yang dihaluskan. Kanal lain diisi nol.
void mixer_jalur_render(MixerJalur *jalur, const float *_Nullable input, uint32_t input_channels, uint32_t input_frames,
                        const MixerBuffer *outputs, uint32_t output_count);

#ifdef __APPLE__
/// IOProc buat aggregate device; `client` = MixerJalur*.
OSStatus mixer_jalur_ioproc(AudioObjectID device, const AudioTimeStamp *now, const AudioBufferList *input,
                            const AudioTimeStamp *input_time, AudioBufferList *output,
                            const AudioTimeStamp *output_time, void *_Nullable client);
#endif

#pragma clang assume_nonnull end

#ifdef __cplusplus
}
#endif

#endif
