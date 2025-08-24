class_name SoundEffect

# Wave shapes
enum { SQUARE, SAWTOOTH, SINE, NOISE }

# Playback volume
var master_volume = 1

const OVERSAMPLING = 8

var parameters: Params

# Waveform shape
var wave_shape: int

# Filter
var enable_low_pass_filter: bool

var fltw: float
var fltw_d
var fltdmp

## Filter High-pass
var flthp
var flthp_d

# Vibrato
var vibrato_speed
var vibrato_amplitude

# Envelope
var envelope_length
var envelope_punch

# Flanger
var flanger_offset
var flanger_offset_slide

# Repeat
var repeat_time
var elapsed_since_repeat

var gain

var sample_rate
var bits_per_channel

var enable_frequency_cutoff

var period
var period_max

var period_mult
var period_mult_slide

var duty_cycle
var duty_cycle_slide

var arpeggio_multiplier
var arpeggio_time

func _init(ps: Params):
    parameters = ps

    init_for_repeat()

    # Waveform shape
    wave_shape = ps.wave_type

    # Filter
    fltw = pow(ps.p_lpf_freq, 3) * 0.1
    enable_low_pass_filter = (ps.p_lpf_freq != 1)
    fltw_d = 1 + ps.p_lpf_ramp * 0.0001
    fltdmp = 5 / (1 + pow(ps.p_lpf_resonance, 2) * 20) * (0.01 + fltw)

    if fltdmp > 0.8: fltdmp = 0.8

    flthp = pow(ps.p_hpf_freq, 2) * 0.1
    flthp_d = 1 + ps.p_hpf_ramp * 0.0003

    # Vibrato
    vibrato_speed = pow(ps.p_vib_speed, 2) * 0.01
    vibrato_amplitude = ps.p_vib_strength * 0.5

    # Envelope
    envelope_length = [
        floor(ps.p_env_attack * ps.p_env_attack * 100000),
        floor(ps.p_env_sustain * ps.p_env_sustain * 100000),
        floor(ps.p_env_decay * ps.p_env_decay * 100000),
    ]
    envelope_punch = ps.p_env_punch

    # Flanger
    flanger_offset = pow(ps.p_pha_offset, 2) * 1020
    if ps.p_pha_offset < 0: flanger_offset = -flanger_offset

    flanger_offset_slide = pow(ps.p_pha_ramp, 2) * 1
    if ps.p_pha_ramp < 0: flanger_offset_slide = -flanger_offset_slide

    # Repeat
    repeat_time = floor(pow(1 - ps.p_repeat_speed, 2) * 20000 + 32)
    if ps.p_repeat_speed == 0: repeat_time = 0

    gain = exp(ps.sound_vol) - 1

    sample_rate = ps.sample_rate
    bits_per_channel = ps.sample_size

func init_for_repeat():
    var ps = parameters

    elapsed_since_repeat = 0

    period = 100 / (ps.p_base_freq * ps.p_base_freq + 0.001)
    period_max = 100 / (ps.p_freq_limit * ps.p_freq_limit + 0.001)
    enable_frequency_cutoff = (ps.p_freq_limit > 0)
    period_mult = 1 - pow(ps.p_freq_ramp, 3) * 0.01
    period_mult_slide = -pow(ps.p_freq_dramp, 3) * 0.000001

    duty_cycle = 0.5 - ps.p_duty * 0.5
    duty_cycle_slide = -ps.p_duty_ramp * 0.00005

    if ps.p_arp_mod >= 0:
        arpeggio_multiplier = 1 - pow(ps.p_arp_mod, 2) * 0.9
    else:
        arpeggio_multiplier = 1 + pow(ps.p_arp_mod, 2) * 10

    arpeggio_time = floor(pow(1 - ps.p_arp_speed, 2) * 20000 + 32)
    if ps.p_arp_speed == 1: arpeggio_time = 0

