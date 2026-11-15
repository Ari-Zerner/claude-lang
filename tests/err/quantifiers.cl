# expect: quant-parens quant-parens quant-parens quant-part quant-part quant-part quant-unused syntax syntax syntax syntax syntax syntax syntax syntax syntax syntax range-to not-a-list not-bool duplicate-name quant-effect unknown-fn unknown-name
# `all` and `any` (D35): what the front end turns away, between lines it must accept.
# fix-mentions: `(all j in 0 until n: xs[j] > 0)`
# fix-mentions: `(all j in 0 until n: xs[j] >= lo) and length(xs) == n`
# fix-mentions: `(any x in xs: x == 3) or n == 0`
# fix-mentions: is `n` meant to be `j`?
# fix-mentions: `all x in xs: x > 0`
# fix-mentions: `any i in 0 until n: xs[i] == 3`
# fix-mentions: `all j in 0 through n: ...`
# fix-mentions: `any x in xs: x == wanted`
# fix-mentions: `all y in xs: y != x`
fn accepted(xs: List[Int], g: List[List[Int]], n: Int, lo: Int) -> Bool
  requires all x in xs: x >= lo
  ensures result or (any x in xs: x == lo)
  let a = all j in 0 until n: xs[j] > 0
  let b = n > 0 and (all j in 0 through n - 1: xs[j] > 0)
  let c = not (any x in xs: x == 3)
  let d = all row in g: all v in row: v >= lo
  let e = all j in 0 until n: xs[j] > 0 or n > 5
  let f = any j in 0 until n: xs[j] > 0 and n > 5
  let h = (all x in xs: x > 0) == (any x in xs: x <= 0)
  if any x in xs: x == lo
    return a and b and c
  end if
  for i in 0 until length(xs)
    invariant all j in 0 until i: xs[j] != lo
    if xs[i] == lo
      return false
    end if
  end for
  return d and e and f and h
end fn accepted

fn turned_away(xs: List[Int], n: Int, lo: Int, wanted: Int) -> Bool
  # as an operand, a call's argument or a list's item, it goes in parentheses
  let a = n > 0 and all j in 0 until n: xs[j] > 0
  let b = not any x in xs: x == 3
  let c = [all x in xs: x > 0]
  # a part that doesn't mention the variable isn't a second fact: it is inside the condition
  let d = all j in 0 until n: xs[j] >= lo and length(xs) == n
  let e = any x in xs: x == 3 or n == 0
  let f = all j in 0 until n: (xs[j] > 0 and n > 0)
  # the wrong name
  let g = all j in 0 until n: xs[n] > 0
  # other languages' spellings
  let h = all(x > 0 for x in xs)
  let i = any(xs[i] == 3 for i in range(n))
  let k = all(xs)
  let m = forall j in 0 until n: xs[j] > 0
  let o = exists j: xs[j] > 0
  let p = all j in range(n): xs[j] > 0
  if wanted in xs
    return true
  end if
  for x in xs
    if x not in xs
      return false
    end if
  end for
  # the header is a `for` header, without `reversed`
  let q = all j in 0 to n: xs[j] > 0
  let r = all x in xs reversed: x > 0
  let s = all x in xs
  let t = all x in n: x > 0
  # the variable is a new name, known only in the condition
  let u = all n in xs: n > 0
  let v = (all j in 0 until n: xs[j] > 0) and j < n
  # the condition is a Bool and does no io
  let w = all x in xs: x
  let y = all x in xs: shown(x: x)
  let all = 3
  return a
end fn turned_away

fn shown(x: Int) -> Bool uses io
  print(x)
  return true
end fn shown

fn main() uses io
  print(accepted(xs: [1], g: [[1]], n: 1, lo: 0))
  print(turned_away(xs: [1], n: 1, lo: 0, wanted: 1))
end fn main
