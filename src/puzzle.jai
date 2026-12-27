// Pure simulation: no platform, rendering or audio dependencies.
COLS :: 9;
ROWS :: 14;

Cell :: struct {
    x: int;
    y: int;
}

Piece :: struct {
    kind: int;
    width: int;
    height: int;
    cells: [4]Cell;
}

// I, O, T, S, Z, J, L. Kind zero is reserved for empty board cells.
cuts :: Piece.[
    .{1, 4, 1, .[.{0, 0}, .{1, 0}, .{2, 0}, .{3, 0}]},
    .{2, 2, 2, .[.{0, 0}, .{1, 0}, .{0, 1}, .{1, 1}]},
    .{3, 3, 2, .[.{1, 0}, .{0, 1}, .{1, 1}, .{2, 1}]},
    .{4, 3, 2, .[.{1, 0}, .{2, 0}, .{0, 1}, .{1, 1}]},
    .{5, 3, 2, .[.{0, 0}, .{1, 0}, .{1, 1}, .{2, 1}]},
    .{6, 3, 2, .[.{0, 0}, .{0, 1}, .{1, 1}, .{2, 1}]},
    .{7, 3, 2, .[.{2, 0}, .{0, 1}, .{1, 1}, .{2, 1}]}
];

turned :: (p: Piece) -> Piece {
    q := p;
    q.width = p.height;
    q.height = p.width;

    for c, i: p.cells {
        q.cells[i] = .{p.height - 1 - c.y, c.x};
    }

    return q;
}

Bench :: struct {
    board: [ROWS][COLS]int;
    current: Piece;
    next: Piece;
    x: int;
    y: int;
    score: int;
    orders: int;
    shelves: int;
    chain: int;
    seed: u32;
    bag: [cuts.count]int;
    left: int;
    full: bool;
}

goal :: (orders: int) -> int {
    return 2 + orders % 3;
}

delivery :: string.["Birdhouse", "Footstool", "Bookcase"];

draw_cut :: (b: *Bench) -> Piece {
    index: int;
    cut_index: int;

    if !b.left {
        for * b.bag {
            it.* = it_index;
        }

        b.left = cuts.count;
    }

    b.seed = b.seed * 1664525 + 1013904223;
    index = cast(int)(b.seed >> 8) % b.left;
    cut_index = b.bag[index];
    b.left -= 1;
    b.bag[index] = b.bag[b.left];

    return cuts[cut_index];
}

fits :: (b: *Bench, p: Piece, x: int, y: int) -> bool {
    if x < 0 || y < 0 || x + p.width > COLS || y + p.height > ROWS {
        return false;
    }

    for c: p.cells {
        if b.board[y + c.y][x + c.x] {
            return false;
        }
    }

    return true;
}

spawn :: (b: *Bench) {
    b.current = b.next;
    b.next = draw_cut(b);
    b.x = (COLS - b.current.width) / 2;
    b.y = 0;
    b.full = !fits(b, b.current, b.x, b.y);
}

new_bench :: (seed: u32) -> Bench {
    b := Bench.{seed = seed};
    // Reserve the first bag's I piece for the opening gap.
    b.next = cuts[0];
    b.left = cuts.count - 1;

    for i: 0..b.left - 1 {
        b.bag[i] = i + 1;
    }

    spawn(*b);

    return b;
}

opening_bench :: (seed: u32) -> Bench {
    b := new_bench(seed);
    b.board[13] = .[2, 2, 0, 0, 0, 0, 6, 6, 6];
    b.board[12] = .[2, 2, 0, 0, 0, 0, 6, 0, 0];

    return b;
}

slide :: (b: *Bench, dx: int, dy: int) -> bool {
    if !fits(b, b.current, b.x + dx, b.y + dy) {
        return false;
    }

    b.x += dx;
    b.y += dy;

    return true;
}

turn :: (b: *Bench) -> bool {
    p := turned(b.current);

    for offset: Cell.[.{0, 0}, .{-1, 0}, .{1, 0}, .{-2, 0}, .{2, 0}, .{0, -1}, .{0, -2},
        .{-3, 0}, .{3, 0}, .{0, -3}] {
        // Only the beam can need three cells of clearance at a wall or floor.
        if ((offset.x == -3 || offset.x == 3) && p.width != 4) || (offset.y == -3 && p.height != 4) {
            continue;
        }

        if !fits(b, p, b.x + offset.x, b.y + offset.y) {
            continue;
        }

        b.x += offset.x;
        b.y += offset.y;
        b.current = p;

        return true;
    }

    return false;
}

landing :: (b: *Bench) -> int {
    y := b.y;

    while fits(b, b.current, b.x, y + 1) {
        y += 1;
    }

    return y;
}

// Compact from the bottom. A completed order also sweeps one unfinished
// shelf off the bench, giving the player more headroom for the next order.
Shelf :: struct {
    y: int;
    pieces: [COLS]int;
}

settle :: (b: *Bench, shelves: []Shelf = .{}) -> int {
    dst: int;
    cleared: int;
    empty: [COLS]int;

    for c: b.current.cells {
        b.board[b.y + c.y][b.x + c.x] = b.current.kind;
    }

    dst = ROWS - 1;

    for < y: 0..ROWS - 1 {
        complete := true;

        for b.board[y] {
            if !it {
                complete = false;
                break;
            }
        }

        if complete {
            index := dst - y;

            if index < shelves.count {
                shelves[index] = .{y, b.board[y]};
            }

            continue;
        }

        b.board[dst] = b.board[y];
        dst -= 1;
    }

    cleared = dst + 1;

    for y: 0..cleared - 1 {
        b.board[y] = empty;
    }

    b.chain = ifx cleared then b.chain + 1 else 0;
    b.score += 5 + 100 * cleared * cleared + 25 * max(0, b.chain - 1);
    b.shelves += cleared;

    if b.shelves >= goal(b.orders) {
        b.shelves -= goal(b.orders);
        b.orders += 1;
        b.score += 300;

        for < y: 1..ROWS - 1 {
            b.board[y] = b.board[y - 1];
        }

        b.board[0] = empty;
    }

    spawn(b);

    return cleared;
}
