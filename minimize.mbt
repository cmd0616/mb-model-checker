// 反例最小化：简化路径、删除冗余环、压缩重复状态

/// 路径分析结果。
#derive(Eq)
pub struct PathInfo {
  length : Int
  has_loop : Bool
  unique_states : Int
}

/// 分析路径：长度、是否有环、唯一状态数。
pub fn analyze_path(path : Array[String]) -> PathInfo {
  let seen = StateSet::new()
  let mut has_loop = false
  for state in path {
    if !seen.insert(state) {
      has_loop = true
    }
  }
  { length: path.length(), has_loop: has_loop, unique_states: seen.len() }
}

/// 删除路径中的连续重复状态。
pub fn dedupe_adjacent(path : Array[String]) -> Array[String] {
  let result : Array[String] = []
  for state in path {
    let n = result.length()
    if n == 0 || result[n - 1] != state {
      result.push(state)
    }
  }
  result
}

/// 去掉路径中的环：保留每个状态首次出现，然后接上目标。
pub fn remove_loops(path : Array[String]) -> Array[String] {
  if path.length() == 0 {
    return []
  }
  let result : Array[String] = []
  let seen = StateSet::new()
  let mut i = 0
  while i < path.length() {
    let state = path[i]
    let is_last = i == path.length() - 1
    if is_last || seen.insert(state) {
      result.push(state)
    }
    i += 1
  }
  result
}

/// 路径是否是简单路径（无重复状态）。
pub fn is_simple(path : Array[String]) -> Bool {
  !analyze_path(path).has_loop
}

/// 路径的前 n 个状态。
pub fn take_prefix(path : Array[String], n : Int) -> Array[String] {
  let result : Array[String] = []
  let mut i = 0
  while i < n && i < path.length() {
    result.push(path[i])
    i += 1
  }
  result
}

/// 路径的后 n 个状态。
pub fn take_suffix(path : Array[String], n : Int) -> Array[String] {
  let result : Array[String] = []
  let start = path.length() - n
  let mut i = start
  if i < 0 {
    i = 0
  }
  while i < path.length() {
    result.push(path[i])
    i += 1
  }
  result
}

/// 拼接两条路径（去掉连接处的重复状态）。
pub fn concat_path(a : Array[String], b : Array[String]) -> Array[String] {
  let result : Array[String] = []
  for s in a {
    result.push(s)
  }
  for s in b {
    if result.length() == 0 || result[result.length() - 1] != s {
      result.push(s)
    }
  }
  result
}

/// 路径中包含某状态。
pub fn path_contains(path : Array[String], state : String) -> Bool {
  let mut found = false
  for s in path {
    if s == state {
      found = true
    }
  }
  found
}

/// 路径中某状态出现的次数。
pub fn count_occurrences(path : Array[String], state : String) -> Int {
  let mut count = 0
  for s in path {
    if s == state {
      count += 1
    }
  }
  count
}
