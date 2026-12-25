// All art uses PXL primitives in a 1120 x 760 logical viewport.
ink :: 0x442733;
oak :: 0x955038;
cream :: 0xffeac1;
brass :: 0xffc878;
felt :: 0x2c6557;
timber :: int.[0, 0x78b5af, 0xeab04b, 0xa58ac2, 0x8db889, 0xc5787a, 0x78a1ca, 0xd78052];

rgb :: (v: int, alpha: float = 1) -> PXL.Color {
    return .{cast(float)(v >> 16) / 255, cast(float)((v >> 8) & 255) / 255, cast(float)(v & 255) / 255, alpha};
}

box :: (x: float, y: float, w: float, h: float, c: int, a: float = 1) {
    PXL.draw_rect_fill(.{x, y, w, h}, rgb(c, a));
}

wash :: (x: float, y: float, w: float, h: float, top: int, bottom: int) {
    a := rgb(top);
    b := rgb(bottom);
    PXL.draw_rect_fill(.{x, y, w, h}, .{a, a, b, b});
}

dot :: (x: float, y: float, r: float, c: int, a: float = 1) {
    PXL.draw_ellipse_fill(.{x - r, y - r, r * 2, r * 2}, rgb(c, a));
}

stroke :: (x: float, y: float, u: float, v: float, w: float, c: int, a: float = 1) {
    PXL.draw_line(.{x, y}, .{u, v}, w, rgb(c, a));
}

label :: (s: string, x: float, y: float, size: float, c: int) {
    PXL.draw_text(font, s, .{x, y}, size, 1.03, rgb(c), .ALIGN_CENTER);
}

bolt :: (x: float, y: float) {
    dot(x, y + 1, 5, ink);
    dot(x, y, 4, 0xe8a35e);
    stroke(x - 2, y + 2, x + 2, y - 2, 1, oak);
}

frame :: (w: float, h: float, face: int) {
    box(-5, -5, w + 10, h + 16, 0x27161f);
    wash(-2, -2, w + 4, h + 8, 0xd99357, 0x794031);
    box(3, 3, w - 6, h - 6, ink);
    box(6, 6, w - 12, h - 12, face);

    for u: float.[12, w - 12] {
        bolt(u, 12);
        bolt(u, h - 12);
    }
}

tile :: (x: float, y: float, size: float, kind: int) {
    s := size - 2;
    box(x + 1, y + 2, s, s, 0x24141b);
    box(x + 1, y + 1, s, s - 1, timber[kind]);
    box(x + 1, y + s - 4, s, 5, ink, 0.38);
    box(x + 1, y + 1, s, 3, 0xfff2b8, 0.48);
    box(x + 1, y + 2, 3, s - 6, cream, 0.22);
    box(x + s - 2, y + 2, 3, s - 6, ink, 0.18);

    // Short irregular grain marks and a knot in the face of the wood.

    for j: 0..2 {
        v := y + s * (0.24 + cast(float)j * 0.2);
        u := x + s * (0.15 + 0.07 * cast(float)((kind + j) % 4));
        stroke(u, v, u + s * 0.46, v - 1, 1.6, ink, 0.17);
    }

    dot(x + s * 0.68, y + s * 0.42, s * 0.085, ink, 0.21);
    dot(x + s * 0.69, y + s * 0.40, s * 0.04, cream, 0.32);
}

pine :: (x: float, y: float, h: float, c: int) {
    box(x - 2, y - h * 0.6, 4, h * 0.6, c);

    for j: 0..2 {
        t := cast(float)j * 0.19;
        w := h * (0.13 + t * 0.23);
        PXL.draw_triangle_fill(.{x, y - h + h * t}, .{x - w, y - h * 0.5 + h * t}, .{x + w, y - h * 0.5 + h * t}, rgb(c));
    }
}

window_view :: (t: float) {
    PXL.draw_transform_push(.{0, 143});
    defer PXL.draw_transform_pop();
    frame(256, 175, ink);
    wash(8, 8, 240, 159, 0x35485f, 0xf4a16f);

    for i: 0..23 {
        x := 14 + cast(float)((i * 73) % 229);
        y := 12 + cast(float)((i * 17) % 56);
        dot(x, y, 1.3, cream, 0.62 + 0.36 * M.sin(t * 2 + cast(float)i));
    }

    dot(188, 56, 33, brass, 0.09);
    dot(188, 56, 24, 0xffdf9c);

    for i: 0..4 {
        x := 8 + cast(float)i * 48;
        y := 69 + cast(float)((i * 41) % 49);
        PXL.draw_triangle_fill(.{x, y + 18}, .{x + 30, y}, .{x + 48, y + 23}, rgb(0x586076));
        box(x, y + 18, 48, 149 - y, 0x586076);
    }

    for i: 0..10 {
        pine(28 + cast(float)i * 20, 164, 50 + cast(float)((i * 41) % 42), 0x2c4b52);
    }

    for i: 0..6 {
        pine(34 + cast(float)i * 31, 167, 63 + cast(float)((i * 31) % 57), 0x1b3439);
    }

    box(8, 153, 240, 14, 0x1b3439);
    box(124, 7, 9, 160, ink);
    box(8, 81, 240, 7, ink);
    wash(-15, 170, 284, 16, 0xe19b64, 0x8c4734);
    box(-15, 186, 284, 5, ink);
    plant();
}

