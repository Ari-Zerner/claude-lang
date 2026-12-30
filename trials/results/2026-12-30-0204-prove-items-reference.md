# Proof trial 2026-12-30-0204 (reference, items set)

| task | result |
|---|---|
| doubled | proved, first try |
| backwards | proved, first try |
| zero_negatives | proved, first try |
| has_item | proved, first try |
| largest | proved, first try |

## doubled

Task: Return a new list with every item of `xs` doubled.

```cl
fn doubled(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] == 2 * xs[j]
  example doubled([1, 2, 3]) == [2, 4, 6]
```

### attempt 1: proved

```cl
fn doubled(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] == 2 * xs[j]
  example doubled([1, 2, 3]) == [2, 4, 6]
  var out: List[Int] = []
  for i in 0 until length(xs)
    invariant length(out) == i
    invariant all j in 0 until i: out[j] == 2 * xs[j]
    out = append(list: out, item: 2 * xs[i])
  end for
  return out
end fn doubled
```

## backwards

Task: Return the items of `xs` in the opposite order.

```cl
fn backwards(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] == xs[length(xs) - 1 - j]
  example backwards([1, 2, 3]) == [3, 2, 1]
```

### attempt 1: proved

```cl
fn backwards(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] == xs[length(xs) - 1 - j]
  example backwards([1, 2, 3]) == [3, 2, 1]
  let n = length(xs)
  var out: List[Int] = []
  for i in 0 until n
    invariant length(out) == i
    invariant all j in 0 until i: out[j] == xs[n - 1 - j]
    out = append(list: out, item: xs[n - 1 - i])
  end for
  return out
end fn backwards
```

## zero_negatives

Task: Replace every negative item with 0 and keep the others. Work on a copy of the list in place (`var out = xs`, then assign to `out[i]`): don't build a new list.

```cl
fn zero_negatives(xs: List[Int]) -> List[Int]
  ensures length(result) == length(xs)
  ensures all j in 0 until length(xs): result[j] >= 0
  ensures all j in 0 until length(xs): xs[j] < 0 or result[j] == xs[j]
  example zero_negatives([3, -1, 0, -7]) == [3, 0, 0, 0]
```

### attempt 1: proved

```cl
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
```

## has_item

Task: Say whether `want` is one of the items.

```cl
fn has_item(xs: List[Int], want: Int) -> Bool
  ensures result == (any x in xs: x == want)
  example has_item(xs: [4, 5, 6], want: 5)
  example not has_item(xs: [4, 5, 6], want: 7)
```

### attempt 1: proved

```cl
fn has_item(xs: List[Int], want: Int) -> Bool
  ensures result == (any x in xs: x == want)
  example has_item(xs: [4, 5, 6], want: 5)
  example not has_item(xs: [4, 5, 6], want: 7)
  for i in 0 until length(xs)
    invariant all j in 0 until i: xs[j] != want
    if xs[i] == want
      return true
    end if
  end for
  return false
end fn has_item
```

## largest

Task: Return the largest item of a list that isn't empty.

```cl
fn largest(xs: List[Int]) -> Int
  requires length(xs) > 0
  ensures all x in xs: x <= result
  ensures any x in xs: x == result
  example largest([3, 9, 2]) == 9
```

### attempt 1: proved

```cl
fn largest(xs: List[Int]) -> Int
  requires length(xs) > 0
  ensures all x in xs: x <= result
  ensures any x in xs: x == result
  example largest([3, 9, 2]) == 9
  var m = xs[0]
  for i in 1 until length(xs)
    invariant all j in 0 until i: xs[j] <= m
    invariant any j in 0 until i: xs[j] == m
    if xs[i] > m
      m = xs[i]
    end if
  end for
  return m
end fn largest
```
