# claude-lang spec (v0)

This is the whole language. It is new, so don't assume features from other languages: if
something isn't described here, it doesn't exist yet.

## Programs

A program is one `.cl` file of functions and structs. It starts at `fn main()`. Comments start with `#` and
run to the end of the line.

```
fn gcd(a: Int, b: Int) -> Int
  example gcd(a: 12, b: 18) == 6
  example gcd(a: 7, b: 0) == 7
  if b == 0
    return a
  end if
  return gcd(a: b, b: a % b)
end fn gcd

fn main() uses io
  print("gcd = {gcd(a: 48, b: 36)}")
end fn main
```

## Lines and blocks

- **One statement per line.** No `;`, no line continuation. Indentation is not significant
  (use two spaces per level by convention).
- **Blocks have no braces and no `:`.** A block starts with its keyword line and ends with a
  closer that names it: `end if`, `end while`, `end for`, `end match`, and `end fn <name>`,
  `end struct <name>`, `end enum <name>` (repeating the name).

## Types

| Type | Values |
|---|---|
| `Int` | a whole number of any size (it never overflows), e.g. `0`, `42`, `1_000_000`. Negative: `-5` |
| `Bool` | `true`, `false` |
| `String` | text in double quotes, e.g. `"Hello, {name}!"` |
| `List[T]` | a list of `T`s, e.g. `[1, 2, 3]` is `List[Int]`; `List[List[String]]` nests |
| a struct | a type you declare, with named fields (see Structs) |
| an enum | a type you declare, one of several variants (see Enums) |
| `Option[T]` | `Some(x)` or `None`: a `T` that may be missing |
| `Result[T, E]` | `Ok(x)` or `Err(e)`: a `T`, or an error of type `E` |

There are no other types yet: no floats, maps, null. Nothing converts implicitly
(an `Int` is never used as a `Bool`).

## Strings

- Double quotes only, and a string ends on the line it starts. Escapes: `\n` `\t` `\\` `\"`
  `\{` `\}`.
- **Interpolation:** `{expr}` inside a string inserts the value of any expression:
  `"{a} + {b} = {a + b}"`. A string literal can't appear inside `{...}`; put it in a
  `let` first.
- **There is no string `+`.** Join strings with interpolation: `"{first}{second}"`. To build a
  string in a loop: `line = "{line} {x}"`.
- `==` and `!=` compare strings; `length(s)` counts characters. There are no other string
  operations yet (no indexing or slicing).

## Lists

- `[a, b, c]` makes a list; every item has the same type. `[]` works wherever the type is
  known (`f(xs: [])`, `Box(items: [])`, `return []`); a new variable needs it written:
  `var xs: List[Int] = []`.
- `xs[i]` is the item at index `i`, **counting from 0**; the last is `xs[length(xs) - 1]`.
  There's no negative indexing. An index out of range stops the program.
- `length(xs)` is the number of items.
- `append(list: xs, item: x)` **returns a new list** with `x` added; it doesn't change `xs`.
  To grow a variable: `xs = append(list: xs, item: x)` (this is fast).
- `repeat(item: 0, times: n)` is a list of `n` copies of `0`.
- `xs[i] = x` changes one item of a `var` list; `grid[i][j] = x` changes one item of one row.
- **Lists are values, like `Int`s:** `var ys = xs` copies, so changing `ys` never changes
  `xs`, and a function can't change a list it's given. (Copies are made only when needed.)
- `==` compares items; `print` and `{xs}` show `[1, 2, 3]` (strings inside are quoted).
- There are no methods (`xs.append`) and no `+` on lists.

```
fn total(xs: List[Int]) -> Int
  example total([1, 2, 3]) == 6
  example total([]) == 0
  var sum = 0
  for x in xs
    sum = sum + x
  end for
  return sum
end fn total

fn main() uses io
  var xs: List[Int] = []
  xs = append(list: xs, item: 4)
  xs = append(list: xs, item: 5)
  print("{xs} has total {total(xs)}")
end fn main
```

