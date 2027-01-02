#!/bin/bash
# 松明（hand_torch の全部の動き）と、ほかの形の torch・torch_r を写す
cd /root/b3d
run(){ SIDE=$1 v/bin/python anims.py layer $3 $4 $2 $5 > logs/t_$1_$2_$3.log 2>&1; echo "$1 $2 $3" >> logs/torch_done.txt; }
export -f run
: > logs/torch_done.txt
forms="base def_weapon $(ls -d hero/_* | sed 's/hero\/_//' | grep -v '^base$\|^def_\|shield\|hand_torch')"
{ for s in R L; do for p in 0 1 2 3; do echo $s hand_torch $p 4; done; for f in $forms; do echo $s $f 0 1 torch,torch_r; done; done; } | xargs -P 4 -L 1 bash -c 'run $0 $1 $2 $3 $4'
echo ALL >> logs/torch_done.txt
