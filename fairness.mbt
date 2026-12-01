// 公平性约束：弱公平与强公平条件

/// 公平性类型。
#derive(Eq)
pub enum FairnessKind {
  WeakFairness
  StrongFairness
}

/// 构造弱公平。
pub fn FairnessKind::weak() -> FairnessKind {
  WeakFairness
}

/// 构造强公平。
pub fn FairnessKind::strong() -> FairnessKind {
  StrongFairness
}

/// 公平性名称。
pub fn FairnessKind::name(self : FairnessKind) -> String {
  match self {
    WeakFairness => "weak"
    StrongFairness => "strong"
  }
}

/// 公平性约束：某动作在条件下必须/最终被启用。
#derive(Eq)
pub struct FairnessConstraint {
  kind : FairnessKind
  action : String
  condition : String
}

/// 创建公平性约束。
pub fn FairnessConstraint::new(kind : FairnessKind, action : String, condition : String) -> FairnessConstraint {
  { kind: kind, action: action, condition: condition }
}

/// 创建弱公平约束：条件持续成立则动作最终执行。
pub fn FairnessConstraint::weak(action : String, condition : String) -> FairnessConstraint {
  FairnessConstraint::new(WeakFairness, action, condition)
}

/// 创建强公平约束：动作无限次被启用则无限次执行。
pub fn FairnessConstraint::strong(action : String, condition : String) -> FairnessConstraint {
  FairnessConstraint::new(StrongFairness, action, condition)
}

/// 约束描述。
pub fn FairnessConstraint::describe(self : FairnessConstraint) -> String {
  self.kind.name() + " fairness: " + self.action + " under " + self.condition
}

/// 公平性约束集合。
pub struct FairnessSet {
  constraints : Array[FairnessConstraint]
}

/// 创建空集合。
pub fn FairnessSet::new() -> FairnessSet {
  { constraints: [] }
}

/// 添加约束。
pub fn FairnessSet::add(self : FairnessSet, constraint : FairnessConstraint) -> Unit {
  self.constraints.push(constraint)
}

/// 约束数量。
pub fn FairnessSet::len(self : FairnessSet) -> Int {
  self.constraints.length()
}

/// 查询某动作的约束。
pub fn FairnessSet::for_action(self : FairnessSet, action : String) -> Array[FairnessConstraint] {
  let result : Array[FairnessConstraint] = []
  for c in self.constraints {
    if c.action == action {
      result.push(c)
    }
  }
  result
}

/// 检查动作是否存在约束。
pub fn FairnessSet::has_action(self : FairnessSet, action : String) -> Bool {
  self.for_action(action).length() > 0
}

/// 格式化所有约束。
pub fn FairnessSet::format_all(self : FairnessSet) -> String {
  let mut out = ""
  for c in self.constraints {
    out = out + c.describe() + "\n"
  }
  out
}
