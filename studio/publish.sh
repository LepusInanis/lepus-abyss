#!/bin/bash
# Assemble comparison sheets from Blender renders. Requires ImageMagick and ffmpeg.
set -eu
cd review
ids=(lepus human draconid deer sentinel)
for id in "${ids[@]}"; do
    montage "${id}"_{front,side,back,face,0,game}.png -tile 3x2 -background '#152235' -geometry +3+3 -quality 94 "$id.jpg"
    montage "${id}"_{0,1,2}.png -tile 3x1 -background '#152235' -geometry +3+3 -quality 92 "${id}_lod.jpg"
done
montage {lepus,human,draconid,deer,sentinel}_0.png {lepus,human,draconid,deer,sentinel}_face.png -tile 5x2 -background '#152235' -geometry 410x410+2+2 -quality 94 lineup.jpg
montage {lepus,human,draconid}_{face,alt}.png -tile 2x3 -background '#152235' -geometry 500x500+2+2 -quality 94 looks.jpg
ffmpeg -v error -y -framerate 12 -i /tmp/reel/lepus%02d.png -framerate 12 -i /tmp/reel/human%02d.png -framerate 12 -i /tmp/reel/draconid%02d.png -framerate 12 -i /tmp/reel/deer%02d.png -framerate 12 -i /tmp/reel/sentinel%02d.png -filter_complex 'hstack=inputs=5,hqdn3d=3:2:3:2' -pix_fmt yuv420p -c:v libx264 -crf 17 -movflags faststart motion.mp4
