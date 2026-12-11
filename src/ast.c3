module pratt_parsing::ast;

import std::collections;
import std::math;
import std::core::mem::alloc;

faultdef UNDEFINED_VARIABLE,ASSIGNMENT_LHS_IDENTIFIER;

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

fn void Expression.free(Expression *self,Allocator allocator)
{
  if(!self) return;
  self.lhs.free(allocator);
  self.rhs.free(allocator);
  alloc::free(allocator,self);
}

fn long? Expression.eval(Expression *self,HashMap{String,long} *vars)
{
  if(self.is_leaf)
  {
    if(self.var_name != "")
    {
      if(try v = vars.get(self.var_name)) return v;
      return UNDEFINED_VARIABLE~;
    }
    return self.value;
  }
  
  if(self.operator == "=")
  {
    if(self.lhs.var_name == "") return ASSIGNMENT_LHS_IDENTIFIER~;
    long r = self.rhs.eval(vars)!;
    vars.set(self.lhs.var_name,r);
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
    default:  return 0;
  }
}

