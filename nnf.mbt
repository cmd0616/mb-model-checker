// LTL 公式规范化：NNF 与派生算子展开

/// 把任意 LTL 公式规范化为 NNF，并把 F/G 展开为 U/R。
pub fn normalize(formula : LtlFormula) -> LtlFormula {
  nnf(formula, false)
}

fn nnf(f : LtlFormula, neg : Bool) -> LtlFormula {
  match f.kind {
    Atom =>
      if neg {
        LtlFormula::not_(LtlFormula::atomic(f.atom))
      } else {
        LtlFormula::atomic(f.atom)
      }
    True => if neg { LtlFormula::false_() } else { LtlFormula::true_() }
    False => if neg { LtlFormula::true_() } else { LtlFormula::false_() }
    Not => nnf(f.left_or_true(), !neg)
    And => {
      let lhs = nnf(f.left_or_true(), neg)
      let rhs = nnf(f.right_or_true(), neg)
      if neg { LtlFormula::or_(lhs, rhs) } else { LtlFormula::and_(lhs, rhs) }
    }
    Or => {
      let lhs = nnf(f.left_or_true(), neg)
      let rhs = nnf(f.right_or_true(), neg)
      if neg { LtlFormula::and_(lhs, rhs) } else { LtlFormula::or_(lhs, rhs) }
    }
    Next => LtlFormula::next(nnf(f.left_or_true(), neg))
    Always =>
      if neg {
        LtlFormula::until(LtlFormula::true_(), nnf(f.left_or_true(), true))
      } else {
        LtlFormula::release(LtlFormula::false_(), nnf(f.left_or_true(), false))
      }
    Eventually =>
      if neg {
        LtlFormula::release(LtlFormula::false_(), nnf(f.left_or_true(), true))
      } else {
        LtlFormula::until(LtlFormula::true_(), nnf(f.left_or_true(), false))
      }
    Until => {
      let lhs = nnf(f.left_or_true(), neg)
      let rhs = nnf(f.right_or_true(), neg)
      if neg { LtlFormula::release(lhs, rhs) } else { LtlFormula::until(lhs, rhs) }
    }
    Release => {
      let lhs = nnf(f.left_or_true(), neg)
      let rhs = nnf(f.right_or_true(), neg)
      if neg { LtlFormula::until(lhs, rhs) } else { LtlFormula::release(lhs, rhs) }
    }
  }
}

/// 提取 tableau 需要的基本公式：正负原子、常量、X、U、R。
pub fn to_elementary(formula : LtlFormula) -> Array[LtlFormula] {
  let result : Array[LtlFormula] = []
  let seen = StateSet::new()
  collect_elementary(formula, seen, result)
  result
}

fn collect_elementary(f : LtlFormula, seen : StateSet, result : Array[LtlFormula]) -> Unit {
  match f.kind {
    Atom => {
      let _ = seen.insert(f.key())
      result.push(f)
    }
    True => {
      let _ = seen.insert(f.key())
      result.push(f)
    }
    False => {
      let _ = seen.insert(f.key())
      result.push(f)
    }
    Not => match f.left {
      Some(child) =>
        if child.kind == Atom {
          let _ = seen.insert(f.key())
          result.push(f)
        } else {
          collect_elementary(child, seen, result)
        }
      None => ()
    }
    Next => {
      let _ = seen.insert(f.key())
      result.push(f)
      collect_elementary(f.left_or_true(), seen, result)
    }
    Until => {
      let _ = seen.insert(f.key())
      result.push(f)
      collect_elementary(f.left_or_true(), seen, result)
      collect_elementary(f.right_or_true(), seen, result)
    }
    Release => {
      let _ = seen.insert(f.key())
      result.push(f)
      collect_elementary(f.left_or_true(), seen, result)
      collect_elementary(f.right_or_true(), seen, result)
    }
    And => {
      collect_elementary(f.left_or_true(), seen, result)
      collect_elementary(f.right_or_true(), seen, result)
    }
    Or => {
      collect_elementary(f.left_or_true(), seen, result)
      collect_elementary(f.right_or_true(), seen, result)
    }
    Always => collect_elementary(f.left_or_true(), seen, result)
    Eventually => collect_elementary(f.left_or_true(), seen, result)
  }
}

/// 是否为 tableau 层的原子公式（含否定原子与常量）。
pub fn is_atomic_formula(f : LtlFormula) -> Bool {
  match f.kind {
    Atom => true
    True => true
    False => true
    Not => match f.left {
      Some(child) => child.kind == Atom
      None => false
    }
    _ => false
  }
}

/// 是否为正原子命题。
pub fn is_positive_atom(f : LtlFormula) -> Bool {
  f.kind == Atom
}

/// 是否为否定原子命题。
pub fn is_negative_atom(f : LtlFormula) -> Bool {
  match f.kind {
    Not => match f.left {
      Some(child) => child.kind == Atom
      None => false
    }
    _ => false
  }
}

/// 提取否定原子的命题名。
pub fn negative_atom_name(f : LtlFormula) -> String {
  match f.left {
    Some(child) => child.atom
    None => ""
  }
}
