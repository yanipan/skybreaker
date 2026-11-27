#!/bin/zsh
# Before / after sheets for the shop screens (quality pass 27/11, agent "shop").
# Before: docs/quality/baseline/screens/<size>/NN_*.jpg; after: docs/quality/after/shop/<size>/*.jpg
# (made by scenes/tools/quality/QShopView.tscn). Output: docs/quality/after/shop/compare_*.jpg. Needs ImageMagick.
set -e
cd "${0:A:h}/../../.."
B=docs/quality/baseline/screens
A=docs/quality/after/shop
pair() {  # pair <out> <label> <before> <after> ...
	local out=$1; shift
	local tiles=()
	while (( $# >= 3 )); do
		local lab=$1 bef=$2 aft=$3; shift 3
		tiles+=( \( "$bef" -resize x1100 -background "#202020" -gravity north -splice 0x60 -fill white -font /System/Library/Fonts/Helvetica.ttc -pointsize 34 -annotate +0+12 "before $lab" \) )
		tiles+=( \( "$aft" -resize x1100 -background "#202020" -gravity north -splice 0x60 -fill "#5fe08a" -font /System/Library/Fonts/Helvetica.ttc -pointsize 34 -annotate +0+12 "after $lab" \) )
	done
	magick "${tiles[@]}" -background "#101010" +append -quality 85 "$out"
	echo "wrote $out"
}
for s in small tall tablet; do
	pair $A/compare_${s}_1.jpg \
		"top" $B/$s/72_shop_top.jpg $A/$s/02_shop_top_damaged.jpg \
		"bought" $B/$s/73_shop_just_bought.jpg $A/$s/04_shop_just_bought.jpg
	pair $A/compare_${s}_2.jpg \
		"cannot afford" $B/$s/76_shop_cannot_afford.jpg $A/$s/06_shop_cannot_afford.jpg \
		"maxed" $B/$s/77_shop_maxed_items.jpg $A/$s/07_shop_maxed_items.jpg
done
pair $A/compare_tall_3.jpg \
	"beacon" $B/tall/71_starbase_arrival.jpg $A/tall/01_starbase_beacon.jpg \
	"list end" $B/tall/75_shop_scrolled_bottom.jpg $A/tall/05_shop_list_end.jpg
for l in de he ja; do
	pair $A/compare_lang_$l.jpg \
		"top" $B/tall-$l/08_shop_top.jpg $A/tall-$l/02_shop_top_damaged.jpg \
		"scrolled" $B/tall-$l/09_shop_scrolled.jpg $A/tall-$l/05_shop_list_end.jpg
done
