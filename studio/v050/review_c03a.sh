#!/bin/bash
# Compare two directories captured from the game creator at 1440x810.
set -euo pipefail
old=${1:?before directory}
new=${2:?after directory}
out=review/c03a
mkdir -p "$out"
scratch=$(mktemp -d)
font=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
bg='#1a1720'
label() {
    convert -background "$bg" -font "$font" -pointsize "$1" -fill "$2" -gravity center -size "$3" "label:$4" miff:-
}
for angle in -22 65 165; do
    case "$angle" in
        -22) view=front; caption='Три четверти';;
        65) view=side; caption='Профиль';;
        165) view=back; caption='Со спины';;
    esac
    {
        label 27 '#eedabb' 1596x64 "LEPUS  /  ABYSS      •      C03A      /      $caption"
        for body in m f; do
            for race in lepus human draconid; do
                case "$race" in lepus) name='Lepus';; human) name='Человек';; draconid) name='Драконид';; esac
                {
                    label 20 '#e2dce6' 532x46 "$name"
                    convert "$old/${race}_${body}_$angle.png" "$new/${race}_${body}_$angle.png" -crop 264x512+194+0 +repage +append -bordercolor '#282431' -border 2x0 miff:-
                    { label 18 '#b4a5ba' 266x40 'До'; label 18 '#a4d6b3' 266x40 'После'; } | convert miff:- +append miff:-
                } | convert miff:- -append "$scratch/$race.png"
            done
            convert "$scratch"/{lepus,human,draconid}.png +append miff:-
        done
    } | convert miff:- -append -quality 94 "$out/$view.jpg"
done
{
    label 26 '#eedabb' 1360x72 'C03A     /     Причёски'
    for race in lepus human; do
        if [[ $race == lepus ]]; then
            names=('Без чёлки' 'Высокая чёлка' 'Чёлка назад' 'Короткая чёлка')
        else
            names=('Обычные' 'Объёмные' 'Зачёс назад' 'Без волос на голове')
        fi
        convert "$new/${race}_hair_"{0,1,2,3}.png -crop 340x440+156+60 +repage +append miff:-
        for title in "${names[@]}"; do label 18 '#e2dce6' 340x56 "$title"; done | convert miff:- +append miff:-
    done
    label 26 '#eedabb' 1360x72 'Одежда     /     Туника, брюки, обувь и отделка'
    convert "$new/outfit_"{0,1,2,3}.png -crop 340x512+156+0 +repage +append miff:-
    for title in Путник Лесничий Ремесленник Мистик; do label 18 '#e2dce6' 340x56 "$title"; done | convert miff:- +append miff:-
} | convert miff:- -append -quality 94 "$out/options.jpg"
convert "$new/outfit_3.png.ui.png" -quality 95 "$out/creator.jpg"
