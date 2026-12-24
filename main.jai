#import "Basic";
P :: #import "PXL";
M :: #import "Math";
#load "puzzle.jai";
#load "paint.jai";

Mode :: enum {
    LOADING;
    TITLE;
    PLAY;
    PAUSED;
    OVER;
}

mode: Mode;
bench: Bench;
font, waltz, tap, click, join, bell, finish: *P.Asset;
music: P.Audio_Ref;
best: int;
muted: bool;
gravity, lock_time, repeat_time, sparkle, toast: float;
last_direction: int;
celebrate: bool;
chips: [45]Chip;

Chip :: struct {
    x: float;
    y: float;
    vx: float;
    vy: float;
    kind: int;
}

#if OS == .WASM {
    web_loading :: (active: bool) #foreign;
}

main :: () {
    result: P.Result;

    #if OS == .WASM {
        web_loading(true);
    }

    result = P.entry("BadCastle", "Timber and Twine", .{init = start, update = update, render = paint});
    assert(result == .SUCCESS, "PXL startup: %", result);
}

start :: (user: *void) -> P.Result {
    result: P.Result;
    data: [8]u8;
    status: P.Result;
    n: int;

    #if OS != .WASM {
        System :: #import "System";
        S :: #import "String";
        P.asset_change_cwd(S.path_strip_filename(System.get_path_of_running_executable()));
    }

    P.window_set_title("Timber & Twine");
    P.window_set_logical_coords(.{}, .{1120, 760});
    P.set_fixed_fps(0);
    P.input_simulate_dpad_with_analog(.FOUR_WAY);
    result = P.asset_add_pack("workshop.pak");

    if result != .SUCCESS {
        return result;
    }

    font = P.asset_load("apl333.fnt");
    waltz = P.asset_load("waltz.wav");
    tap = P.asset_load("tap.wav");
    click = P.asset_load("turn.wav");
    join = P.asset_load("join.wav");
    bell = P.asset_load("bell.wav");
    finish = P.asset_load("finish.wav");
    status, n = P.record_read("best", 0, data);

    if status == .SUCCESS && n == 8 {
        memcpy(*best, data.data, 8);

        if best < 0 || best > 1_000_000_000 {
            best = 0;
        }
    }

    return P.window_set_res(1120, 760);
}

// Open with a small joinery exercise. The first beam fits the middle slot.
reset :: () {
    bench = new_bench(cast, no_check(u32)P.time_get_ticks() + 73);
    bench.current = cut(3);
    bench.x = 3;
    bench.board[13] = .[2, 2, 2, 0, 0, 0, 6, 6, 6];
    bench.board[12] = .[2, 4, 4, 0, 0, 0, 0, 5, 5];
    gravity = 0;
    lock_time = 0;
    sparkle = 0;
    toast = 0;
    last_direction = 0;
}

place :: () {
    before := bench.orders;
    shelves: [5]Shelf;
    rows := settle(*bench, shelves);

    if rows {
        sparkle = 0.72;
        toast = 1.45;
        celebrate = bench.orders > before;

        for i: 0..rows - 1 {
            for kind, x: shelves[i].pieces {
                n := i * COLS + x;
                chips[n] = .{392 + 42 * cast(float)x, 75 + 42 * cast(float)shelves[i].y,
                    cast(float)((n * 109) % 320) - 160, -180 - cast(float)((n * 71) % 240), kind};
            }
        }

        for i: rows * COLS..chips.count - 1 {
            chips[i].kind = 0;
        }

        P.audio_play(bell, pitch = ifx celebrate then 1.26 else 1.0);
    }
    else {
        P.audio_play(join, pitch = 0.9 + 0.03 * cast(float)bench.next.kind);
    }

    gravity = 0;
    lock_time = 0;

    if bench.score > best {
        data: [8]u8;

        best = bench.score;
        memcpy(data.data, *best, 8);
        P.record_write("best", 0, data);
    }

    if bench.full {
        mode = .OVER;
        P.audio_pause(music);
        P.audio_play(finish);
    }
}

key :: (k: P.Scancode) -> bool {
    return P.input_scancode_pressed(k);
}

pad :: (b: P.Gamepad_Button) -> bool {
    return P.input_gamepad_button_pressed(0, b);
}

held :: (k: P.Scancode, b: P.Gamepad_Button) -> bool {
    return key(k) || P.input_scancode_down(k) || pad(b) || P.input_gamepad_button_down(0, b);
}

