module pratt_parsing::token;

import std::io;

struct Position
{
  sz row,col;
}

fn sz? Position.to_format(&self,Formatter *f) @dynamic
{
  sz len = f.printf("(Position){.row = %d,.col = %d}",
		    self.row,
		    self.col)!;
  return len;
}

enum TokenType
{
  EOF,
  INTEGER,
  IDENTIFIER,
  OPERATOR
}

// lexeme's are slices of the original string given to the scanner
// no need to free them.
struct Token
{
  TokenType type;
  Position pos;
  String lexeme;
}

fn sz? Token.to_format(&self,Formatter *f) @dynamic
{
  sz len = f.printf("(Token){.type = %s",self.type)!;
  len += f.print(",.pos = ")!;
  self.pos.to_format(f)!;
  len += f.printf(",.lexeme = %s}",self.lexeme)!;
  return len;
}

