// LTL 文本公式解析：支持 !、&、|、U、R、G、F、X 与括号

/// 解析 LTL 文本，语法错误时返回 None。
pub fn parse_ltl(input : String) -> LtlFormula? {
  let tokens = tokenize(input)
  let parser : LtlParser = { tokens: tokens, pos: 0 }
  match parse_or(parser) {
    Some(formula) =>
      if parser.pos == tokens.length() {
        Some(formula)
      } else {
        None
      }
    None => None
  }
}

priv struct LtlParser {
  tokens : Array[String]
  mut pos : Int
}

fn parse_or(parser : LtlParser) -> LtlFormula? {
  let mut left = match parse_and(parser) {
    Some(formula) => formula
    None => return None
  }
  while peek(parser) == "|" {
    let _ = take(parser)
    let right = match parse_and(parser) {
      Some(formula) => formula
      None => return None
    }
    left = LtlFormula::or_(left, right)
  }
  Some(left)
}

fn parse_and(parser : LtlParser) -> LtlFormula? {
  let mut left = match parse_binary(parser) {
    Some(formula) => formula
    None => return None
  }
  while peek(parser) == "&" {
    let _ = take(parser)
    let right = match parse_binary(parser) {
      Some(formula) => formula
      None => return None
    }
    left = LtlFormula::and_(left, right)
  }
  Some(left)
}

fn parse_binary(parser : LtlParser) -> LtlFormula? {
  let left = match parse_unary(parser) {
    Some(formula) => formula
    None => return None
  }
  let token = peek(parser)
  if token == "U" || token == "u" || token == "R" || token == "r" {
    let _ = take(parser)
    let right = match parse_binary(parser) {
      Some(formula) => formula
      None => return None
    }
    if token == "U" || token == "u" {
      Some(LtlFormula::until(left, right))
    } else {
      Some(LtlFormula::release(left, right))
    }
  } else {
    Some(left)
  }
}

fn parse_unary(parser : LtlParser) -> LtlFormula? {
  let token = peek(parser)
  if token == "!" {
    let _ = take(parser)
    match parse_unary(parser) {
      Some(formula) => Some(LtlFormula::not_(formula))
      None => None
    }
  } else if token == "G" || token == "g" {
    let _ = take(parser)
    match parse_unary(parser) {
      Some(formula) => Some(LtlFormula::always(formula))
      None => None
    }
  } else if token == "F" || token == "f" {
    let _ = take(parser)
    match parse_unary(parser) {
      Some(formula) => Some(LtlFormula::eventually(formula))
      None => None
    }
  } else if token == "X" || token == "x" {
    let _ = take(parser)
    match parse_unary(parser) {
      Some(formula) => Some(LtlFormula::next(formula))
      None => None
    }
  } else {
    parse_primary(parser)
  }
}

fn parse_primary(parser : LtlParser) -> LtlFormula? {
  let token = peek(parser)
  if token == "END" {
    return None
  }
  if token == "(" {
    let _ = take(parser)
    let inner = match parse_or(parser) {
      Some(formula) => formula
      None => return None
    }
    if peek(parser) != ")" {
      return None
    }
    let _ = take(parser)
    Some(inner)
  } else if token == "true" || token == "TRUE" {
    let _ = take(parser)
    Some(LtlFormula::true_())
  } else if token == "false" || token == "FALSE" {
    let _ = take(parser)
    Some(LtlFormula::false_())
  } else if is_identifier(token) {
    let _ = take(parser)
    Some(LtlFormula::atomic(token))
  } else {
    None
  }
}

fn peek(parser : LtlParser) -> String {
  if parser.pos < parser.tokens.length() {
    parser.tokens[parser.pos]
  } else {
    "END"
  }
}

fn take(parser : LtlParser) -> String {
  let token = peek(parser)
  if parser.pos < parser.tokens.length() {
    parser.pos += 1
  }
  token
}

fn tokenize(input : String) -> Array[String] {
  let tokens : Array[String] = []
  let mut current = ""
  for ch in input {
    if is_space(ch) {
      if current.length() > 0 {
        tokens.push(current)
        current = ""
      }
    } else if is_operator_char(ch) {
      if current.length() > 0 {
        tokens.push(current)
        current = ""
      }
      tokens.push(ch.to_string())
    } else if is_ident_char(ch) {
      current = current + ch.to_string()
    } else {
      if current.length() > 0 {
        tokens.push(current)
        current = ""
      }
    }
  }
  if current.length() > 0 {
    tokens.push(current)
  }
  tokens
}

fn is_space(ch : Char) -> Bool {
  ch == ' ' || ch == '\n' || ch == '\r' || ch == '\t'
}

fn is_operator_char(ch : Char) -> Bool {
  ch == '!' || ch == '&' || ch == '|' || ch == '(' || ch == ')'
}

fn is_ident_char(ch : Char) -> Bool {
  (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') || (ch >= '0' && ch <= '9') || ch == '_'
}

fn is_identifier(text : String) -> Bool {
  let mut ok = true
  let mut i = 0
  for ch in text {
    if i == 0 {
      if !((ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') || ch == '_') {
        ok = false
      }
    } else if !is_ident_char(ch) {
      ok = false
    }
    i += 1
  }
  ok && i > 0
}