func get_raw_buffer():
    var fltp = 0
    var fltdp = 0
    var fltphp = 0

    var noise_buffer = Array()
    noise_buffer.resize(32)
    for i in noise_buffer.size():
        # Note: randf is inclusive while JS Math.random is exclusive
        noise_buffer[i] = randf() * 2 - 1

    var envelope_stage = 0
    var envelope_elapsed = 0

    var vibrato_phase = 0

    var phase = 0
    var ipp = 0
    var flanger_buffer = Array()
    flanger_buffer.resize(1024)
    flanger_buffer.fill(0)

    var num_clipped = 0

    var buffer = PackedByteArray()
    var normalized = [] # PackedFloat32Array()

    var sample_sum = 0
    var num_summed = 0
    var summands = floor(44100 / sample_rate)

    var t = 0
    while true:

        # Repeats
        if repeat_time != 0 and elapsed_since_repeat >= repeat_time:
            init_for_repeat()

        # Arpeggio
        if arpeggio_time != 0 and t >= arpeggio_time:
            arpeggio_time = 0
            period *= arpeggio_multiplier

        # Frequency slide, and frequency slide slide!
        period_mult += period_mult_slide
        period *= period_mult
        if period > period_max:
            period = period_max
            if enable_frequency_cutoff:
                break

        # Vibrato
        var rfperiod = period
        if vibrato_amplitude > 0:
            vibrato_phase += vibrato_speed
            rfperiod = period * (1 + sin(vibrato_phase) * vibrato_amplitude)

        var iperiod := floori(rfperiod)
        if iperiod < OVERSAMPLING: iperiod = OVERSAMPLING

        # Square wave duty cycle
        duty_cycle = duty_cycle_slide
        if duty_cycle < 0: duty_cycle = 0
        if duty_cycle > 0.5: duty_cycle = 0.5

        # Volume envelope
        envelope_elapsed += 1
        if envelope_elapsed > envelope_length[envelope_stage]:
            envelope_elapsed = 0

            envelope_stage += 1
            if envelope_stage > 2:
                break

        var env_vol
        var envf
        if envelope_length[envelope_stage] == 0:
            envf = 0
        else:
            envf = envelope_elapsed / envelope_length[envelope_stage]

        if envelope_stage == 0:
            # Attack
            env_vol = envf
        elif envelope_stage == 1:
            # Sutain
            env_vol = 1 + (1 - envf) * 2 * envelope_punch
        else:
            # Decay
            env_vol = 1 - envf

        # Flanger step
        flanger_offset += flanger_offset_slide
        var iphase := absi(floor(flanger_offset))
        if iphase > 1023: iphase = 1023

        if flthp_d != 0:
            flthp *= flthp_d
            if flthp < 0.00001:
                flthp = 0.00001
            if flthp > 0.1:
                flthp = 0.1

        # 8x oversampling
        var sample = 0
        for si in range(OVERSAMPLING):
            var sub_sample = 0
            phase += 1
            if phase >= iperiod:
                phase %= iperiod
                if wave_shape == NOISE:
                    for i in noise_buffer.size():
                        # Note: randf is inclusive
                        noise_buffer[i] = randf() * 2 - 1

            # Base waveform
            var fp = phase as float / iperiod
            # print("fp: ", fp)
            match wave_shape:
                SQUARE:
                    if fp < duty_cycle:
                        sub_sample = 0.5
                    else:
                        sub_sample = -0.5
                SAWTOOTH:
                    if fp < duty_cycle:
                        sub_sample = -1 + 2 * fp / duty_cycle
                    else:
                        sub_sample = 1 - 2 * (fp - duty_cycle) / (1 - duty_cycle)
                SINE:
                    sub_sample = sin(fp * TAU)
                    # print("sub_sample: ", sub_sample)
                NOISE:
                    sub_sample = noise_buffer[floori(phase as float * 32 / iperiod)]
                _:
                    printerr("[ERROR] Bad wave type: ", wave_shape)

            # Low-pass filter
            var pp = fltp
            fltw *= fltw_d
            if fltw < 0: fltw = 0
            if fltw > 0.1: fltw = 0.1
            if enable_low_pass_filter:
                fltdp += (sub_sample - fltp) * fltw
                fltdp -= fltdp * fltdmp
            else:
                fltp = sub_sample
                fltdp = 0
            fltp += fltdp

            # High-pass filter
            fltphp += fltp - pp
            fltphp -= fltphp * flthp
            sub_sample = fltphp

            # Flanger
            flanger_buffer[ipp & 1023] = sub_sample
            sub_sample += flanger_buffer[(ipp - iphase + 1024) & 1023]
            ipp = (ipp + 1) & 1023

            # final accumulation and envelope application
            sample += sub_sample * env_vol

        # Accumulate samples appropriately for sample rate
        sample_sum += sample
        num_summed += 1
        if num_summed >= summands:
            num_summed = 0
            sample = sample_sum / summands
            sample_sum = 0
        else:
            continue

        sample = sample / OVERSAMPLING * master_volume
        # print("sample: ", sample)
        sample *= gain
        # print("gained sample: ", sample)

        # store the original normalized floating point sample
        normalized.push_back(sample)

        if bits_per_channel == 8:
            # 8 bit
            # Rescale [-1, 1) to [0, 256)
            sample = floor((sample + 1) * 128)
            # print("floored sample: ", sample)
            if sample > 255:
                sample = 255
                num_clipped += 1
            elif sample < 0:
                sample = 0
                num_clipped += 1
            # print("clipped sample: ", sample)
            buffer.push_back(sample)
        else:
            # 16 bit
            # Rescale [-1, 1) to [-32768, 32768)
            sample = floor(sample * (1<<15))
            if sample >= (1<<15):
                sample = (1 << 15) - 1
                num_clipped += 1
            elif sample < -(1<<15):
                sample = -(1<<15)
                num_clipped += 1
            buffer.push_back(sample & 0xFF)
            buffer.push_back((sample >> 8) & 0xFF)

        # End of while loop
        t += 1

    # print("bits_per_channel: ", bits_per_channel)
    var format: int
    if bits_per_channel == 8:
        # 8 bit
        format = AudioStreamWAV.Format.FORMAT_8_BITS
    else:
        # 16 bit
        format = AudioStreamWAV.Format.FORMAT_16_BITS

    return {
        "buffer": buffer,
        "normalized": normalized,
        "clipped": num_clipped,
        "format": format,
    }
