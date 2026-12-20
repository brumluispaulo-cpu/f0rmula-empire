set -eu
export OPENBLAS_NUM_THREADS=1
for a in 0 25 50; do
  for i in 1 3 5 7; do
    if [ ! -d dados/$a/53000$i ]; then bash batch.sh $a $i; fi
    for j in $i $((i+1)); do test -d dados/$a/53000$j; done
    if [ ! -s logs/pr-$a-$i ]; then
        python3 -B partial.py $a $i >logs/partial-$a-$i.md
        gh pr comment 111 --body-file logs/partial-$a-$i.md >logs/pr-$a-$i
        cat logs/pr-$a-$i
    fi
    if [ "$i" = 1 ] && [ ! -f logs/gate-$a ]; then
        bash batch.sh $a 1 replay
        grep 'BYTE OK' logs/$a-{1,2}replay >logs/gate-$a
        test "$(wc -l <logs/gate-$a)" -eq 2
    fi
  done
done
