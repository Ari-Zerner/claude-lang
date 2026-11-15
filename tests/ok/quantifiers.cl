# backends: lean
# `all` and `any` (D35): a Bool expression about every item, or about some item, of a range or a list. It runs
# as a loop that stops at the first item that settles it; to a proof it is a "for all" or a "there is".
# Every `ensures` here is proved except the ones marked.

# built by `append`: every item is at least `lo`
fn clamp_low(xs: List[Int], lo: Int) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(result): result[j] >= lo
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

# the same loop without its `all` invariant: nothing says what the items are while it runs, so the `ensures`
# is true and checked at run time, but not proved
fn clamp_unproved(xs: List[Int], lo: Int) -> List[Int]
  ensures all x in result: x >= lo  # unproved: follows from what is true when the `for`
  var out: List[Int] = []
  for i in 0 until length(xs)
    invariant length(out) == i
    if xs[i] < lo
      out = append(list: out, item: lo)
    else
      out = append(list: out, item: xs[i])
    end if
  end for
  return out
end fn clamp_unproved

# filled in place from the back; the invariant counts the passes made
fn reversed_a(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] == xs[length(xs) - 1 - j]
  let n = length(xs)
  var out = repeat(item: 0, times: n)
  for i in 0 until n
    invariant length(out) == n
    invariant all j in 0 until i: out[n - 1 - j] == xs[j]
    out[n - 1 - i] = xs[i]
  end for
  return out
end fn reversed_a

# the same loop; the invariant names the places filled so far
fn reversed_b(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] == xs[length(xs) - 1 - j]
  let n = length(xs)
  var out = repeat(item: 0, times: n)
  for i in 0 until n
    invariant length(out) == n
    invariant all j in n - i until n: out[j] == xs[n - 1 - j]
    out[n - 1 - i] = xs[i]
  end for
  return out
end fn reversed_b

# a running maximum written back in place leaves the list sorted
fn running_max(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 1 until length(result): result[j - 1] <= result[j]
  var out = xs
  for i in 1 until length(xs)
    invariant length(out) == length(xs)
    invariant all j in 1 until i: out[j - 1] <= out[j]
    if out[i - 1] > out[i]
      out[i] = out[i - 1]
    end if
  end for
  return out
end fn running_max

# a `return` inside the loop; -1 means no item is `w`
fn index_of(xs: List[Int], w: Int) -> Int
  ensures result == -1 or (0 <= result and result < length(xs))
  ensures result == -1 or xs[result] == w
  ensures result != -1 or (all x in xs: x != w)
  ensures result == -1 or (any x in xs: x == w)
  for i in 0 until length(xs)
    invariant all j in 0 until i: xs[j] != w
    if xs[i] == w
      return i
    end if
  end for
  return -1
end fn index_of

# `any` is the `contains` that programs keep writing; `through` includes its end
fn contains(xs: List[String], w: String) -> Bool
  ensures result == (any x in xs: x == w)
  return any x in xs: x == w
end fn contains

fn has_square_root(n: Int) -> Bool
  example has_square_root(n: 49)
  example not has_square_root(n: 50)
  example has_square_root(n: 0)
  return any r in 0 through n: r * r == n
end fn has_square_root

# one quantifier as the whole condition of another
fn all_positive(g: List[List[Int]]) -> Bool
  example all_positive(g: [[1, 2], [3]])
  example not all_positive(g: [[1, 2], [0]])
  example all_positive(g: [])
  return all row in g: all v in row: v > 0
end fn all_positive

fn main() uses io
  print(clamp_low(xs: [1, 5, 2], lo: 3))
  print(clamp_unproved(xs: [1, 5, 2], lo: 3))
  print(reversed_a(xs: [1, 2, 3]))
  print(reversed_b(xs: [1, 2, 3]))
  print(running_max(xs: [3, 1, 4, 1, 5]))
  print(index_of(xs: [4, 7, 9], w: 9))
  print(index_of(xs: [4, 7, 9], w: 5))
  print(contains(xs: ["north", "south"], w: "south"))
  print(contains(xs: [], w: "south"))
  print(has_square_root(n: 144))
  let xs = [0, 2, 4]
  if any x in xs: x == 4
    print("has 4")
  end if
  print((all j in 0 until 3: xs[j] == 2 * j))
  print((all j in 5 until 0: j < 0))
  print((any x in clamp_low(xs: [], lo: 0): x == x))
  print("{(all x in xs: x < 4)} and {(any x in xs: x < 0)}")
end fn main
