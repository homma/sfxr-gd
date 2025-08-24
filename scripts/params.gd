class_name Params

# Wave shapes
enum { SQUARE, SAWTOOTH, SINE, NOISE }

# Core data structure

# Sound generation parameters are on [0,1]
# unless noted SIGNED and thus on [-1,1]

var old_params := true   # Note what structure this is

# Wave shape
var wave_type = SQUARE

# Envelope
var p_env_attack = 0    # Attack time
var p_env_sustain = 0.3 # Sustain time
var p_env_punch = 0     # Sustain punch
var p_env_decay = 0.4   # Decay time

# Tone
var p_base_freq = 0.3   # Start frequency
var p_freq_limit = 0    # Min frequency cutoff
var p_freq_ramp = 0     # Slide (SIGNED)
var p_freq_dramp = 0    # Delta slide (SIGNED)

# Vibrato
var p_vib_strength = 0  # Vibrato depth
var p_vib_speed = 0     # Vibrato speed

# Tonal change
var p_arp_mod = 0       # Change amount (SIGNED)
var p_arp_speed = 0     # Change speed

# Square wave duty (propion of time signal is high vs. low)
var p_duty = 0          # Square duty
var p_duty_ramp = 0     # Duty sweep (SIGNED)

# Repeat
var p_repeat_speed = 0  # Repeat speed

# Flanger
var p_pha_offset = 0    # Flanger offset (SIGNED)
var p_pha_ramp = 0      # Flanger sweep (SIGNED)

# Low-pass filter
var p_lpf_freq = 1      # Low-pass filter cutoff
var p_lpf_ramp = 0      # Low-pass filter cutoff sweep (SIGNED)
var p_lpf_resonance = 0 # Low-pass filter resonance

# High-pass filter
var p_hpf_freq = 0      # High-pass filter cutoff
var p_hpf_ramp = 0      # High-pass filter cutoff sweep (SIGNED)

# Sample parameters
var sound_vol = 0.5
var sample_rate = 44100
var sample_size = 8

# Helper functions
func sqr(x: float) -> float:
    return x * x

func cube(x: float) -> float:
    return x * x * x

func sign(x: float) -> float:
    return -1 if x < 0 else 1

# log
func logb(x: float, base: float) -> float:
    return log(x) / log(base)

# func pow(base: float, exp: float) -> float:

func frnd(p_range: float) -> float:
    # JS Math.random: 0 <= n < 1    // exclusive
    # GDScript randf: 0 <= n <= 1   // inclusive
    return randf() * p_range

func rndr(from: float, to: float) -> float:
    # inclusive: the result includes `to`
    return randf_range(from, to)

func rnd(p_max: int) -> int:
    return randi_range(0, p_max)

# Presets

# These functions roll up random sounds appropriate to
# various typical game events

func pickup_coin() -> Params:
    wave_type = SAWTOOTH
    p_base_freq = 0.4 + frnd(0.5)
    p_env_attack = 0
    p_env_sustain = frnd(0.1)
    p_env_decay = 0.1 + frnd(0.4)
    p_env_punch = 0.3 + frnd(0.3)

    if rnd(1):
        p_arp_speed = 0.5 + frnd(0.2)
        p_arp_mod = 0.2 + frnd(0.4)

    return self

func laser_shoot():
    pass

func explosion():
    pass

func power_up():
    pass

func hist_hurt():
    pass

func jump():
    pass

func blip_select():
    pass

func synth():
    pass

func tone():
    wave_type = SINE
    p_base_freq = 0.35173364    # 440 Hz
    p_env_attack = 0
    p_env_sustain = 0.6641      # 1 sec
    p_env_decay = 0
    p_env_punch = 0

    return self

func click():
    pass

func random():
    pass

func muate():
    pass