## Structs

```
struct Point
  x: Int
  y: Int
end struct Point
```

- Declared at the top level, one `field: Type` per line. A field can be any type, including a
  struct or a list (`children: List[Tree]`).
- **Make one by calling its name with every field named**, in the declared order:
  `Point(x: 1, y: 2)`. There's no `new` and no `Point { ... }`.
- `p.x` reads a field; `p.x = 5` changes one field of a `var`, at any depth: `line.start.x = 5`,
  `ps[i].score = 0`, `p.items[0] = 1`.
- Structs are values, like lists: `var q = p` copies, and a function can't change one it's given.
- `==` compares every field; `print` and `{p}` show `Point(x: 1, y: 2)`.
- There are no methods: write a function that takes the struct, `fn area(r: Rect) -> Int`.

## Enums and match

```
enum Shape
  Circle(radius: Int)
  Rect(w: Int, h: Int)
  Empty
end enum Shape

fn area(s: Shape) -> Int
  example area(Rect(w: 2, h: 3)) == 6
  match s
    case Circle(r)
      return 3 * r * r
    case Rect(w, h)
      return w * h
    case Empty
      return 0
  end match
end fn area
```

- A variant has fields like a struct, or none. Make one like a call, by the naming rule for
  calls: `Circle(2)` or `Circle(radius: 2)`, `Rect(w: 2, h: 3)`, and plain `Empty`. Variant
  names are used alone (`Empty`, never `Shape.Empty`), so each must be unique.
- `match` runs the one `case` that fits; there's no fall-through and no `break` needed (a
  `break` inside one leaves the enclosing loop). Every variant needs a `case`, or end with
  `case _` to catch the rest.
- Bindings: one field binds positionally (`case Circle(r)`); with more, each name must be a
  field's name (`case Rect(w, h)`, any order), or rename with `case Rect(w: width, h: height)`.
  `case Rect` alone ignores the fields. Bound names can't be assigned.
- Enums are values like structs; `==` compares them, and `print` shows `Rect(w: 2, h: 3)`.

**`Option` and `Result` are built-in enums.** There's no null: a function that may find nothing
returns `Option[T]`, and one that may fail returns `Result[T, E]`.

```
fn find(xs: List[String], x: String) -> Option[Int]
  example find(xs: ["a", "b"], x: "b") == Some(1)
  example find(xs: [], x: "a") == None
  for i in 0 until length(xs)
    if xs[i] == x
      return Some(i)
    end if
  end for
  return None
end fn find
```

- Write `return Some(i)`, not `return i`. `None`, `Ok(x)` and `Err(e)` need their type known
  from where they're used (a `return`, an argument, a field, `var best: Option[Int] = None`).
- An `Option[Int]` is not an `Int`: unpack it with `match`, with `case Some(i)` and
  `case None` (`case Ok(v)` and `case Err(e)` for a `Result`). `x == None` is a valid test.

## Functions

```
fn name(param: Type, other: Type) -> ReturnType uses io
  requires ...
  ensures ...
  example ...
  body
end fn name
```

- Every parameter has a type. `-> ReturnType` is left out if the function returns nothing.
- `uses io` is required if the function calls `print`, or calls any function that `uses io`.
  Leave it out otherwise.
- A function with a return type must `return` a value on every path.
- Functions can be declared in any order and can be recursive. They can't be nested.
- **`example` lines** go right after the `fn` line, before the body. Each is a `Bool`
  expression, usually `f(...) == expected`. The compiler runs every example on every build, and
  a false one is a compile error. Examples can't see parameters or call `uses io` functions;
  write the values out. Calls in examples name their arguments like any other call.
