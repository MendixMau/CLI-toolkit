d=$(mktemp -d); a=0; b=0
for i in $(seq 1 3000); do
  for w in 1 2 3 4; do ( mkdir "$d/m$i" 2>/dev/null && echo x >> "$d/mw$i"; ( set -C; : > "$d/c$i" ) 2>/dev/null && echo x >> "$d/cw$i" ) & done; wait
  [ "$(wc -l < "$d/mw$i")" = 1 ] || a=$((a+1)); [ "$(wc -l < "$d/cw$i")" = 1 ] || b=$((b+1))
done
echo "RACE of 3000 rounds: mkdir claimed twice $a, set -C claimed twice $b"
