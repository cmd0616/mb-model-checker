// 执行轨迹分析：路径枚举、模拟执行与轨迹统计

/// 路径搜索配置。
pub struct PathConfig {
  max_depth : Int
  max_paths : Int
}

/// 默认路径配置。
pub fn PathConfig::default() -> PathConfig {
  { max_depth: 10, max_paths: 100 }
}

/// 自定义深度限制。
pub fn PathConfig::with_depth(depth : Int) -> PathConfig {
  { max_depth: depth, max_paths: 100 }
}

/// 枚举从 start 出发的所有简单路径（限制深度）。
pub fn enumerate_paths(system : System, start : String, config : PathConfig) -> Array[Array[String]] {
  let results : Array[Array[String]] = []
  let current : Array[String] = [start]
  dfs_paths(system, start, current, config, results)
  results
}

/// DFS 辅助函数。
fn dfs_paths(system : System, current_state : String, path : Array[String], config : PathConfig, results : Array[Array[String]]) -> Unit {
  if results.length() >= config.max_paths {
    return
  }
  if path.length() >= config.max_depth {
    results.push(path)
    return
  }
  let mut extended = false
  for t in system.transitions {
    if t.from == current_state {
      let mut already = false
      for s in path {
        if s == t.to {
          already = true
        }
      }
      if !already {
        let next_path : Array[String] = []
        for s in path {
          next_path.push(s)
        }
        next_path.push(t.to)
        extended = true
        dfs_paths(system, t.to, next_path, config, results)
      }
    }
  }
  if !extended {
    results.push(path)
  }
}

/// 模拟执行：按动作序列走状态转移。
pub fn simulate(system : System, actions : Array[String]) -> String {
  let mut current = system.initial
  for action in actions {
    let mut next = current
    for t in system.transitions {
      if t.from == current && t.label == action {
        next = t.to
      }
    }
    current = next
  }
  current
}

/// 模拟执行并给出最终是否到达目标。
pub fn simulate_reaches(system : System, actions : Array[String], target : String) -> Bool {
  simulate(system, actions) == target
}

/// 获取某状态的所有出边标签。
pub fn outgoing_labels(system : System, state : String) -> Array[String] {
  let result : Array[String] = []
  for t in system.transitions {
    if t.from == state {
      result.push(t.label)
    }
  }
  result
}

/// 获取某状态的所有入边起点。
pub fn incoming_states(system : System, state : String) -> Array[String] {
  let result : Array[String] = []
  for t in system.transitions {
    if t.to == state {
      result.push(t.from)
    }
  }
  result
}

/// 状态是否有出边（是否终止状态）。
pub fn is_terminal(system : System, state : String) -> Bool {
  outgoing_labels(system, state).length() == 0
}

/// 找出所有终止状态。
pub fn terminal_states(system : System) -> Array[String] {
  let result : Array[String] = []
  let seen = StateSet::new()
  for t in system.transitions {
    if is_terminal(system, t.to) && seen.insert(t.to) {
      result.push(t.to)
    }
  }
  result
}

/// 路径长度分布统计。
pub fn path_length_stats(paths : Array[Array[String]]) -> (Int, Int, Int) {
  if paths.length() == 0 {
    return (0, 0, 0)
  }
  let mut min_len = paths[0].length()
  let mut max_len = paths[0].length()
  let mut total = 0
  for p in paths {
    let len = p.length()
    if len < min_len {
      min_len = len
    }
    if len > max_len {
      max_len = len
    }
    total += len
  }
  (min_len, max_len, total / paths.length())
}
