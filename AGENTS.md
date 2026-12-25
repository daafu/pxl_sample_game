# Working with Jai

Consult the local Jai installation for guidance that matches the installed compiler:

- `~/apps/jai/how_to/` — language features, syntax, and common tasks.
- `~/apps/jai/examples/` — complete programs and usage examples.
- `~/apps/jai/modules/` — bundled module source, API signatures, and implementation details.

# Source style

## Layout

- Indent with four spaces per level. Align closing braces with their headers. Indent `case` labels one level inside the switch and their bodies one level further.
- Put one statement per line. Wrap long signatures and calls at argument boundaries, indenting continuation lines one level.
- Use single spaces between tokens where spacing is required. Avoid padding declarations or assignments into columns. Leave no trailing whitespace.
- Write calls as `name(arg, other)` and subscripts as `items[i]`. Keep the inside edges of parentheses, brackets, and inline literals tight.
- Use short comments to explain constraints, ownership, units, or the reason for a choice. Put them above the code they describe.

## Blocks and spacing

- Put a blank line before each `if`, loop, and other block-opening statement, and before procedure declarations. Leave a blank line between procedures. Keep `else` and `else if` attached to the preceding branch.
- Use braces for every branch and loop, including single statements. End the header with `{`, start the body on the next line, and put `}` on a separate line. Apply the same layout to procedures and type definitions.
- Never put a blank line immediately after a scope opener. This takes precedence over blank lines before the first statement, including a nested `if`.
- Leave one blank line before `return` unless it starts a scope or a `case` branch.
- Leave one blank line after a closing brace, except before another closing brace or a related branch such as `else if`, `else`, `catch`, or `finally`. Keep those lines together.
- Never use consecutive blank lines. When spacing rules overlap, one blank line satisfies them all.
- Separate consecutive `case` branches with one blank line, including fallthrough and default cases.
- Early local declarations are fine. Declare a local near its first use when that makes the code easier to follow, especially after early returns or in a later stage of a procedure. Preserve evaluation order.
- Put a space after commas and semicolons when another token follows on the same line.
- Put a space on both sides of binary arithmetic, shift, bitwise, comparison, and logical operators, including inside parentheses and subscripts. Keep unary signs and pointer operators attached to their operands.
- Always space equality, inequality, and assignment operators on both sides, including in struct literals, named arguments, and default values: `Style.{asset = asset, color = color, bold = bold}`.
- Give every struct field and enum value its own line.
- Follow these conventions in game, build, and test code. Preserve string contents and asset data.

## Jai conventions

- Use `snake_case` for procedures, variables, parameters, and fields, `Title_Case` for types, and `UPPER_SNAKE_CASE` for enum values. Preserve established acronyms and external binding names.
- Write signatures as `cut :: (kind: int) -> Piece`. Use `name: Type` for explicit types and `name := expression` when the initializer makes the type clear.
- Keep casts, ranges, and member access compact: `cast(float)value`, `0..count - 1`, `p.cells`. Preserve Jai punctuation such as `,,` and `#run,host`.
- Use `.PLAY` and `.{x, y}` when the context supplies the type. Name the type when needed for clarity or inference.
- Write conditions directly after `if` and `while`. Use parentheses to group subexpressions. Prefer early returns for invalid inputs and `continue` for skipped loop iterations.
- Put `else` and `else if` on the line immediately below the preceding `}`, at the same indentation. Indent compile-time `#if` bodies like runtime branches.
- Keep the existing module aliases in game code: `PXL` for PXL and `M` for Math. Place `defer` cleanup near the successful acquisition of the resource it releases.
