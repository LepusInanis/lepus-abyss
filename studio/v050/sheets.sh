#!/bin/bash
set -eu
mkdir -p review
actors=(lepus_m lepus_f human_m human_f draconid_m draconid_f)
function sheet() {
    local file=$1 cols=$2 size=$3
    shift 3
    montage "$@" -tile "${cols}x" -geometry "${size}x${size}+2+2" -background '#182330' -quality 94 "review/$file.jpg"
}
sheet company 3 520 plates/{lepus_m,lepus_f,human_m,human_f,draconid_m,draconid_f}.png
sheet portrait 3 402 plates/{lepus_m,lepus_f,human_m,human_f,draconid_m,draconid_f}_head.png
sheet backs 3 408 plates/{lepus_m,lepus_f,human_m,human_f,draconid_m,draconid_f}_rear.png
sheet hunt 3 452 plates/{wolf,fox,boar,rabbit}{,_face,_pose}.png
sheet stags 5 408 plates/deer{,_albino,_old,_magic,_elite}.png plates/deer{,_albino,_old,_magic,_elite}_pose.png
sheet abyss 5 444 plates/{sentinel,elder,ooze,borer,revenant}.png plates/{sentinel,elder,ooze,borer,revenant}_face.png
sheet action 3 480 plates/action_{lepus_m,human_f,draconid_m,lepus_f,human_m,draconid_f}.png
for i in 0 3 6 9;do
    ffmpeg -y -v error -framerate 12 -i "/tmp/c03-film/p${i}_%02d.png" -framerate 12 -i "/tmp/c03-film/p$((i+1))_%02d.png" -framerate 12 -i "/tmp/c03-film/p$((i+2))_%02d.png" -filter_complex 'hstack=inputs=3,hqdn3d=4:3:4:3' -c:v libx264 -crf 16 -pix_fmt yuv420p "/tmp/c03-film/row$i.mp4"
    echo "file row$i.mp4"
done > /tmp/c03-film/list.txt
ffmpeg -y -v error -f concat -safe 0 -i /tmp/c03-film/list.txt -c copy -movflags faststart review/motion.mp4
sheet moods 5 344 plates/style_{lepus,human,draconid}*.png
sheet lod 4 368 plates/lod_{lepus_m,human_f,draconid_m}*.png
sheet lod_wild 3 368 plates/lod_{wolf,revenant}*.png
