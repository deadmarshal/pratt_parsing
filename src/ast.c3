module pratt_parsing::ast;

import std::collections;
import std::math;
import std::core::mem::alloc;

faultdef UNDEFINED_VARIABLE,ASSIGNMENT_LHS_IDENTIFIER;

enum ExpressionType
{
  INTEGER,
  IDENTIFIER,
  BINARY,
}

struct Expression
{
  ExpressionType type;
  union
  {
    long i;
    String ident;
    struct
    {
      Expression* lhs,rhs;
      String operator;
    }
  }
}

fn Expression* leaf_expression(Allocator allocator,long i)
{
  return alloc::new(allocator,Expression,(Expression){
    .type = INTEGER,
    .i = i,
  });
}

fn Expression *leaf_variable(Allocator allocator,
			     String ident_name)
{
  return alloc::new(allocator,Expression,{
    .type = IDENTIFIER,
    .ident = ident_name,
  });
}

fn Expression *node_expression(Allocator allocator,
			       Expression *lhs,
			       Expression *rhs,
			       String operator)
{
  return alloc::new(allocator,Expression,{
    .type = BINARY,
    .lhs = lhs,
    .rhs = rhs,
    .operator = operator,
  });
}

fn void Expression.free(Expression *self,Allocator allocator)
{
  if(!self) return;
  if(self.type == BINARY)
  {
    self.lhs.free(allocator);
    self.rhs.free(allocator);    
  }
  alloc::free(allocator,self);
}

fn long? Expression.eval(Expression *self,HashMap{String,long} *vars)
{
  switch(self.type)
  {
    case INTEGER: return self.i;
    case IDENTIFIER:
      if(try v = vars.get(self.ident)) return v;
      return UNDEFINED_VARIABLE~;
    case BINARY:
      if(self.operator == "=")
      {
	if(self.lhs.type != IDENTIFIER)
	{
	  return ASSIGNMENT_LHS_IDENTIFIER~;
	}
	long r = self.rhs.eval(vars)!;
	vars.set(self.lhs.ident,r);
	return r;
      }
      long l = self.lhs.eval(vars)!;
      long r = self.rhs.eval(vars)!;
      switch(self.operator)
      {
	case "+": return l + r;
	case "-": return l - r;
	case "*": return l * r;
	case "/": return r == 0 ? 0 : l / r;
	case "^": return (long)math::pow(l,r);
	default: return 0;
      }
  }
}

