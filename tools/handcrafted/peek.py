import sys,json,re
sys.path.insert(0,'/root/w/kz/tools')
t=open('/root/w/kz/godot/data.gd').read()
i=t.index('{',t.index('DATA')); 
print(t[:i][-300:])
import ast
s=t[i:]
s=re.sub(r'\btrue\b','True',s);s=re.sub(r'\bfalse\b','False',s);s=re.sub(r'\bnull\b','None',s)
D=ast.literal_eval(s.strip())
json.dump(D,open('/root/w/k2/data.json','w'))
for k,v in D.items():
    r=repr(v); print(k,type(v).__name__,len(v) if hasattr(v,'__len__') else '', r[:300] if k not in('areas',) else list(v))
