// 模型构建器：链式 API 构造有限状态系统

/// 构建器：累积初始状态与迁移列表。
pub struct ModelBuilder {
  initial_state : String
  mut edges : Array[Transition]
  group_stack : Array[String]
}

/// 创建新构建器。
pub fn ModelBuilder::start(initial : String) -> ModelBuilder {
  { initial_state: initial, edges: [], group_stack: [] }
}

/// 添加一条迁移。
pub fn ModelBuilder::edge(self : ModelBuilder, from : String, label : String, to : String) -> ModelBuilder {
  self.edges.push(Transition::new(from, label, to))
  self
}

/// 添加无标签迁移。
pub fn ModelBuilder::link(self : ModelBuilder, from : String, to : String) -> ModelBuilder {
  self.edge(from, "step", to)
}

/// 添加自环。
pub fn ModelBuilder::self_loop(self : ModelBuilder, state : String, label : String) -> ModelBuilder {
  self.edge(state, label, state)
}

/// 添加双向迁移。
pub fn ModelBuilder::bidirectional(self : ModelBuilder, a : String, b : String, forward : String, backward : String) -> ModelBuilder {
  let _ = self.edge(a, forward, b)
  let _ = self.edge(b, backward, a)
  self
}

/// 从状态出发添加多个后继（相同标签）。
pub fn ModelBuilder::fan_out(self : ModelBuilder, from : String, label : String, targets : Array[String]) -> ModelBuilder {
  for target in targets {
    let _ = self.edge(from, label, target)
  }
  self
}

/// 构建最终系统。
pub fn ModelBuilder::build(self : ModelBuilder) -> System {
  let system = System::new(self.initial_state)
  for edge in self.edges {
    system.add(edge)
  }
  system
}

/// 迁移数量。
pub fn ModelBuilder::edge_count(self : ModelBuilder) -> Int {
  self.edges.length()
}

/// 构建器验证：检查初始状态是否在某条迁移中出现。
pub fn ModelBuilder::validate(self : ModelBuilder) -> Bool {
  if self.edges.length() == 0 {
    return false
  }
  for edge in self.edges {
    if edge.from == self.initial_state {
      return true
    }
  }
  false
}

/// 复制构建器（浅拷贝引用）。
pub fn ModelBuilder::clone_builder(self : ModelBuilder) -> ModelBuilder {
  { initial_state: self.initial_state, edges: self.edges, group_stack: [] }
}

/// 清空构建器。
pub fn ModelBuilder::clear(self : ModelBuilder) -> Unit {
  self.edges = []
}

/// 用字符串数组快速构建线性链。
pub fn build_chain(states : Array[String]) -> System {
  let builder = ModelBuilder::start(states[0])
  let mut i = 0
  while i + 1 < states.length() {
    let _ = builder.link(states[i], states[i + 1])
    i += 1
  }
  builder.build()
}

/// 用字符串数组快速构建星形结构。
pub fn build_star(center : String, leaves : Array[String]) -> System {
  let builder = ModelBuilder::start(center)
  let _ = builder.fan_out(center, "go", leaves)
  for leaf in leaves {
    let _ = builder.link(leaf, center)
  }
  builder.build()
}
