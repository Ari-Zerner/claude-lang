# expect: ensures-false ensures-false input-crashed ensures-false ensures-false
# backends: lean
# `all` and `any` (D35) must not prove a false `ensures`. Each loop is one slip away from one proved in
# tests/ok/quantifiers.cl, and each must come back with an input that breaks it.

# a "clamp" that only copies
fn clamp_low(xs: List[Int], lo: Int) -> List[Int]
  ensures all j in 0 until length(result): result[j] >= lo
  var out: List[Int] = []
  for i in 0 until length(xs)
    invariant length(out) == i
    invariant all j in 0 until i: out[j] >= lo
    out = append(list: out, item: xs[i])
  end for
  return out
end fn clamp_low

# a reverse that writes one place off: the first pass is out of range
fn reversed_off(xs: List[Int]) -> List[Int]
  ensures all j in 0 until length(xs): result[j] == xs[length(xs) - 1 - j]
  let n = length(xs)
  var out = repeat(item: 0, times: n)
  for i in 0 until n
    invariant length(out) == n
    invariant all j in 0 until i: out[n - 1 - j] == xs[j]
    out[n - i] = xs[i]
  end for
  return out
end fn reversed_off

# a running "maximum" that keeps the smaller one
fn running_min(xs: List[Int]) -> List[Int]
  ensures all j in 1 until length(result): result[j - 1] <= result[j]
  var out = xs
  for i in 1 until length(xs)
    invariant length(out) == length(xs)
    invariant all j in 1 until i: out[j - 1] <= out[j]
    if out[i - 1] < out[i]
      out[i] = out[i - 1]
    end if
  end for
  return out
end fn running_min

# `any` where `all` was meant, and the other way round
fn all_even(xs: List[Int]) -> Bool
  ensures result == (all x in xs: x % 2 == 0)
  return any x in xs: x % 2 == 0
end fn all_even

fn index_of(xs: List[Int], w: Int) -> Int
  ensures result != -1 or (any x in xs: x != w)
  for i in 0 until length(xs)
    invariant all j in 0 until i: xs[j] != w
    if xs[i] == w
      return i
    end if
  end for
  return -1
end fn index_of

fn main() uses io
  print(clamp_low(xs: [1], lo: 0))
  print(reversed_off(xs: []))
  print(running_min(xs: [1]))
  print(all_even(xs: [2]))
  print(index_of(xs: [1], w: 1))
end fn main
