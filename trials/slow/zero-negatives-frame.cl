# A loop clc once couldn't prove in time (found night 11, step 4). Changing a list in place while an `ensures` says the
# other items are kept needs "the items from i on are still xs's" as an invariant. With the four invariants
# and three `ensures` below, each of the three proofs runs into Lean's limit of 200000 heartbeats (about a
# minute each on the box), which is a Lean error, so `clc run` takes two minutes and ends in "internal error:
# leanc failed" where it should say `unproved`. With only the first two `ensures` and the first two invariants
# it proves in seconds (the `zero_negatives` task of trials/prove.py's `items` set).
# Since free time 2026-12-22, each proof gives up after clc's own budget (`cl_within`, SPEC_BUDGET in cl_lean.py).
# Since free time 2026-12-30 it proves, in about 20 s: the time went to `grind` facing a whole pass (all four
# invariants as one goal) before the goal was taken apart; taken apart first, each part closes in a moment.
# Kept as a timing check for loop proofs.
fn zero_negatives(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] >= 0
  ensures all j in 0 until length(xs): xs[j] < 0 or result[j] == xs[j]
  example zero_negatives([3, -1, 0, -7]) == [3, 0, 0, 0]
  var out = xs
  for i in 0 until length(xs)
    invariant length(out) == length(xs)
    invariant all j in 0 until i: out[j] >= 0
    invariant all j in 0 until i: xs[j] < 0 or out[j] == xs[j]
    invariant all j in i until length(xs): out[j] == xs[j]
    if out[i] < 0
      out[i] = 0
    end if
  end for
  return out
end fn zero_negatives

fn main() uses io
  print(zero_negatives([-2, 8, -3]))
end fn main
