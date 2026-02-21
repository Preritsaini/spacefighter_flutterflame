import wave, struct, math, random

def generate_sweep(filename, start_freq, end_freq, duration, sample_rate=44100):
    with wave.open(filename, 'w') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(sample_rate)
        
        num_samples = int(duration * sample_rate)
        for i in range(num_samples):
            t = float(i) / sample_rate
            # Linear frequency sweep
            freq = start_freq + (end_freq - start_freq) * (t / duration)
            value = int(32767.0 * math.sin(2.0 * math.pi * freq * t))
            data = struct.pack('<h', value)
            f.writeframesraw(data)

def generate_noise(filename, duration, sample_rate=44100):
    with wave.open(filename, 'w') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(sample_rate)
        
        num_samples = int(duration * sample_rate)
        for i in range(num_samples):
            # exponential decay
            env = math.exp(-3.0 * i / num_samples)
            value = int(random.uniform(-32767, 32767) * env * 0.5) # 0.5 volume
            data = struct.pack('<h', value)
            f.writeframesraw(data)

# Laser (sweep down)
generate_sweep('assets/audio/laser.wav', 1200, 400, 0.1)

# Powerup (sweep up)
generate_sweep('assets/audio/powerup.wav', 400, 1200, 0.3)

# Explosion (noise with decay)
generate_noise('assets/audio/explosion.wav', 0.5)

# Shield (sweep up slow)
generate_sweep('assets/audio/shield.wav', 200, 600, 0.4)

# BGM (simple)
generate_sweep('assets/audio/bgm.wav', 100, 100, 2.0)

print("Generated placeholder sounds.")
