extends RefCounted
## Procedural sounds, sfxr-style. make() builds an AudioStreamWAV from a
## small parameter set, so the game has real, designed sounds with no
## binary assets. The parameters are plain numbers, so a game can tune
## them in data or generate variations at runtime (a higher pitch for a
## bigger hit, a lower one for a heavier one). For sounds designed by
## ear, jsfxr (https://sfxr.me/) exports .wav files; drop those in the
## sounds folder and the SoundBank loads them instead of these.
## Params: wave ("sine", "square", "saw", "noise"; an unknown wave
## falls back to sine), freq (start Hz), slide (end Hz, 0 keeps it
## flat), duration (seconds), volume, attack (seconds to full
## volume), decay (seconds to fade out), seed (noise seed, default
## 12345).

static func make(params: Dictionary) -> AudioStreamWAV:
	var rate := 22050
	var duration: float = params.get("duration", 0.15)
	var count := int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var wave: String = params.get("wave", "sine")
	var freq: float = params.get("freq", 440.0)
	var slide: float = params.get("slide", 0.0)
	var volume: float = params.get("volume", 0.5)
	var attack: float = params.get("attack", 0.005)
	var decay: float = params.get("decay", duration)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(params.get("seed", 12345))
	var phase := 0.0
	for i in range(count):
		var t := float(i) / rate
		var f := freq
		if slide > 0.0:
			f = lerpf(freq, slide, t / duration)
		phase += TAU * f / rate
		var v := 0.0
		match wave:
			"sine":
				v = sin(phase)
			"square":
				v = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw":
				v = fmod(phase, TAU) / PI - 1.0
			"noise":
				v = rng.randf_range(-1.0, 1.0)
			_:
				v = sin(phase)
		# Envelope: a fast attack, then a decay to silence.
		var env := 1.0
		if t < attack:
			env = t / maxf(attack, 0.001)
		elif t > duration - decay:
			env = maxf((duration - t) / maxf(decay, 0.001), 0.0)
		v *= env * volume
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream

## A small preset set, tuned by ear. Returns a finished stream, not
## the parameter set, so a variant means calling make() with its own
## numbers. An unknown id returns a plain 440 Hz sine.
static func preset(id: String) -> AudioStreamWAV:
	match id:
		"hit":
			return make({"wave": "noise", "freq": 180.0, "slide": 60.0, "duration": 0.12, "volume": 0.6})
		"swing":
			return make({"wave": "saw", "freq": 600.0, "slide": 200.0, "duration": 0.08, "volume": 0.25})
		"pickup":
			return make({"wave": "sine", "freq": 660.0, "slide": 990.0, "duration": 0.15, "volume": 0.5})
		"craft":
			return make({"wave": "square", "freq": 520.0, "slide": 780.0, "duration": 0.2, "volume": 0.4})
		"level":
			return make({"wave": "sine", "freq": 880.0, "slide": 1320.0, "duration": 0.3, "volume": 0.5})
		"click":
			return make({"wave": "square", "freq": 1000.0, "duration": 0.05, "volume": 0.3})
		"shoot":
			return make({"wave": "square", "freq": 900.0, "slide": 300.0, "duration": 0.1, "volume": 0.4})
		"firecracker_fuse":
			return make({"wave": "noise", "freq": 2400.0, "slide": 1800.0, "duration": 0.22, "volume": 0.35})
		"firecracker_pop":
			return make({"wave": "noise", "freq": 700.0, "slide": 120.0, "duration": 0.16, "volume": 0.65})
		"bomb_fuse":
			return make({"wave": "noise", "freq": 1600.0, "slide": 900.0, "duration": 0.45, "volume": 0.4})
		"bomb_boom":
			return make({"wave": "noise", "freq": 80.0, "slide": 28.0, "duration": 0.75, "volume": 0.9})
		"rocket_whoosh":
			return make({"wave": "saw", "freq": 220.0, "slide": 880.0, "duration": 0.45, "volume": 0.5})
		"explode":
			return make({"wave": "noise", "freq": 120.0, "slide": 40.0, "duration": 0.4, "volume": 0.7})
		"jump":
			return make({"wave": "sine", "freq": 300.0, "slide": 600.0, "duration": 0.12, "volume": 0.4})
		"die":
			return make({"wave": "saw", "freq": 400.0, "slide": 80.0, "duration": 0.4, "volume": 0.5})
		"gem_drop":
			# Flagship chime falling: bright crystal ping.
			return make({"wave": "sine", "freq": 1568.0, "slide": 1046.0, "duration": 0.35, "volume": 0.55, "decay": 0.3})
		"coin_caught":
			# Bright square ding, a different voice from
			# the gem_pickup chime.
			return make({"wave": "square", "freq": 1318.0,
				"slide": 1760.0, "duration": 0.22,
				"volume": 0.42, "decay": 0.25})
		"gem_pickup":
			# Flagship chime rising: the reward arpeggio sweep.
			return make({"wave": "sine", "freq": 1046.0, "slide": 2093.0, "duration": 0.4, "volume": 0.6, "decay": 0.35})
		_:
			return make({"wave": "sine", "freq": 440.0, "duration": 0.1})

