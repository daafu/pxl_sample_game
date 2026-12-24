// All art uses PXL primitives in a 1120 x 760 logical viewport.
ink :: 0x442733;
oak :: 0x955038;
cream :: 0xffeac1;
brass :: 0xffc878;
felt :: 0x2c6557;
timber :: int.[0, 0x8db889, 0xd78052, 0xeab04b, 0x78b5af, 0xc5787a, 0xa58ac2, 0x78a1ca, 0xd487ac, 0xb5bd63];

rgb :: (v: int, alpha: float = 1) -> P.Color {
    return .{cast(float)(v >> 16) / 255, cast(float)((v >> 8) & 255) / 255, cast(float)(v & 255) / 255, alpha};
}

box :: (x: float, y: float, w: float, h: float, c: int, a: float = 1) {
    P.draw_rect_fill(.{x, y, w, h}, rgb(c, a));
}

wash :: (x: float, y: float, w: float, h: float, top: int, bottom: int) {
    a := rgb(top);
    b := rgb(bottom);
    P.draw_rect_fill_gradient(.{x, y, w, h}, .{a, a, b, b});
}

dot :: (x: float, y: float, r: float, c: int, a: float = 1) {
    P.draw_ellipse_fill(.{x - r, y - r, r * 2, r * 2}, rgb(c, a));
}

stroke :: (x: float, y: float, u: float, v: float, w: float, c: int, a: float = 1) {
    P.draw_line(.{x, y}, .{u, v}, w, rgb(c, a));
}

label :: (s: string, x: float, y: float, size: float, c: int) {
    P.draw_text(font, s, .{x - 300, y - 40, 600, 80}, size, 1.03, rgb(c), .ALIGN_CENTER);
}

bolt :: (x: float, y: float) {
    dot(x, y + 1, 5, ink);
    dot(x, y, 4, 0xe8a35e);
    stroke(x - 2, y + 2, x + 2, y - 2, 1, oak);
}

frame :: (x: float, y: float, w: float, h: float, face: int) {
    box(x - 5, y - 5, w + 10, h + 16, 0x27161f);
    wash(x - 2, y - 2, w + 4, h + 8, 0xd99357, 0x794031);
    box(x + 3, y + 3, w - 6, h - 6, ink);
    box(x + 6, y + 6, w - 12, h - 12, face);

    for u: float.[x + 12, x + w - 12] {
        bolt(u, y + 12);
        bolt(u, y + h - 12);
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
        P.draw_triangle_fill(.{x, y - h + h * t}, .{x - w, y - h * 0.5 + h * t}, .{x + w, y - h * 0.5 + h * t}, rgb(c));
    }
}

window_view :: (t: float) {
    frame(46, 143, 256, 175, ink);
    wash(54, 151, 240, 159, 0x35485f, 0xf4a16f);

    for i: 0..23 {
        x := 60 + cast(float)((i * 73) % 229);
        y := 155 + cast(float)((i * 17) % 56);
        dot(x, y, 1.3, cream, 0.62 + 0.36 * M.sin(t * 2 + cast(float)i));
    }

    dot(234, 199, 33, brass, 0.09);
    dot(234, 199, 24, 0xffdf9c);

    for i: 0..4 {
        x := 54 + cast(float)i * 48;
        y := 212 + cast(float)((i * 41) % 49);
        P.draw_triangle_fill(.{x, y + 18}, .{x + 30, y}, .{x + 48, y + 23}, rgb(0x586076));
        box(x, y + 18, 48, 292 - y, 0x586076);
    }

    for i: 0..10 {
        pine(74 + cast(float)i * 20, 307, 50 + cast(float)((i * 41) % 42), 0x2c4b52);
    }

    for i: 0..6 {
        pine(80 + cast(float)i * 31, 310, 63 + cast(float)((i * 31) % 57), 0x1b3439);
    }

    box(54, 296, 240, 14, 0x1b3439);
    box(170, 150, 9, 160, ink);
    box(54, 224, 240, 7, ink);
    wash(31, 313, 284, 16, 0xe19b64, 0x8c4734);
    box(31, 329, 284, 5, ink);

    // Terracotta pot on the sill.

    for i: -2..2 {
        x := 87 + cast(float)i * 13;
        y := 248 + M.abs(cast(float)i) * 9;
        stroke(87, 296, x, y, 3, 0x84954e);
        P.draw_ellipse_fill(.{x - 7, y - 11, 14, 24}, rgb(ifx i % 2 then 0x92b564 else 0xc1c973));
    }

    box(68, 284, 38, 29, 0xb95536);
    box(63, 280, 48, 9, 0xe27b4f);
    box(72, 291, 6, 19, brass, 0.4);
}

room :: (t: float) {
    P.draw_clear(rgb(0x301d23));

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
    window_view(t);
    label("Timber", 174, 46, 54, cream);
    label("& Twine", 174, 99, 48, brass);
    stroke(50, 102, 80, 102, 2, brass);
    stroke(267, 102, 297, 102, 2, brass);

    for x: float.[51, 297] {
        dot(x, 102, 4, brass);
    }
}

