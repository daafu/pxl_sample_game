#import "Basic";
PXL :: #import "PXL";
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

Game_State :: struct {
    mode: Mode;
    bench: Bench;
    music: PXL.Audio_Ref;
    music_started: bool;
    best: int;
    muted: bool;
    gravity: float;
    lock_time: float;
    repeat_time: float;
    sparkle: float;
    toast: float;
    last_direction: int;
    celebrate: bool;
    chips: [4 * COLS]Chip;
}

// Transient references into the runtime's asset registry.
atlas, font, waltz, tap, click, join, bell, finish: *PXL.Asset;

Chip :: struct {
    x: float;
    y: float;
    vx: float;
    vy: float;
    kind: int;
}

base_game :: PXL.Game_Description(Game_State).{
    org = "BadCastle", name = "Timber and Twine",
    init = start, update = update, render = paint
};

#if OS == .WASM {
    web_loading :: (active: bool) #foreign;
}

#if !PXL.DEVELOPMENT {
    game :: base_game;
}
else {
    S :: #import "String";

    game :: #run -> PXL.Game_Description(Game_State) {
        result := base_game;
        result.command = command;
        result.before_reload = before_reload;
        result.after_reload = after_reload;
        result.assets_reloaded = assets_reloaded;

        return result;
    };

    command :: (state: *Game_State, cmd: *PXL.Command) {
        b := *state.bench;

        if cmd.name == {
            case "help";
                for string.["observe", "score", "board", "reset [seed]"] {
                    PXL.Cmd.reply(cmd, it);
                }

            case "observe";
                PXL.Cmd.reply_object(cmd, "mode", state.mode, "score", b.score, "orders", b.orders,
                    "piece", b.current, "x", b.x, "y", b.y, "next", b.next, "board", b.board);

            case "score";
                PXL.Cmd.reply(cmd, b.score);

            case "board";
                PXL.Cmd.reply(cmd, b.board);

            case "reset";
                if state.mode == .LOADING {
                    PXL.Cmd.error(cmd, "Wait for assets and step one update before resetting");

                    return;
                }

                seed, ok := PXL.Cmd.arg_int(cmd, 0);

                if cmd.args.count && (!ok || seed <= 0 || seed > 0xffffffff || cmd.args.count != 1) {
                    PXL.Cmd.error(cmd, "Expected a positive 32-bit seed");

                    return;
                }

                reset(state);

                if ok {
                    b.* = opening_bench(xx seed);
                }

                state.mode = .PLAY;

            case;
                PXL.Cmd.error(cmd, "Unknown command: %", cmd.name);
        }
    }

    development :: PXL.Development.{
        source_root = #run S.path_strip_filename(S.trim_right(#filepath, "/\\")),
        command = .["jai", "build_desktop.jai", "-quiet", "-",
            #run ifx PXL.OPTIMIZED then "reload-release" else "reload"],
        assets = .{source_root = "resources", output_root = "build/assets",
            command = .["jai", "build_assets.jai", "-quiet", "-", "--quiet"]}
    };

    assets_reloaded :: (state: *Game_State, changes: []PXL.Asset_Change) {
        for changes {
            PXL.Log.msg(.INFO, "Workshop", "Asset %: %", it.kind, it.path);

            if it.asset == atlas {
                for *tiles {
                    it.* = .{};
                }
            }

            if it.asset == waltz && state.music_started {
                state.music = PXL.Audio.play(waltz, domain = 1, looping = true, priority = 100, volume = 0.68);

                if state.mode != .PLAY {
                    PXL.Audio.pause(state.music);
                }
            }
        }
    }

    before_reload :: (state: *Game_State, restarting: bool) {
        if restarting && state.music_started {
            PXL.Audio.stop(state.music);
        }
    }

    after_reload :: (state: *Game_State, restarting: bool) {
        bind_assets(PXL.Assets.find);

        if restarting {
            PXL.Audio.set_master_volume(1);
            read_best(state);
        }
    }
}

