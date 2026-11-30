// 状态空间探索：BFS / DFS

/// 获取某状态的所有后继状态。
fn successors(system : System, state : String) -> Array[String] {
  let result : Array[String] = []
  for t in system.transitions {
    if t.from == state {
      result.push(t.to)
    }
  }
  result
}

/// BFS 探索：返回从初始状态可达的所有状态。
pub fn reachable(system : System) -> StateSet {
  let visited = StateSet::new()
  let queue : Array[String] = [system.initial]
  let _ = visited.insert(system.initial)
  let mut head = 0
  while head < queue.length() {
    let current = queue[head]
    head += 1
    for next in successors(system, current) {
      if visited.insert(next) {
        queue.push(next)
      }
    }
  }
  visited
}

/// 从起点到目标是否存在路径（BFS）。
pub fn has_path(system : System, start : String, target : String) -> Bool {
  let visited = StateSet::new()
  let queue : Array[String] = [start]
  let _ = visited.insert(start)
  let mut head = 0
  while head < queue.length() {
    let current = queue[head]
    head += 1
    if current == target {
      return true
    }
    for next in successors(system, current) {
      if visited.insert(next) {
        queue.push(next)
      }
    }
  }
  false
}

/// 计算从初始状态到目标的最短路径长度（-1 表示不可达）。
pub fn shortest_distance(system : System, target : String) -> Int {
  let visited = StateSet::new()
  let queue : Array[String] = [system.initial]
  let depth : Map[String, Int] = Map([])
  depth[system.initial] = 0
  let _ = visited.insert(system.initial)
  let mut head = 0
  while head < queue.length() {
    let current = queue[head]
    head += 1
    if current == target {
      return depth[current]
    }
    for next in successors(system, current) {
      if visited.insert(next) {
        depth[next] = depth[current] + 1
        queue.push(next)
      }
    }
  }
  -1
}