order :: () {
    i: int;

    frame(46, 361, 256, 265, 0xf6d7a2);
    i = bench.orders % 3;
    label(tprint("ORDER  No. %", bench.orders + 1), 174, 390, 19, oak);
    stroke(81, 410, 267, 410, 1, oak);

    if i == 0 {
        box(135, 448, 78, 60, oak);
        box(141, 448, 66, 56, 0xe5a159);

        for x: 0..3 {
            box(142 + 16 * cast(float)x, 449, 2, 54, oak, 0.35);
        }

        P.draw_triangle_fill(.{174, 421}, .{123, 457}, .{225, 457}, rgb(0xb45638));
        stroke(123, 457, 176, 420, 7, ink);
        stroke(172, 420, 225, 457, 7, ink);
        dot(174, 474, 13, ink);
        dot(174, 495, 4, oak);
        box(128, 504, 92, 6, ink);
    }
    else if i == 1 {
        stroke(148, 455, 132, 508, 11, ink);
        stroke(200, 455, 216, 508, 11, ink);
        box(139, 480, 70, 8, oak);
        box(115, 442, 118, 18, oak);
        box(115, 440, 118, 10, 0xde9054);
    }
    else {
        box(120, 422, 108, 88, oak);

        for j: 0..1 {
            y := 430 + cast(float)j * 39;
            box(128, y, 92, 32, ink);

            for k: 1..7 {
                h := 16 + cast(float)((k * 7 + j * 3) % 15);
                box(120 + cast(float)k * 12, y + 32 - h, 10, h, timber[k]);
            }
        }
    }

    label(delivery[i], 174, 535, 30, ink);
    label(tprint("Full rows: % of %", bench.shelves, goal(bench.orders)), 174, 568, 20, oak);

    for j: 0..goal(bench.orders) - 1 {
        w := 176.0 / cast(float)goal(bench.orders);
        box(86 + w * cast(float)j, 591, w - 3, 12, ifx j < bench.shelves then felt else 0xd0a16e);
    }
}

ledger :: () {
    p: Piece;

    frame(818, 36, 256, 161, felt);
    label("S C O R E", 946, 66, 20, brass);
    label(tprint("%", bench.score), 946, 113, 53, cream);
    label(tprint("Best   %", best), 946, 165, 23, cream);
    frame(818, 228, 256, 180, 0x36202a);
    label("NEXT CUT", 946, 258, 20, brass);
    p = bench.next;

    for i: 0..p.count - 1 {
        c := p.cells[i];
        tile(946 + cast(float)(2 * c.x - p.width) * 17, 336 + cast(float)(2 * c.y - p.height) * 17, 34, p.kind);
    }

    frame(818, 439, 256, 187, 0x583129);
    label("At the bench", 946, 470, 25, brass);

    for s, i: string.["Left / Right    Move", "Up    Turn", "Down    Lower", "Space    Drop"] {
        label(s, 946, 506 + cast(float)i * 30, 20, cream);
    }
}

field :: () {
    frame(350, 33, 420, 630, oak);
    box(363, 46, 394, 604, 0x22171e);

    for y: 0..ROWS - 1 {
        for x: 0..COLS - 1 {
            u := 371 + 42 * cast(float)x;
            v := 54 + 42 * cast(float)y;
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

        for i: 0..p.count - 1 {
            c := p.cells[i];
            x := 371 + 42 * cast(float)(bench.x + c.x);
            y := 54 + 42 * cast(float)(end + c.y);
            P.draw_rect(.{x + 3, y + 3, 36, 36}, 2, rgb(timber[p.kind], 0.7));
            box(x + 4, y + 4, 34, 34, timber[p.kind], 0.15);
            tile(x, 54 + 42 * cast(float)(bench.y + c.y), 42, p.kind);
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
        box(428, 170, 264, 44, ink, 0.94);
        label(text, 560, 192, 24, brass);
    }
}

control :: (r: P.Rect, s: string, primary := false) {
    face: int;
    hot := over(r);
    y := r.y + (ifx hot && P.input_mouse_down(.LEFT) then 4.0 else 0.0);
    box(r.x, r.y + 4, r.w, r.h, ink);
    box(r.x, y, r.w, r.h - 3, ink);
    face = ifx primary then felt else 0xd49458;
    box(r.x + 3, y + 3, r.w - 6, r.h - 9, face);
    box(r.x + 3, y + 3, r.w - 6, 3, cream, 0.42);

    if hot {
        box(r.x + 3, y + 3, r.w - 6, r.h - 9, cream, 0.15);
    }

    label(s, r.x + r.w / 2, y + r.h / 2 - 1, ifx primary then 24.0 else 21.0, ifx primary then cream else ink);
}

paint :: (user: *void) {
    if mode == .LOADING {
        P.draw_clear(rgb(ink));

        return;
    }

    room(cast(float)P.time_get_current());
    order();
    ledger();
    field();
    label("M   Sound     P   Pause", 174, 704, 21, cream);

    for s, i: string.["Left", "Right", "Turn", "Down", "Drop"] {
        control(button(i), s, i == 4);
    }

    control(mute_box, ifx muted then "Unmute" else "Mute");
    control(pause_box, ifx mode == .PLAY then "Pause" else ifx mode == .PAUSED then "Resume" else "Play");

    if mode != .PLAY {
        title: string;
        prompt: string;
        hint: string;

        frame(390, 232, 340, 232, 0xf6d7a2);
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

        label(title, 560, 278, 39, ink);
        label(hint, 560, 320, 22, oak);
        label("Space or tap below", 560, 347, 18, oak);
        control(action_box, prompt, true);
    }
}
