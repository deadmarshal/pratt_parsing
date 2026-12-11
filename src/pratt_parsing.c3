module pratt_parsing;

import std::io;
import pratt_parsing::ast;

fn void? run_line(Parser *parser,
		  scanner::Scanner *scanner,
		  String line)
{
  scanner.tokens.clear();
  scanner::scan(scanner,line);

  Expression* expr = parser::parse(parser,scanner,0.0)!;
  defer expr.free(parser.allocator);
  if(scanner::more(scanner))
  {
    io::eprintfn("Unexpected token: %s",scanner::peek(scanner));
    return;
  }
  io::printfn("%s => %d",
	      line,
	      expr.eval(&parser.vars)!);
}

fn int main(String[] args)
{
  mem::@report_heap_allocs_in_scope()
  {
    scanner::Scanner scanner;
    scanner::init(&scanner,mem);
    defer scanner::free(&scanner);

    parser::Parser parser;
    parser::init(&parser,mem);
    defer parser::free(&parser);

    run_line(&parser,&scanner,"x = 4")!!;
    run_line(&parser,&scanner,"x * 2")!!;
    run_line(&parser,&scanner,"y = x + 1")!!;
    run_line(&parser,&scanner,"x * y")!!;
  };
  return 0;
}

