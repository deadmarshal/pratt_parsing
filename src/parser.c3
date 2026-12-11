module pratt_parsing::parser;

import std::collections;
import pratt_parsing::scanner;
import pratt_parsing::ast;

faultdef EXPECTED_CLOSE_PAREN;

struct Parser
{
  Allocator allocator;
  HashMap{String,long} vars;
}

fn void init(Parser *self,Allocator allocator)
{
  self.allocator = allocator;
  self.vars.init(allocator);
}

fn void free(Parser *self)
{
  self.vars.free();
}

fn ast::Expression*? parse(Parser *self,
			   scanner::Scanner *scanner,
			   float min_bp)
{
  Expression *lhs;
  String token = scanner::peek(scanner).lexeme;

  if(token.len > 0 && token == "(")
  {
    scanner::pop(scanner)!;
    lhs = parse(self,scanner,0.0)!;
    if(scanner::pop(scanner)!.lexeme != ")")
    {
      return EXPECTED_CLOSE_PAREN~;
    }
  }
  else if(token == "-")
  {
    scanner::pop(scanner)!;
    lhs = ast::node_expression(self.allocator,
			       ast::leaf_expression(self.allocator,0),
			       parser::parse(self,scanner,99.9)!,
			       "-");
  }
  else if(token.len > 0 && ascii::is_alpha(token[0]))
  {
    lhs = ast::leaf_variable(self.allocator,
			     scanner::pop(scanner)!.lexeme);
  }
  else
  {
    int value = scanner::pop(scanner)!.lexeme.to_int()!;
    lhs = ast::leaf_expression(self.allocator,value);
  }
  
  while(scanner::more(scanner))
  {
    String operator = scanner::peek(scanner).lexeme;
    Pair{float,float} bp = get_binding_power(operator);
    if(bp.first == 0.0 || bp.first < min_bp) break;

    scanner::pop(scanner)!;
    ast::Expression *rhs = parser::parse(self,scanner,bp.second)!;
    lhs = ast::node_expression(self.allocator,lhs,rhs,operator);
  }
  return lhs;
}

fn Pair{float,float} get_binding_power(String operator) @local
{
  switch(operator)
  {
    case "=":
      return {0.1,0.0};
    case "+":
    case "-":
      return {1.0,1.1};
    case "*":
    case "/":
      return {2.0,2.1};
    case "^":
      return {3.1,3.0};
    default:
      return {0.0,0.0};
  }
}

