#import "Basic";
#import "File";
#import "File_Utilities";
Pack :: #import "Respack";
M :: #import "Math";

main :: () {
    assert(make_directory_if_it_does_not_exist("build/assets", recursive = true));
    assert(Pack.font("resources/fonts/APL333.ttf",
        "build/assets/apl333.png", "build/assets/apl333.fnt", 40, 8));
    compose();
    assert(Pack.resourcepack("build/assets", "build/workshop.pak"));
}

// Original mono score and percussion. All synthesis happens in the host tool.
RATE :: 24000;

Wave :: struct {
    riff: u32 = 0x46464952;
    size: u32;
    wave: u32 = 0x45564157;
    fmt: u32 = 0x20746d66;
    length: u32 = 16;
    pcm: u16 = 1;
    channels: u16 = 1;
    rate: u32 = RATE;
    bytes: u32 = RATE * 2;
    align: u16 = 2;
    bits: u16 = 16;
    data: u32 = 0x61746164;
    count: u32;
}

#assert size_of(Wave) == 44;

note :: (samples: []float, start: int, hz: float, gain: float, decay: float, wood := false) {
    for i: 0..min(cast(int)(decay * RATE * 7), samples.count) - 1 {
        t := cast(float)i / RATE;
        a := 6.2831853 * hz * t;
        envelope := min(t * (ifx wood then 2400.0 else 180.0), 1.0) * M.exp(-t / decay);
        tone := M.sin(a) + 0.31 * M.sin(a * (ifx wood then 2.74 else 2.003)) + 0.12 * M.sin(a * 3.01);
        samples[(start + i) % samples.count] += gain * envelope * tone;
    }
}

save :: (path: string, samples: []float) {
    pcm: *s16;
    count := samples.count * 2;
    bytes := cast(*u8)alloc(44 + count);

    defer {
        free(bytes);
    }

    (cast(*Wave)bytes).* = .{size = cast(u32)(count + 36), count = cast(u32)count};
    pcm = cast(*s16)(bytes + 44);

    for samples {
        pcm[it_index] = cast(s16)(clamp(it, -1, 1) * 32767);
    }

    assert(write_entire_file(path, bytes, count + 44));
}

compose :: () {
    stamp := file_modtime_and_size("assets.jai");

    for name: string.["waltz", "turn", "tap", "join", "bell", "finish"] {
        beat :: 7200;
        size: int;
        s: []float;
        path := tprint("build/assets/%.wav", name);
        time, _, exists := file_modtime_and_size(path);

        if exists && time >= stamp {
            continue;
        }

        size = ifx name == "waltz" then 16 * 6 * beat else RATE;
        s = NewArray(size, float);

        defer {
            free(s.data);
        }

        memset(s.data, 0, size * 4);

        if name == "waltz" {
            // Six eighths per bar. The wrapped tails sustain across the loop.
            chords :: [4]float.[.[130.81, 261.63, 329.63, 392.00], .[110, 261.63, 329.63, 440],
                .[87.31, 261.63, 349.23, 440], .[98, 246.94, 293.66, 392]];
            path_notes :: int.[0, 1, 2, 3, 0, 2, 1, 3, 2, 0, 1, 3, 2, 3, 0, 0];
            tune :: float.[659.26, 587.33, 523.25, 493.88, 392, 440, 523.25, 587.33,
                698.46, 659.26, 523.25, 493.88, 440, 587.33, 523.25, 0];

            for chord, i: path_notes {
                c := chords[chord];
                base := i * beat * 6;
                note(s, base, c[0], 0.28, 0.51);

                for n, j: int.[1, 2, 3, 2, 1] {
                    if i % 2 && j == 4 {
                        continue;
                    }

                    note(s, base + (j + 1) * beat, c[n], 0.135, 0.23);
                }

                if tune[i] {
                    note(s, base + (i % 2) * beat, tune[i], 0.155, 0.46);
                }

                if i % 4 == 2 {
                    note(s, base + 4 * beat, c[3] * 2, 0.085, 0.24);
                }
            }
        }
        else if name == "turn" {
            note(s, 0, 580, 0.36, 0.026, true);
            note(s, 900, 810, 0.22, 0.022, true);
        }
        else if name == "tap" {
            note(s, 0, 390, 0.26, 0.016, true);
        }
        else if name == "join" {
            note(s, 0, 146, 0.49, 0.065, true);
            note(s, 360, 238, 0.25, 0.04, true);
        }
        else if name == "bell" {
            for hz, i: float.[523.25, 659.26, 784, 1046.5] {
                note(s, i * 2200, hz, 0.29, 0.16);
            }
        }
        else {
            for hz, i: float.[392, 329.63, 261.63, 196] {
                note(s, i * 3700, hz, 0.3, 0.14);
            }
        }

        save(path, s);
    }
}
