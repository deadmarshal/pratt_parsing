module pratt_parsing::scanner;

import std::io;
import std::os;
import std::collections;
import pratt_parsing::token;

struct Scanner
{
  Allocator allocator;
  sz i,j;
  List{Token} tokens;
}

fn void init(Scanner *self,Allocator allocator)
{
  self.allocator = allocator;
  self.tokens.init(allocator);
}

fn void free(Scanner *self)
{
  self.tokens.free();
}

fn void scan(Scanner *self,String source)
{
  self.i = 0;
  self.j = 0;
  while(self.i < source.len)
  {
    char c = source[self.i];
    if (ascii::is_space(c))
    {
      self.i++;
      continue;
    }
    if(ascii::is_digit(c))
    {
      self.j = self.i + 1;
      while(self.j < source.len && ascii::is_digit(source[self.j]))
      {
	self.j++;
      }
      String lexeme = source[self.i..self.j-1];
      self.tokens.push({
	.type = INTEGER,
	.pos = {self.i,self.j},
	.lexeme = lexeme,
      });
      self.i = self.j;
      continue;
    }
    if(ascii::is_alpha(c))
    {
      self.j = self.i+1;
      while (self.j < source.len &&
	     (ascii::is_alpha(source[self.j]) ||
	      ascii::is_digit(source[self.j]) ||
	      source[self.j] == '_'))
      {
	self.j++;
      }
      String lexeme = source[self.i..self.j-1];
      self.tokens.push({
	.type = IDENTIFIER,
	.pos = {self.i,self.i+1},
	.lexeme = lexeme,
      });
      self.i = self.j;
      continue;
    }
    String lexeme = source[self.i..self.i];
    self.tokens.push({
      .type = OPERATOR,
      .pos = {self.i,self.j},
      .lexeme = lexeme,
    });
    self.i++;
  }
}

fn bool more(Scanner *self) => self.tokens.len() > 0;

fn Token peek(Scanner *self)
{
  if(self.tokens.len() == 0) return {.type = EOF};
  return self.tokens[0];
}

fn Token? pop(Scanner *self)
{  
  return self.tokens.pop_first()!;
}

