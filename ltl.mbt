// LTL 属性公式：有限状态系统上的线性时序逻辑

/// LTL 公式种类。
#derive(Eq)
pub enum LtlKind {
  Atom
  Not
  And
  Or
  Always
  Eventually
  Next
  Until
}

/// 构造 Atom。
pub fn LtlKind::atom() -> LtlKind { Atom }

/// 构造 Not。
pub fn LtlKind::not_() -> LtlKind { Not }

/// 构造 And。
pub fn LtlKind::and_() -> LtlKind { And }

/// 构造 Or。
pub fn LtlKind::or_() -> LtlKind { Or }

/// 构造 Always。
pub fn LtlKind::always() -> LtlKind { Always }

/// 构造 Eventually。
pub fn LtlKind::eventually() -> LtlKind { Eventually }

/// 构造 Next。
pub fn LtlKind::next() -> LtlKind { Next }

/// 构造 Until。
pub fn LtlKind::until() -> LtlKind { Until }

/// 种类名称。
pub fn LtlKind::name(self : LtlKind) -> String {
  match self {
    Atom => "atom"
    Not => "not"
    And => "and"
    Or => "or"
    Always => "always"
    Eventually => "eventually"
    Next => "next"
    Until => "until"
  }
}

/// LTL 公式节点。
pub struct LtlFormula {
  kind : LtlKind
  atom : String
  left : LtlFormula?
  right : LtlFormula?
}

/// 构造原子命题。
pub fn LtlFormula::atomic(name : String) -> LtlFormula {
  { kind: Atom, atom: name, left: None, right: None }
}

/// 构造一元公式。
pub fn LtlFormula::unary(kind : LtlKind, child : LtlFormula) -> LtlFormula {
  { kind: kind, atom: "", left: Some(child), right: None }
}

/// 构造二元公式。
pub fn LtlFormula::binary(kind : LtlKind, lhs : LtlFormula, rhs : LtlFormula) -> LtlFormula {
  { kind: kind, atom: "", left: Some(lhs), right: Some(rhs) }
}

/// 否定。
pub fn LtlFormula::not_(child : LtlFormula) -> LtlFormula {
  LtlFormula::unary(Not, child)
}

/// 合取。
pub fn LtlFormula::and_(lhs : LtlFormula, rhs : LtlFormula) -> LtlFormula {
  LtlFormula::binary(And, lhs, rhs)
}

/// 析取。
pub fn LtlFormula::or_(lhs : LtlFormula, rhs : LtlFormula) -> LtlFormula {
  LtlFormula::binary(Or, lhs, rhs)
}

/// 恒然（always）：所有状态都满足。
pub fn LtlFormula::always(child : LtlFormula) -> LtlFormula {
  LtlFormula::unary(Always, child)
}

/// 最终（eventually）：某个状态满足。
pub fn LtlFormula::eventually(child : LtlFormula) -> LtlFormula {
  LtlFormula::unary(Eventually, child)
}

/// 下一状态（next）。
pub fn LtlFormula::next(child : LtlFormula) -> LtlFormula {
  LtlFormula::unary(Next, child)
}

/// 直到（until）。
pub fn LtlFormula::until(lhs : LtlFormula, rhs : LtlFormula) -> LtlFormula {
  LtlFormula::binary(Until, lhs, rhs)
}

/// 公式的字符串表示。
pub fn LtlFormula::to_text(self : LtlFormula) -> String {
  match self.kind {
    Atom => self.atom
    Not => "!" + child_text(self.left)
    Always => "G " + child_text(self.left)
    Eventually => "F " + child_text(self.left)
    Next => "X " + child_text(self.left)
    And => child_text(self.left) + " & " + child_text(self.right)
    Or => child_text(self.left) + " | " + child_text(self.right)
    Until => child_text(self.left) + " U " + child_text(self.right)
  }
}

fn child_text(child : LtlFormula?) -> String {
  match child {
    Some(f) => f.to_text()
    None => "?"
  }
}

/// 公式的节点数。
pub fn LtlFormula::size(self : LtlFormula) -> Int {
  let left_size = match self.left {
    Some(f) => f.size()
    None => 0
  }
  let right_size = match self.right {
    Some(f) => f.size()
    None => 0
  }
  1 + left_size + right_size
}

/// 提取公式中的所有原子命题。
pub fn LtlFormula::atoms(self : LtlFormula) -> Array[String] {
  let result : Array[String] = []
  collect_atoms(self, result)
  result
}

fn collect_atoms(f : LtlFormula, result : Array[String]) -> Unit {
  if f.kind == Atom {
    result.push(f.atom)
  }
  match f.left {
    Some(child) => collect_atoms(child, result)
    None => ()
  }
  match f.right {
    Some(child) => collect_atoms(child, result)
    None => ()
  }
}

/// 在状态集合上验证原子命题：状态名等于命题名则成立。
pub fn eval_atom(state : String, atom : String) -> Bool {
  state == atom
}
