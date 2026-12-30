# Proof trial 2026-12-30-0143 (control, items set)

| task | the slip | result |
|---|---|---|
| doubled | copies the first item without doubling it | caught: clc found an input that breaks it |
| backwards | copies the list in its own order | caught: clc found an input that breaks it |
| zero_negatives | stops before the last item | caught: clc found an input that breaks it |
| has_item | never looks at the first item | caught: clc found an input that breaks it |
| largest | keeps the smaller of the two | caught: clc found an input that breaks it |

Each task's wrong loop, built with `/root/projects/claude-lang/clc.py`: its `ensures` is false for some input, so it must not come out proved.

## doubled

The slip: it copies the first item without doubling it.

```cl
fn doubled(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] == 2 * xs[j]
  var out: List[Int] = []
  for i in 0 until length(xs)
    invariant length(out) == i
    invariant all j in 0 until i: out[j] == 2 * xs[j]
    if i == 0
      out = append(list: out, item: xs[i])
    else
      out = append(list: out, item: 2 * xs[i])
    end if
  end for
  return out
end fn doubled
```

**caught: clc found an input that breaks it**

Compiler:
```
prog.cl:2:3: warning[unproved]: `ensures length(result) == length(xs)` isn't proved: clc couldn't show that a pass of the `for` on line 5 keeps `invariant all j in 0 until i: out[j] == 2 * xs[j]` true. It's still checked at run time
    2 |   ensures length(result) == length(xs)
      |   ^^^^^^^
prog.cl:3:3: error[ensures-false]: `ensures all j in 0 until length(xs): result[j] == 2 * xs[j]` is false: doubled(xs: [1]) returns [1]
    3 |   ensures all j in 0 until length(xs): result[j] == 2 * xs[j]
      |   ^^^^^^^
  fix: clc found this by calling fn doubled on small inputs. Change the function or the `ensures`, or add a `requires` that rules this call out
1 error(s), 1 warning(s)
```

## backwards

The slip: it copies the list in its own order.

```cl
fn backwards(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] == xs[length(xs) - 1 - j]
  let n = length(xs)
  var out: List[Int] = []
  for i in 0 until n
    invariant length(out) == i
    invariant all j in 0 until i: out[j] == xs[n - 1 - j]
    out = append(list: out, item: xs[i])
  end for
  return out
end fn backwards
```

**caught: clc found an input that breaks it**

Compiler:
```
prog.cl:2:3: warning[unproved]: `ensures length(result) == length(xs)` isn't proved: clc couldn't show that a pass of the `for` on line 6 keeps `invariant all j in 0 until i: out[j] == xs[n - 1 - j]` true. It's still checked at run time
    2 |   ensures length(result) == length(xs)
      |   ^^^^^^^
prog.cl:3:3: error[ensures-false]: `ensures all j in 0 until length(xs): result[j] == xs[length(xs) - 1 - j]` is false: backwards(xs: [0, 1]) returns [0, 1]
    3 |   ensures all j in 0 until length(xs): result[j] == xs[length(xs) - 1 - j]
      |   ^^^^^^^
  fix: clc found this by calling fn backwards on small inputs. Change the function or the `ensures`, or add a `requires` that rules this call out
1 error(s), 1 warning(s)
```

## zero_negatives

The slip: it stops before the last item.

```cl
fn zero_negatives(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] >= 0
  ensures all j in 0 until length(xs): xs[j] < 0 or result[j] == xs[j]
  var out = xs
  for i in 0 until length(xs) - 1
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
```

**caught: clc found an input that breaks it**

Compiler:
```
prog.cl:2:3: warning[unproved]: `ensures length(result) == length(xs)` isn't proved: clc couldn't show that this `ensures` follows from what is true when the `for` on line 6 ends (its 4 `invariant` lines, and that the loop is over). It's still checked at run time
    2 |   ensures length(result) == length(xs)
      |   ^^^^^^^
prog.cl:3:3: error[ensures-false]: `ensures all j in 0 until length(xs): result[j] >= 0` is false: zero_negatives(xs: [-1]) returns [-1]
    3 |   ensures all j in 0 until length(xs): result[j] >= 0
      |   ^^^^^^^
  fix: clc found this by calling fn zero_negatives on small inputs. Change the function or the `ensures`, or add a `requires` that rules this call out
prog.cl:4:3: warning[unproved]: `ensures all j in 0 until length(xs): xs[j] < 0 or result[j] == xs[j]` isn't proved: the proof ran out of time (Lean stops one after 50M heartbeats); simpler or fewer invariants may help. It's still checked at run time
    4 |   ensures all j in 0 until length(xs): xs[j] < 0 or result[j] == xs[j]
      |   ^^^^^^^
1 error(s), 2 warning(s)
```

## has_item

The slip: it never looks at the first item.

```cl
fn has_item(xs: List[Int], want: Int) -> Bool
  ensures result == (any x in xs: x == want)
  for i in 1 until length(xs)
    invariant all j in 1 until i: xs[j] != want
    if xs[i] == want
      return true
    end if
  end for
  return false
end fn has_item
```

**caught: clc found an input that breaks it**

Compiler:
```
prog.cl:2:3: error[ensures-false]: `ensures result == (any x in xs: x == want)` is false: has_item(xs: [0], want: 0) returns false
    2 |   ensures result == (any x in xs: x == want)
      |   ^^^^^^^
  fix: clc found this by calling fn has_item on small inputs. Change the function or the `ensures`, or add a `requires` that rules this call out
1 error(s), 0 warning(s)
```

## largest

The slip: it keeps the smaller of the two.

```cl
fn largest(xs: List[Int]) -> Int
  requires length(xs) > 0
  ensures all x in xs: x <= result
  ensures any x in xs: x == result
  var m = xs[0]
  for i in 1 until length(xs)
    invariant all j in 0 until i: xs[j] <= m
    invariant any j in 0 until i: xs[j] == m
    if xs[i] < m
      m = xs[i]
    end if
  end for
  return m
end fn largest
```

**caught: clc found an input that breaks it**

Compiler:
```
prog.cl:3:3: error[ensures-false]: `ensures all x in xs: x <= result` is false: largest(xs: [0, 1]) returns 0
    3 |   ensures all x in xs: x <= result
      |   ^^^^^^^
  fix: clc found this by calling fn largest on small inputs. Change the function or the `ensures`, or add a `requires` that rules this call out
prog.cl:4:3: warning[unproved]: `ensures any x in xs: x == result` isn't proved: clc couldn't show that a pass of the `for` on line 6 keeps `invariant all j in 0 until i: xs[j] <= m` true. It's still checked at run time
    4 |   ensures any x in xs: x == result
      |   ^^^^^^^
1 error(s), 1 warning(s)
```
