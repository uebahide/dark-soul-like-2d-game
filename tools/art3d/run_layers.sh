#!/bin/bash
# 装備の重ね絵のもとを、形ごとに4つ同時で写す（1つの形で約2分）。  ./run_layers.sh <R|L> <形> <形> …
# 例：./run_layers.sh R base def_weapon def_shield iron_helm    （形の名前は knight.py の FORMS）
cd "$(dirname "$0")"; mkdir -p logs; side=$1; shift
for f in "$@"; do
  for p in 0 1 2 3; do SIDE=$side python anims.py layer $p 4 $f > logs/${side}_${f}_$p.log 2>&1 & done
  wait; echo "$(date +%H:%M:%S) $side $f" >> logs/done.txt
done