- **`requires` and `ensures` lines** (contracts) go there too, in any order with the examples.
  Each is a `Bool` expression over the parameters, and no `uses io` calls. `requires n >= 0` says
  what callers must pass; a call that breaks it stops the program at the call. `ensures` says what
  the function returns, with `result` naming the value: `ensures result >= 0`. A `return` that
  breaks it stops the program at that `return`. A function that returns nothing has no `ensures`.
  The compiler also tries to **prove** each `ensures` from the `requires`, for every input; one it
  can't prove gets a warning (`unproved`, with the reason) and is still checked at run time.
  It also calls a function with an unproved `ensures` on small inputs that the `requires` allow. A
  call that breaks the `ensures` (`ensures-false`) or stops the program (`input-crashed`: a bad
  index, a callee's broken `requires`, endless recursion) is a compile error that names the call.
  So when a function needs something of its inputs, say it: `requires length(xs) > 0`.

  ```
  fn isqrt(n: Int) -> Int
    requires n >= 0
    ensures result * result <= n and (result + 1) * (result + 1) > n
    example isqrt(10) == 3
    var r = 0
    while (r + 1) * (r + 1) <= n
      invariant r >= 0 and r * r <= n
      decreases n - r * r
      r = r + 1
    end while
    return r
  end fn isqrt
  ```
- **`invariant` and `decreases` lines** go first in a loop's body, and they are how an `ensures` gets
  proved through a loop. `invariant <Bool>` says what is true every time the loop is about to test
  its condition: before the first pass, after each pass, and when the loop ends. So after the loop,
  the invariant holds and the condition doesn't; above, that is exactly the `ensures`. Pick an
  invariant that is true at the start, that one pass keeps true, and that says enough about the
  variables the loop changes. A `while` also needs one `decreases <Int>`: a number that is never
  negative there and gets smaller on every pass, which is why the loop stops. A `for` needs no
  `decreases`. In `for i in a until b`, `i` in an invariant is the next index (`b` once the loop is
  over); `for x in xs` can't name `x` in one, so loop over an index to say something about the
  items seen so far. These lines may use the function's parameters, the variables the loop
  assigns, and a `let` from before the loop whose value is made from the parameters alone
  (`let n = length(xs)`). A loop with no `invariant` still runs; the `ensures` after it is just
  less likely to be proved. The `unproved` warning names the loop and what clc couldn't show: an
  `invariant` line when the loop starts; a pass keeping a line, making the `decreases` smaller, or
  returning only what meets the `ensures`; or the `ensures` once the loop is over. A proof that
  takes too long is given up on its own: that `ensures` is `unproved` ("ran out of time") and the
  build goes on. Fewer or simpler invariants are the usual cure.
- **To say something about every item, use `all`** (see Expressions), in an `ensures` and in the
  invariant that gets it proved: an `all` over the indexes the loop has dealt with so far. Write one
  fact per line, so that the `unproved` warning can name the line clc couldn't show.

  ```
  fn clamp_low(xs: List[Int], lo: Int) -> List[Int]
    ensures length(result) == length(xs)
    ensures all x in result: x >= lo
    var out: List[Int] = []
    for i in 0 until length(xs)
      invariant length(out) == i
      invariant all j in 0 until i: out[j] >= lo
      if xs[i] < lo
        out = append(list: out, item: lo)
      else
        out = append(list: out, item: xs[i])
      end if
    end for
    return out
  end fn clamp_low
  ```

## Calls

- **With more than one argument, every argument is named, in the order the function declares
  them:** `gcd(a: 48, b: 36)`. Names use `:`, not `=`.
- With exactly one argument, naming is optional: `factorial(5)` or `factorial(n: 5)`.
- A call whose result isn't used is an error, unless the function returns nothing. Discard a
  result on purpose with `let _ = f(x)`.

## Statements

| Statement | Meaning |
|---|---|
| `let x = expr` | constant; can't be reassigned. Optional type: `let x: Int = 5` |
| `var x = expr` | variable; reassign with `x = expr` (same type) |
| `x = expr` | assignment, only to a `var` |
| `return expr` / `return` | leave the function (with a value if it has a return type) |
| `if` / `else if` / `else` / `end if` | conditions must be `Bool` |
| `while cond` ... `end while` | loop while `cond` is true |
| `for x in xs` ... `end for` | once per item of the list `xs`, in order |
| `for i in 0 until n` ... `end for` | `i` = 0, 1, ..., n - 1 (`until` stops before the end) |
| `for i in 1 through n` ... `end for` | `i` = 1, 2, ..., n (`through` includes the end) |
| `break` / `continue` | leave the innermost loop / skip to its next round |
| `f(args)` | call a function for its effect |
| `xs[i] = expr` | change one item of a `var` list |
| `p.x = expr` | change one field of a `var` struct |
| `print(x)` | built in: prints any value and a newline; needs `uses io` |

```
fn sign(x: Int) -> Int
  if x < 0
    return -1
  else if x == 0
    return 0
  else
    return 1
  end if
end fn sign
```

`for` loops count up by 1. Add `reversed` at the end of the line to go the other way:
`for i in 0 until n reversed` is n - 1 down to 0; `for x in xs reversed` is last to first.
The bounds and the list are evaluated once, before the loop starts. The loop variable can't be
assigned (use `while` for other steps), and a range whose start is past its end runs 0 times.

A name can't be reused inside a function: no shadowing, and no redeclaring in an inner block.
A variable declared inside a block is visible only in that block.

## Expressions

| Operators | Operands -> result |
|---|---|
| `+ - * / %` | `Int` -> `Int`. `%` is never negative and `a == b * (a / b) + a % b`, so for `b > 0`, `/` rounds down: `-7 / 2` is `-4`, `-7 % 2` is `1` |
| `< <= > >=` | `Int` -> `Bool` |
| `== !=` | two values of the same type -> `Bool` |
| `and or not` | `Bool` -> `Bool` (short-circuit) |
| `-x` | negation |

Precedence, loosest to tightest: `and`/`or`, comparisons, `+ -`, `* / %`, unary `-`/`not`.
`+ -` and `* / %` group left to right. Parentheses are **required** where readings commonly
differ:

- mixing `and` with `or`: write `(a and b) or c`;
- chained comparisons: `a < b < c` is an error, write `a < b and b < c`;
- `/` or `%` followed by `*`, `/` or `%`: write `(a / b) * c`;
- `not` in front of a comparison or arithmetic: write `not (a == b)`.

**`all` and `any`** ask about every item, or about some item, of a range or a list. They are written
like a `for` line, then `:` and a `Bool` condition, and are `Bool` expressions themselves:

```
all i in 0 until n: xs[i] >= 0       # every i from 0 to n - 1
any i in 1 through n: i * i == n     # some i from 1 to n
all x in xs: x >= 0                  # every item of the list
any x in xs: x == wanted             # is `wanted` in the list? (there is no `x in xs` test)
```

- Over nothing (an empty list, a range whose start isn't below its end), `all` is true and `any` is
  false. The items are checked in order, stopping at the first one that settles the answer.
- The variable is a new name, known only in the condition. The condition can't call `uses io`
  functions.
- **The condition runs to the end of the line.** So a quantifier is the whole expression of its
  line (`if any x in xs: x == wanted`, `return all x in xs: x > 0`, `ensures all x in result: x >= lo`),
  and anywhere else it goes in parentheses: `n > 0 and (all x in xs: x > 0)`,
  `not (any x in xs: x < 0)`, `print((all x in xs: x > 0))`.
- In an `all`, every part of the condition joined by `and` must mention the variable (in an `any`,
  every part joined by `or`): a part that doesn't is a separate fact, and goes on its own line or
  outside the parentheses. One quantifier can be the whole condition of another:
  `all row in grid: all v in row: v >= 0`.

## Errors

The compiler reports every error at once as `file:line:col: error[code]: message`, with the
source line and usually a `fix:` line. At run time, division by zero, a list index out of range, `repeat`
with a negative count and a broken `requires` or `ensures` stop the program with `file:line:col: runtime error: ...` (exit code 70).

## Running

```
python3 clc.py run prog.cl     # build and run
python3 clc.py check prog.cl   # errors only
python3 clc.py test prog.cl    # build and run the examples
```