start :: (state: *Game_State) -> PXL.Result {
    #if OS == .WASM {
        web_loading(true);
    }

    PXL.Window.set_title("Timber & Twine");
    PXL.Window.set_logical_coords(.{}, .{1120, 760});
    PXL.Time.set_fixed_fps(0);
    PXL.Input.simulate_dpad_with_analog(.FOUR_WAY);

    result := PXL.Assets.add_pack();

    if result != .SUCCESS {
        return result;
    }

    bind_assets(PXL.Assets.load);
    read_best(state);

    return PXL.Window.set_res(1120, 760);
}

WORKSHOP_ASSETS :: 1;

bind_assets :: (lookup: (int, string) -> *PXL.Asset) {
    atlas = lookup(WORKSHOP_ASSETS, "workshop.sp");
    font = lookup(WORKSHOP_ASSETS, "apl333.fnt");
    waltz = lookup(WORKSHOP_ASSETS, "waltz.wav");
    tap = lookup(WORKSHOP_ASSETS, "tap.wav");
    click = lookup(WORKSHOP_ASSETS, "turn.wav");
    join = lookup(WORKSHOP_ASSETS, "join.wav");
    bell = lookup(WORKSHOP_ASSETS, "bell.wav");
    finish = lookup(WORKSHOP_ASSETS, "finish.wav");
}

read_best :: (using state: *Game_State) {
    data: [8]u8;
    status, n := PXL.Record.read("best", 0, data);

    if status == .SUCCESS && n == 8 {
        memcpy(*best, data.data, 8);

        if best < 0 || best > 1_000_000_000 {
            best = 0;
        }
    }
}

// Open with a small joinery exercise. The first beam fits the middle slot.
reset :: (using state: *Game_State) {
    bench = opening_bench(cast, no_check(u32)PXL.Time.get_ticks() + 73);
    gravity = 0;
    lock_time = 0;
    sparkle = 0;
    toast = 0;
    last_direction = 0;
}

place :: (using state: *Game_State) {
    before := bench.orders;
    shelves: [4]Shelf;
    rows := settle(*bench, shelves);

    #if PXL.DEVELOPMENT {
        PXL.Cmd.event_object("piece_placed", "rows", rows, "score", bench.score);
    }

    if rows {
        sparkle = 0.72;
        toast = 1.45;
        celebrate = bench.orders > before;

        for i: 0..rows - 1 {
            for kind, x: shelves[i].pieces {
                n := i * COLS + x;
                chips[n] = .{21 + 42 * cast(float)x, 21 + 42 * cast(float)shelves[i].y,
                    cast(float)((n * 109) % 320) - 160, -180 - cast(float)((n * 71) % 240), kind};
            }
        }

        for i: rows * COLS..chips.count - 1 {
            chips[i].kind = 0;
        }

        PXL.Audio.play(bell, pitch = ifx celebrate then 1.26 else 1.0);
    }
    else {
        PXL.Audio.play(join, pitch = 0.9 + 0.03 * cast(float)bench.next.kind);
    }

    gravity = 0;
    lock_time = 0;

    if bench.score > best {
        data: [8]u8;

        best = bench.score;
        memcpy(data.data, *best, 8);
        result := PXL.Record.replace("best", data);

        if result != .SUCCESS {
            PXL.Log.msg(.WARN, "Workshop", "Could not save high score: %", result);
        }
    }

    if bench.full {
        mode = .OVER;
        PXL.Audio.pause(music);
        PXL.Audio.play(finish);
    }
}

key :: (k: PXL.Scancode) -> bool {
    return PXL.Input.scancode_pressed(k);
}

pad :: (b: PXL.Gamepad_Button) -> bool {
    return PXL.Input.gamepad_button_pressed(0, b);
}

held :: (k: PXL.Scancode, b: PXL.Gamepad_Button) -> bool {
    return key(k) || PXL.Input.scancode_down(k) || pad(b) || PXL.Input.gamepad_button_down(0, b);
}

over :: (r: PXL.Rect, origin: PXL.Vector2) -> bool {
    p := PXL.Input.mouse_pos();
    p.x -= origin.x;
    p.y -= origin.y;

    return p.x >= r.x && p.x < r.x + r.w && p.y >= r.y && p.y < r.y + r.h;
}

pressed :: (r: PXL.Rect, origin: PXL.Vector2 = toolbar_origin) -> bool {
    return over(r, origin) && PXL.Input.mouse_pressed(.LEFT);
}

