module pratt_parsing;

// Source:
// https://blog.hieunt.me/blog/pratt-parsing
import std::io;
import std::os;
import std::math;
import std::core::mem::alloc;
import std::collections;

// Scanner:
struct Scanner
{
  Allocator allocator;
  List{String} tokens;
}

fn void scanner_init(Scanner *self,Allocator allocator)
{
  self.allocator = allocator;
  self.tokens.init(allocator);
}

fn void scanner_free(Scanner *self)
{
  self.tokens.free();
}

fn void scanner_scan(Scanner *self,String source)
{
  sz i;
  while(i < source.len)
  {
    char c = source[i];
    if (c == ' ')
    {
      i++;
      continue;
    }
    if(ascii::is_digit(c))
    {
      sz j = i+1;
      while(j < source.len && ascii::is_digit(source[j])) j++;
      self.tokens.push(source[i..j-1]);
      i = j;
      continue;
    }
    if(ascii::is_alpha(c))
    {
      sz j = i+1;
      while (j < source.len &&
	     (ascii::is_alpha(source[j]) ||
	      ascii::is_digit(source[j]) ||
	      source[j] == '_'))
      {
	j++;
      }
      self.tokens.push(source[i..j-1]);
      i = j;
      continue;
    }
    self.tokens.push(source[i..i]);
    i++;
  }
}

fn bool scanner_more(Scanner *self) => self.tokens.len() > 0;

fn String scanner_peek(Scanner *self)
{
  if(self.tokens.len() == 0) return "";
  return self.tokens[0];
}

fn String scanner_pop(Scanner *self)
{
  if(self.tokens.len() == 0)
  {
    io::eprintn("Scanner: Popped too many tokens!");
    os::exit(1);
  }
  return self.tokens.pop_first()!!;
}

// Parser:
struct Expression
{
  long value;
  String var_name;
  Expression* lhs,rhs;
  bool is_leaf;
  String operator;
}

fn Expression* leaf_expression(Allocator allocator,long v)
{
  return alloc::new(allocator,Expression,(Expression){
    .value = v,
    .is_leaf = true
  });
}

fn Expression *leaf_variable(Allocator allocator,
			     String name)
{
  return alloc::new(allocator,Expression,{
    .var_name = name,
    .is_leaf = true,
  });
}

fn Expression *node_expression(Allocator allocator,
			       Expression *lhs,
			       Expression *rhs,
			       String operator)
{
  return alloc::new(allocator,Expression,{
    .lhs = lhs,
    .rhs = rhs,
    .is_leaf = false,
    .operator = operator,
  });
}

fn void expression_free(Allocator allocator,Expression *self)
{
  if(!self) return;
  expression_free(allocator,self.lhs);
  expression_free(allocator,self.rhs);
  alloc::free(allocator,self);
}

fn long expression_eval(Expression *self,HashMap{String,long} *vars)
{
  if(self.is_leaf)
  {
    if(self.var_name != "")
    {
      if(try v = vars.get(self.var_name)) return v;
      io::eprintfn("Undefined variable: %s",self.var_name);
      os::exit(1);
    }
    return self.value;
  }
  
  if(self.operator == "=")
  {
    if(self.lhs.var_name == "")
    {
      io::eprintn("assignment lhs must be an identifier!");
      os::exit(1);
    }
    long r = expression_eval(self.rhs,vars);
    vars.set(self.lhs.var_name,r);
    return r;
  }
  
  long l = expression_eval(self.lhs,vars);
  long r = expression_eval(self.rhs,vars);
  switch(self.operator)
  {
    case "+": return l + r;
    case "-": return l - r;
    case "*": return l * r;
    case "/": return r == 0 ? 0 : l / r;
    case "^": return (long)math::pow(l,r);
    default:  return 0;
  }
}

fn Pair{float,float} get_binding_power(String operator)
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

struct Parser
{
  Allocator allocator;
  HashMap{String,long} vars;
}

fn void parser_init(Parser *self,Allocator allocator)
{
  self.allocator = allocator;
  self.vars.init(allocator);
}

fn void parser_free(Parser *self)
{
  self.vars.free();
}

fn Expression *parse(Parser *self,Scanner *scanner,float min_bp)
{
  Expression *lhs;
  String token = scanner_peek(scanner);

  if(token.len > 0 && token == "(")
  {
    scanner_pop(scanner);
    lhs = parse(self,scanner,0.0);
    if(scanner_pop(scanner) != ")")
    {
      io::eprintn("Expected ')'");
      os::exit(1);
    }
  }
  else if(token == "-")
  {
    scanner_pop(scanner);
    lhs = node_expression(self.allocator,
			  leaf_expression(self.allocator,0),
			  parse(self,scanner,99.9),
			  "-");
  }
  else if(token.len > 0 && ascii::is_alpha(token[0]))
  {
    lhs = leaf_variable(self.allocator,scanner_pop(scanner));
  }
  else
  {
    int value = scanner_pop(scanner).to_int()!!;
    lhs = leaf_expression(self.allocator,value);
  }
  
  while(scanner_more(scanner))
  {
    String operator = scanner_peek(scanner);
    Pair{float,float} bp = get_binding_power(operator);
    if(bp.first == 0.0 || bp.first < min_bp) break;

    scanner_pop(scanner);
    Expression *rhs = parse(self,scanner,bp.second);
    lhs = node_expression(self.allocator,lhs,rhs,operator);
  }
  return lhs;
}

fn void run_line(Parser *parser,Scanner *scanner,String line)
{
  scanner.tokens.clear();
  scanner_scan(scanner,line);

  Expression* expr = parse(parser,scanner,0.0);
  defer expression_free(parser.allocator,expr);
  if(scanner_more(scanner))
  {
    io::eprintfn("Unexpected token: %s",scanner_peek(scanner));
    return;
  }
  io::printfn("%s => %d",line,expression_eval(expr,&parser.vars));
}

fn int main(String[] args)
{
  mem::@report_heap_allocs_in_scope()
  {
    Scanner scanner;
    scanner_init(&scanner,mem);
    defer scanner_free(&scanner);

    Parser parser;
    parser_init(&parser,mem);
    defer parser_free(&parser);

    run_line(&parser,&scanner,"x = 4");
    run_line(&parser,&scanner,"x * 2");
    run_line(&parser,&scanner,"y = x + 1");
    run_line(&parser,&scanner,"x * y");
  };
  return 0;
}

