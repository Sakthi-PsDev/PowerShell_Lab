#Getting attributes and function of a module
#This script gets the attributes and methods(functions of 'os')
import os, inspect

print(f"{'Name':30} {'MemberType':15} {'Definition'}")
print("-" * 70)

for name, obj in inspect.getmembers(os):
    if inspect.isbuiltin(obj) or inspect.isfunction(obj):
        member_type = "Function"
        try:
           sig = str(inspect.signature(obj))
        except (ValueError, TypeError):
            sig = "()"
        definition = f"{name}{sig}" 
    else:
        member_type = "Attribute"
        #definition = repr(obj)
    print(f"{name:30} {member_type:15}")  