toolbar_origin :: PXL.Vector2.{345, 674};
dialog_origin :: PXL.Vector2.{390, 232};

button :: (i: int) -> PXL.Rect {
    return .{87 * cast(float)i, 0, 82, 62};
}

mute_box :: PXL.Rect.{484, 0, 111, 62};
pause_box :: PXL.Rect.{605, 0, 114, 62};
action_box :: PXL.Rect.{35, 137, 270, 62};

update :: (using state: *Game_State) {
    confirm: bool;
    pause: bool;
    dt: float;
    pointer: bool;
    dir: int;
    interval: float;

    if key(.Q) {
        PXL.quit();

        return;
    }

    if mode == .LOADING {
        assert(!PXL.Assets.errors_present(), "Failed to load workshop assets");

        if PXL.Assets.load_progress(WORKSHOP_ASSETS) < 1 {
            return;
        }

        reset(state);
        mode = .TITLE;

        #if OS == .WASM {
            web_loading(false);
        }
    }

    if !PXL.Input.gamepad_assigned(0) {
        for PXL.Input.get_gamepads() {
            if PXL.Input.gamepad_assign(it.joystick_id, 0) == .SUCCESS {
                break;
            }
        }
    }

    if key(.F) {
        if PXL.Window.get_fullscreen() == .WINDOWED {
            PXL.Window.set_fullscreen(.FULLSCREEN_BORDERLESS);
        }
        else {
            PXL.Window.set_fullscreen(.WINDOWED);
        }
    }

    if key(.M) || pad(.BACK) || pressed(mute_box) {
        muted = !muted;
        PXL.Audio.set_master_volume(ifx muted then 0.0 else 1.0);
    }

    confirm = key(.RETURN) || key(.SPACE) || pad(.SOUTH) || pressed(action_box, dialog_origin);
    pause = key(.P) || key(.ESCAPE) || pad(.START) || pressed(pause_box);

    if mode == .TITLE || mode == .OVER {
        if confirm || pad(.START) || pressed(pause_box) {
            if mode == .OVER {
                reset(state);
            }

            if !music_started {
                music = PXL.Audio.play(waltz, domain = 1, looping = true, priority = 100, volume = 0.68);
                music_started = true;
            }
            else {
                PXL.Audio.resume(music);
            }

            PXL.Audio.play(click);
            mode = .PLAY;
        }

        return;
    }

    if mode == .PAUSED {
        if pause || confirm {
            mode = .PLAY;
            PXL.Audio.resume(music);
        }

        return;
    }

    if pause {
        mode = .PAUSED;
        PXL.Audio.pause(music);

        return;
    }

    dt = min(PXL.Time.delta(), 0.08);
    toast -= dt;
    sparkle -= dt;

    if sparkle > 0 {
        for * chips {
            it.x += it.vx * dt;
            it.y += it.vy * dt;
            it.vy += 980 * dt;
        }
    }

    pointer = PXL.Input.mouse_pressed(.LEFT) || PXL.Input.mouse_down(.LEFT);
    dir = 0;

    if held(.LEFT, .DPAD_LEFT) || (pointer && over(button(0), toolbar_origin)) {
        dir -= 1;
    }

    if held(.RIGHT, .DPAD_RIGHT) || (pointer && over(button(1), toolbar_origin)) {
        dir += 1;
    }

    repeat_time -= dt;

    if dir && (dir != last_direction || repeat_time <= 0) {
        if slide(*bench, dir, 0) {
            PXL.Audio.play(tap);
        }

        repeat_time = ifx dir != last_direction then 0.21 else 0.082;
    }

    last_direction = dir;

    if key(.UP) || key(.X) || pad(.DPAD_UP) || pad(.SOUTH) || pressed(button(2)) {
        if turn(*bench) {
            PXL.Audio.play(click);
        }
    }

    if key(.SPACE) || pad(.EAST) || pressed(button(4)) {
        bench.y = landing(*bench);
        place(state);

        return;
    }

    interval = max(0.16, 0.87 - 0.055 * cast(float)bench.orders);

    if held(.DOWN, .DPAD_DOWN) || (pointer && over(button(3), toolbar_origin)) {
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
            place(state);
        }
    }
}
