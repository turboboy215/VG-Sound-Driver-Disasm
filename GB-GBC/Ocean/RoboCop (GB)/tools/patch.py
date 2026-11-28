# apply "ROM build" patches: patch.py file.asm patchfile ; patchfile blocks separated by lines '====' with '----' between old/new
import sys
s=open(sys.argv[1]).read()
for blk in open(sys.argv[2]).read().split('\n====\n'):
    if not blk.strip(): continue
    old,new=blk.split('\n----\n')
    n=s.count(old)
    if n!=1: sys.exit(f'patch not unique ({n}): {old[:60]!r}')
    s=s.replace(old,new.rstrip('\n'))
open(sys.argv[1],'w').write(s)
