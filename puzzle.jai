// Pure simulation: no platform, rendering or audio dependencies.
COLS :: 9;
ROWS :: 14;

Cell :: struct {
    x: int;
    y: int;
}

Piece :: struct {
    kind: int;
    count: int;
    width: int;
    height: int;
    cells: [5]Cell;
}

// Each digit encodes a cell of a three-by-three template, in reading order.
cuts :: string.["01", "013", "012", "01346", "02345", "13457", "03678", "01458", "0134"];

cut :: (kind: int) -> Piece {
    p := Piece.{kind = kind};

    for digit: cuts[kind - 1] {
        n := cast(int)digit - 48;
        p.cells[p.count] = .{n % 3, n / 3};
        p.width = max(p.width, n % 3 + 1);
        p.height = max(p.height, n / 3 + 1);
        p.count += 1;
    }

    return p;
}

turned :: (p: Piece) -> Piece {
    q := p;
    q.width = p.height;
    q.height = p.width;

    for i: 0..p.count - 1 {
        c := p.cells[i];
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
    kind: int;

    if !b.left {
        for * b.bag {
            it.* = it_index + 1;
        }

        b.left = cuts.count;
    }

    b.seed = b.seed * 1664525 + 1013904223;
    index = cast(int)(b.seed >> 8) % b.left;
    kind = b.bag[index];
    b.left -= 1;
    b.bag[index] = b.bag[b.left];

    return cut(kind);
}

fits :: (b: *Bench, p: Piece, x: int, y: int) -> bool {
    if x < 0 || y < 0 || x + p.width > COLS || y + p.height > ROWS {
        return false;
    }

    for i: 0..p.count - 1 {
        c := p.cells[i];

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
    b.next = draw_cut(*b);
    spawn(*b);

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

    for offset: Cell.[.{0, 0}, .{-1, 0}, .{1, 0}, .{-2, 0}, .{2, 0}, .{0, -1}, .{0, -2}] {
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

    for i: 0..b.current.count - 1 {
        c := b.current.cells[i];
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
