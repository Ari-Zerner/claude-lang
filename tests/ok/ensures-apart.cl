# backends: lean
# One `ensures` that can't be proved doesn't keep the others from being proved. Each `ensures` is checked on
# the way out, and to a proof the trap there (`clTrapAs`) is worth the result itself: "proved" means "if the
# function returns, the result meets it" (D34), and a broken check of another `ensures` means it doesn't
# return. Until 2026-12-30 that trap was worth an unknown value, so here every `ensures` came out unproved.

# the second needs an invariant that relates `n` to how far the loop has got, which `for x in xs` can't name
fn count_pos(xs: List[Int]) -> Int
  ensures result >= 0
  ensures result <= length(xs)  # unproved: follows from what is true when the `for` on line 12 ends
  var n = 0
  for x in xs
    invariant n >= 0
    if x > 0
      n = n + 1
    end if
  end for
  return n
end fn count_pos

# true, but nothing says so to a proof; the first still proves
fn sevens(n: Int) -> Int
  requires n >= 0
  ensures result >= 0
  ensures result != 49 * 49 + 1  # unproved
  var t = 0
  for i in 0 until n
    invariant t >= 0
    t = t + 7
  end for
  return t
end fn sevens

# a caller: `result >= 1` needs only plain's proved `result >= 0`, so it proves; the second really does rest
# on plain's unproved line, and says so
fn plain(n: Int) -> Int
  requires n >= 0
  ensures result != 7 * 7 * 7 * 7  # unproved
  ensures result >= 0
  return 7 * n
end fn plain

fn caller(n: Int) -> Int
  requires n >= 0
  ensures result >= 1
  ensures result != 7 * 7 * 7 * 7 + 1  # unproved: follows from fn plain's
  return plain(n) + 1
end fn caller

fn main() uses io
  print(count_pos([1, -2, 3]))
  print(sevens(3))
  print(caller(3))
end fn main