plant :: () {
    PXL.draw_transform_push(.{17, 137});
    defer PXL.draw_transform_pop();

    for i: -2..2 {
        x := 24 + cast(float)i * 13;
        y := -32 + M.abs(cast(float)i) * 9;
        stroke(24, 16, x, y, 3, 0x84954e);
        PXL.draw_ellipse_fill(.{x - 7, y - 11, 14, 24}, rgb(ifx i % 2 then 0x92b564 else 0xc1c973));
    }

    box(5, 4, 38, 29, 0xb95536);
    box(0, 0, 48, 9, 0xe27b4f);
    box(9, 11, 6, 19, brass, 0.4);
}

room :: () {
    PXL.draw_clear(rgb(0x301d23));

    for i: 0..13 {
        x := cast(float)i * 80;
        wash(x + 2, 0, 76, 760, ifx i % 2 then 0x744231 else 0x69392d, 0x382029);
        box(x + 3, 0, 2, 760, brass, 0.12);

        for j: 0..5 {
            u := x + 9 + cast(float)((i * 7 + j * 19) % 58);
            y := cast(float)((i * 113 + j * 133) % 714);
            stroke(u, y, u + 2, y + 75, 2, ink, 0.33);
        }
    }

    wash(0, 651, 1120, 109, 0x935137, 0x4b2928);
    box(0, 650, 1120, 5, 0xefaa62);
    box(0, 735, 1120, 4, ink);
}

left_column :: (state: *Game_State) {
    window_view(cast(float)PXL.time_get_current());
    label("Timber", 128, 46, 54, cream);
    label("& Twine", 128, 99, 48, brass);
    stroke(4, 102, 34, 102, 2, brass);
    stroke(221, 102, 251, 102, 2, brass);

    for x: float.[5, 251] {
        dot(x, 102, 4, brass);
    }

    order(state);
    label("M   Sound     P   Pause", 128, 704, 21, cream);
}

order :: (using state: *Game_State) {
    PXL.draw_transform_push(.{0, 361});
    defer PXL.draw_transform_pop();
    frame(256, 265, 0xf6d7a2);
    i := bench.orders % 3;
    label(tprint("ORDER  No. %", bench.orders + 1), 128, 29, 19, oak);
    stroke(35, 49, 221, 49, 1, oak);

    if i == 0 {
        box(89, 87, 78, 60, oak);
        box(95, 87, 66, 56, 0xe5a159);

        for x: 0..3 {
            box(96 + 16 * cast(float)x, 88, 2, 54, oak, 0.35);
        }

        PXL.draw_triangle_fill(.{128, 60}, .{77, 96}, .{179, 96}, rgb(0xb45638));
        stroke(77, 96, 130, 59, 7, ink);
        stroke(126, 59, 179, 96, 7, ink);
        dot(128, 113, 13, ink);
        dot(128, 134, 4, oak);
        box(82, 143, 92, 6, ink);
    }
    else if i == 1 {
        stroke(102, 94, 86, 147, 11, ink);
        stroke(154, 94, 170, 147, 11, ink);
        box(93, 119, 70, 8, oak);
        box(69, 81, 118, 18, oak);
        box(69, 79, 118, 10, 0xde9054);
    }
    else {
        box(74, 61, 108, 88, oak);

        for j: 0..1 {
            y := 69 + cast(float)j * 39;
            box(82, y, 92, 32, ink);

            for k: 1..7 {
                h := 16 + cast(float)((k * 7 + j * 3) % 15);
                box(74 + cast(float)k * 12, y + 32 - h, 10, h, timber[k]);
            }
        }
    }

    label(delivery[i], 128, 174, 30, ink);
    label(tprint("Full rows: % of %", bench.shelves, goal(bench.orders)), 128, 207, 20, oak);

    for j: 0..goal(bench.orders) - 1 {
        w := 176.0 / cast(float)goal(bench.orders);
        box(40 + w * cast(float)j, 230, w - 3, 12, ifx j < bench.shelves then felt else 0xd0a16e);
    }
}

