#!/bin/bash
# 1つの動きだけ、全部の装備の重ね絵のもとを写す。  bow_layers.sh <動きの名前>
cd /root/b3d
run(){ SIDE=$1 v/bin/python anims.py layer 0 1 $2 $3 > logs/one_$1_$2.log 2>&1; echo "$1 $2" >> logs/one_done.txt; }
export -f run
: > logs/one_done.txt
forms="base def_weapon def_shield $(ls -d hero/_* | sed 's/hero\/_//' | grep -v '^base$\|^def_')"
for s in R L; do for f in $forms; do echo $s $f $1; done; done | xargs -P 4 -L 1 bash -c 'run $0 $1 $2'
