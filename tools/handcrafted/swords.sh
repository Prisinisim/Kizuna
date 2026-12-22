#!/bin/bash
cd ~/w/k2/gen; export J=1; ls=${@:-$(python3 -c "import swords;print(' '.join(swords.S))")}
echo $ls | tr ' ' '\n' | xargs -P4 -I{} sh -c 'timeout 100 python3 -c "import swords,sys;n=sys.argv[1];M=swords.Model(n);M.ground=False;M.top=0;swords.S[n](M);swords.wide(M);M.save()" {} >/tmp/sw_{}.log 2>&1 || (echo FAIL {}; tail -2 /tmp/sw_{}.log)'
python3 -c "import swords;swords.atlas()"; ../pack.sh $ls; cd ..; ./imp.sh
