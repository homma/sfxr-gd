class_name Sfxr

extends Node

var stream: AudioStreamWAV
var player: AudioStreamPlayer
var params: Params
var sound_effect: SoundEffect

func _ready():
    player = $AudioStreamPlayer

    # params = Params.new().pickup_coin()
    params = Params.new().tone()

    sound_effect = SoundEffect.new(params)

    var buffer = sound_effect.get_raw_buffer()

    stream = AudioStreamWAV.new()
    stream.data = buffer.buffer
    stream.format = buffer.format

    player.stream = stream
    player.play()