## Build a stream from the JSON that sfxr.me shows. A port of jsfxr's
## engine (public domain, github.com/chr15m/jsfxr), output as 16-bit.
static func from_sfxr(p: Dictionary) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.get("seed", 12345))
	var g := func(key: String) -> float: return float(p.get(key, 0.0))
	var wave := int(g.call("wave_type"))
	var lpf: float = g.call("p_lpf_freq")
	var fltw := pow(lpf, 3) * 0.1
	var fltw_d: float = 1.0 + g.call("p_lpf_ramp") * 0.0001
	var fltdmp := minf(5.0 / (1.0 + pow(g.call("p_lpf_resonance"), 2) * 20.0) * (0.01 + fltw), 0.8)
	var flthp: float = pow(g.call("p_hpf_freq"), 2) * 0.1
	var flthp_d: float = 1.0 + g.call("p_hpf_ramp") * 0.0003
	var vib_speed: float = pow(g.call("p_vib_speed"), 2) * 0.01
	var vib_amp: float = g.call("p_vib_strength") * 0.5
	var lengths := [int(pow(g.call("p_env_attack"), 2) * 100000.0),
		int(pow(g.call("p_env_sustain"), 2) * 100000.0), int(pow(g.call("p_env_decay"), 2) * 100000.0)]
	var punch: float = g.call("p_env_punch")
	var offset: float = pow(g.call("p_pha_offset"), 2) * 1020.0 * signf(g.call("p_pha_offset"))
	var offset_slide: float = pow(g.call("p_pha_ramp"), 2) * signf(g.call("p_pha_ramp"))
	var repeat: float = g.call("p_repeat_speed")
	var repeat_time := 0 if repeat == 0.0 else int(pow(1.0 - repeat, 2) * 20000.0 + 32.0)
	var gain := exp(float(p.get("sound_vol", 0.5))) - 1.0
	var start_period: float = 100.0 / (pow(g.call("p_base_freq"), 2) + 0.001)
	var max_period: float = 100.0 / (pow(g.call("p_freq_limit"), 2) + 0.001)
	var cutoff: bool = g.call("p_freq_limit") > 0.0
	var start_mult: float = 1.0 - pow(g.call("p_freq_ramp"), 3) * 0.01
	var mult_slide: float = -pow(g.call("p_freq_dramp"), 3) * 0.000001
	var start_duty: float = 0.5 - g.call("p_duty") * 0.5
	var duty_slide: float = -g.call("p_duty_ramp") * 0.00005
	var arp: float = g.call("p_arp_mod")
	var arp_mult := 1.0 - arp * arp * 0.9 if arp >= 0.0 else 1.0 + arp * arp * 10.0
	var arp_speed: float = g.call("p_arp_speed")
	var arp_start := 0 if arp_speed == 1.0 else int(pow(1.0 - arp_speed, 2) * 20000.0 + 32.0)
	var period := start_period
	var period_mult := start_mult
	var duty := start_duty
	var arp_time := arp_start
	var noise := PackedFloat64Array()
	noise.resize(32)
	for i in 32:
		noise[i] = rng.randf_range(-1.0, 1.0)
	var flanger := PackedFloat64Array()
	flanger.resize(1024)
	var data := PackedByteArray()
	var fltp := 0.0
	var fltdp := 0.0
	var fltphp := 0.0
	var vib_phase := 0.0
	var stage := 0
	var elapsed := 0
	var phase := 0
	var ipp := 0
	var since_repeat := 0
	var t := -1
	while t < 400000:
		t += 1
		if repeat_time != 0:
			since_repeat += 1
			if since_repeat >= repeat_time:
				since_repeat = 0
				period = start_period
				period_mult = start_mult
				duty = start_duty
				arp_time = arp_start
		if arp_time != 0 and t >= arp_time:
			arp_time = 0
			period *= arp_mult
		period_mult += mult_slide
		period *= period_mult
		if period > max_period:
			period = max_period
			if cutoff:
				break
		var real_period := period
		if vib_amp > 0.0:
			vib_phase += vib_speed
			real_period = period * (1.0 + sin(vib_phase) * vib_amp)
		var iperiod := maxi(int(floor(real_period)), 8)
		duty = clampf(duty + duty_slide, 0.0, 0.5)
		elapsed += 1
		if elapsed > lengths[stage]:
			elapsed = 0
			stage += 1
			if stage > 2:
				break
		var envf := float(elapsed) / maxf(lengths[stage], 1.0)
		var env := envf if stage == 0 else (1.0 + (1.0 - envf) * 2.0 * punch if stage == 1 else 1.0 - envf)
		offset += offset_slide
		var iphase := mini(absi(int(floor(offset))), 1023)
		flthp = clampf(flthp * flthp_d, 0.00001, 0.1)
		var sample := 0.0
		for si in 8:
			phase += 1
			if phase >= iperiod:
				phase %= iperiod
				if wave == 3:
					for i in 32:
						noise[i] = rng.randf_range(-1.0, 1.0)
			var fp := float(phase) / iperiod
			var sub := 0.0
			match wave:
				0:
					sub = 0.5 if fp < duty else -0.5
				1:
					sub = -1.0 + 2.0 * fp / duty if fp < duty else 1.0 - 2.0 * (fp - duty) / (1.0 - duty)
				2:
					sub = sin(fp * TAU)
				3:
					sub = noise[phase * 32 / iperiod]
			var pp := fltp
			fltw = clampf(fltw * fltw_d, 0.0, 0.1)
			if lpf != 1.0:
				fltdp += (sub - fltp) * fltw
				fltdp -= fltdp * fltdmp
			else:
				fltp = sub
				fltdp = 0.0
			fltp += fltdp
			fltphp += fltp - pp
			fltphp -= fltphp * flthp
			flanger[ipp] = fltphp
			sample += (fltphp + flanger[(ipp - iphase + 1024) & 1023]) * env
			ipp = (ipp + 1) & 1023
		data.resize(data.size() + 2)
		data.encode_s16(data.size() - 2, int(clampf(sample / 8.0 * gain, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 44100
	stream.data = data
	return stream