over :: (r: P.Rect) -> bool {
    p := P.input_mouse_pos();

    return p.x >= r.x && p.x < r.x + r.w && p.y >= r.y && p.y < r.y + r.h;
}

pressed :: (r: P.Rect) -> bool {
    return over(r) && P.input_mouse_pressed(.LEFT);
}

button :: (i: int) -> P.Rect {
    return .{345 + 87 * cast(float)i, 674, 82, 62};
}

mute_box :: P.Rect.{829, 674, 111, 62};
pause_box :: P.Rect.{950, 674, 114, 62};
action_box :: P.Rect.{425, 369, 270, 62};

update :: (user: *void) {
    confirm: bool;
    pause: bool;
    dt: float;
    pointer: bool;
    dir: int;
    interval: float;

    if key(.Q) {
        P.quit();

        return;
    }

    if mode == .LOADING {
        assert(!P.asset_errors_present(), "Failed to load workshop.pak");

        if P.asset_load_progress() < 1 {
            return;
        }

        reset();
        mode = .TITLE;

        #if OS == .WASM {
            web_loading(false);
        }
    }

    if !P.input_gamepad_assigned(0) {
        for P.input_get_gamepads() {
            if P.input_gamepad_assign(it.joystick_id, 0) == .SUCCESS {
                break;
            }
        }
    }

    if key(.F) {
        if P.window_get_fullscreen() == .WINDOWED {
            P.window_set_fullscreen(.FULLSCREEN_BORDERLESS);
        }
        else {
            P.window_set_fullscreen(.WINDOWED);
        }
    }

    if key(.M) || pad(.BACK) || pressed(mute_box) {
        muted = !muted;
        P.audio_set_master_volume(ifx muted then 0.0 else 1.0);
    }

    confirm = key(.RETURN) || key(.SPACE) || pad(.SOUTH) || pressed(action_box);
    pause = key(.P) || key(.ESCAPE) || pad(.START) || pressed(pause_box);

    if mode == .TITLE || mode == .OVER {
        if confirm || pad(.START) || pressed(pause_box) {
            if mode == .OVER {
                reset();
            }

            if !music_started {
                music = P.audio_play(waltz, domain = 1, looping = true, priority = 100, volume = 0.68);
                music_started = true;
            }
            else {
                P.audio_resume(music);
            }

            P.audio_play(click);
            mode = .PLAY;
        }

        return;
    }

    if mode == .PAUSED {
        if pause || confirm {
            mode = .PLAY;
            P.audio_resume(music);
        }

        return;
    }

    if pause {
        mode = .PAUSED;
        P.audio_pause(music);

        return;
    }

    dt = min(P.time_delta(), 0.08);
    toast -= dt;
    sparkle -= dt;

    if sparkle > 0 {
        for * chips {
            it.x += it.vx * dt;
            it.y += it.vy * dt;
            it.vy += 980 * dt;
        }
    }

    pointer = P.input_mouse_pressed(.LEFT) || P.input_mouse_down(.LEFT);
    dir = 0;

    if held(.LEFT, .DPAD_LEFT) || (pointer && over(button(0))) {
        dir -= 1;
    }

    if held(.RIGHT, .DPAD_RIGHT) || (pointer && over(button(1))) {
        dir += 1;
    }

    repeat_time -= dt;

    if dir && (dir != last_direction || repeat_time <= 0) {
        if slide(*bench, dir, 0) {
            P.audio_play(tap);
        }

        repeat_time = ifx dir != last_direction then 0.21 else 0.082;
    }

    last_direction = dir;

    if key(.UP) || key(.X) || pad(.DPAD_UP) || pad(.SOUTH) || pressed(button(2)) {
        if turn(*bench) {
            P.audio_play(click);
        }
    }

    if key(.SPACE) || pad(.EAST) || pressed(button(4)) {
        bench.y = landing(*bench);
        place();

        return;
    }

    interval = max(0.16, 0.87 - 0.055 * cast(float)bench.orders);

    if held(.DOWN, .DPAD_DOWN) || (pointer && over(button(3))) {
        interval = 0.052;
    }

    gravity += dt;

    if gravity >= interval {
        gravity = 0;
        slide(*bench, 0, 1);
    }

    if fits(*bench, bench.current, bench.x, bench.y + 1) {
        lock_time = 0;
    }
    else {
        lock_time += dt;

        if lock_time >= 0.4 {
            place();
        }
    }
}

music_started: bool;