ledger :: (using state: *Game_State) {
    PXL.draw_transform_push(.{0, 36});
    frame(256, 161, felt);
    label("S C O R E", 128, 30, 20, brass);
    label(tprint("%", bench.score), 128, 77, 53, cream);
    label(tprint("Best   %", best), 128, 129, 23, cream);
    PXL.draw_transform_pop();

    PXL.draw_transform_push(.{0, 228});
    frame(256, 180, 0x36202a);
    label("NEXT CUT", 128, 30, 20, brass);
    p := bench.next;

    for c: p.cells {
        tile(128 + cast(float)(2 * c.x - p.width) * 17, 108 + cast(float)(2 * c.y - p.height) * 17, 34, p.kind);
    }

    PXL.draw_transform_pop();
    PXL.draw_transform_push(.{0, 439});
    frame(256, 187, 0x583129);
    label("At the bench", 128, 31, 25, brass);

    for s, i: string.["Left / Right    Move", "Up    Turn", "Down    Lower", "Space    Drop"] {
        label(s, 128, 67 + cast(float)i * 30, 20, cream);
    }

    PXL.draw_transform_pop();
}

field :: (using state: *Game_State) {
    frame(420, 630, oak);
    box(13, 13, 394, 604, 0x22171e);
    PXL.draw_transform_push(.{21, 21});
    defer PXL.draw_transform_pop();

    for y: 0..ROWS - 1 {
        for x: 0..COLS - 1 {
            u := 42 * cast(float)x;
            v := 42 * cast(float)y;
            kind := bench.board[y][x];

            if kind {
                tile(u, v, 42, kind);
            }
            else {
                box(u + 1, v + 1, 40, 40, ifx (x + y) % 2 then 0x362731 else 0x33252e);
            }
        }
    }

    if !bench.full {
        end := landing(*bench);
        p := bench.current;

        for c: p.cells {
            x := 42 * cast(float)(bench.x + c.x);
            y := 42 * cast(float)(end + c.y);
            PXL.draw_rect(.{x + 3, y + 3, 36, 36}, rgb(timber[p.kind], 0.7), 2);
            box(x + 4, y + 4, 34, 34, timber[p.kind], 0.15);
            tile(x, 42 * cast(float)(bench.y + c.y), 42, p.kind);
        }
    }

    if sparkle > 0 {
        for chips {
            if it.kind {
                box(it.x, it.y, 9, 6, timber[it.kind], min(sparkle * 3, 1));
            }
        }
    }

    if toast > 0 && mode == .PLAY {
        text := ifx celebrate then "Order filled!  +300" else "Shelf complete!";
        box(57, 116, 264, 44, ink, 0.94);
        label(text, 189, 138, 24, brass);
    }
}

control :: (r: PXL.Rect, s: string, primary := false) {
    PXL.draw_transform_push(.{r.x, r.y});
    defer PXL.draw_transform_pop();
    pointer, valid := PXL.draw_transform_point_inverse(PXL.input_mouse_pos());
    hot := valid && pointer.x >= 0 && pointer.x < r.w && pointer.y >= 0 && pointer.y < r.h;
    y := ifx hot && PXL.input_mouse_down(.LEFT) then 4.0 else 0.0;
    box(0, 4, r.w, r.h, ink);
    box(0, y, r.w, r.h - 3, ink);
    face := ifx primary then felt else 0xd49458;
    box(3, y + 3, r.w - 6, r.h - 9, face);
    box(3, y + 3, r.w - 6, 3, cream, 0.42);

    if hot {
        box(3, y + 3, r.w - 6, r.h - 9, cream, 0.15);
    }

    label(s, r.w / 2, y + r.h / 2 - 1, ifx primary then 24.0 else 21.0, ifx primary then cream else ink);
}

paint :: (using state: *Game_State) {
    if mode == .LOADING {
        PXL.draw_clear(rgb(ink));

        return;
    }

    room();
    PXL.draw_transform_push(.{46, 0});
    left_column(state);
    PXL.draw_transform_pop();

    PXL.draw_transform_push(.{818, 0});
    ledger(state);
    PXL.draw_transform_pop();

    PXL.draw_transform_push(.{350, 33});
    field(state);
    PXL.draw_transform_pop();

    PXL.draw_transform_push(toolbar_origin);

    for s, i: string.["Left", "Right", "Turn", "Down", "Drop"] {
        control(button(i), s, i == 4);
    }

    control(mute_box, ifx muted then "Unmute" else "Mute");
    control(pause_box, ifx mode == .PLAY then "Pause" else ifx mode == .PAUSED then "Resume" else "Play");
    PXL.draw_transform_pop();

    if mode != .PLAY {
        title: string;
        prompt: string;
        hint: string;

        PXL.draw_transform_push(dialog_origin);
        defer PXL.draw_transform_pop();
        frame(340, 232, 0xf6d7a2);
        title = "First shift";
        prompt = "Start work";
        hint = "Fill rows to craft each order.";

        if mode == .PAUSED {
            title = "Tea break";
            prompt = "Resume";
            hint = "Your bench is waiting.";
        }

        if mode == .OVER {
            title = "Bench full";
            prompt = "New shift";
            hint = tprint("% orders   /   % points", bench.orders, bench.score);
        }

        label(title, 170, 46, 39, ink);
        label(hint, 170, 88, 22, oak);
        label("Space or tap below", 170, 115, 18, oak);
        control(action_box, prompt, true);
    }
}
