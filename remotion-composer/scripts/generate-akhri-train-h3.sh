#!/usr/bin/env bash
set -euo pipefail

: "${MINIMAX_API_KEY:?MINIMAX_API_KEY secret is required}"
API_BASE="https://api.minimax.io"
OUT_DIR="out/h3-scenes"
mkdir -p "$OUT_DIR"
rm -f "$OUT_DIR"/scene-*.mp4 "$OUT_DIR"/concat.txt

prompts=(
  "Cinematic photorealistic Indian railway thriller, rainy midnight, an almost empty old passenger train moving through a small Indian city, viewed from inside the carriage, wet window reflections, moody practical lighting, slow camera movement, realistic film cinematography, no text, no subtitles, 16:9."
  "Inside the same old Indian train carriage at night, a young Indian man named Aarav sits alone by the rain-streaked window, an elderly mysterious Indian man quietly enters and sits opposite him, tense subtle expressions, cinematic closeups, photorealistic, consistent characters, no text, no subtitles, 16:9."
  "The elderly Indian stranger holds up a worn vintage railway ticket dated 14 August 1976, then reveals an old faded photograph of a small boy who looks exactly like the young man Aarav, dramatic closeup of hands and photograph, eerie warm train lighting, photorealistic supernatural mystery, no readable text, no subtitles, 16:9."
  "The train stops at a deserted rainy station at night, Aarav turns back toward the opposite seat and finds the elderly stranger has vanished, only the old photograph remains on the empty seat, slow cinematic push in, haunting atmospheric ending, photorealistic Indian railway thriller, no text, no subtitles, 16:9."
)

for i in "${!prompts[@]}"; do
  n=$((i + 1))
  echo "Submitting MiniMax H3 scene $n/4"
  payload=$(jq -n --arg prompt "${prompts[$i]}" '{
    model:"MiniMax-H3",
    content:[{type:"text",text:$prompt}],
    resolution:"768P",
    duration:12,
    ratio:"16:9",
    generate_audio:false
  }')
  response=$(curl --fail --silent --show-error --retry 2 \
    -X POST "$API_BASE/v2/video_generation" \
    -H "Authorization: Bearer $MINIMAX_API_KEY" \
    -H "Content-Type: application/json" \
    -d "$payload")
  task_id=$(printf '%s' "$response" | jq -er '.task_id')
  echo "H3 task accepted: $task_id"

  status="queued"
  video_url=""
  for attempt in $(seq 1 80); do
    sleep 15
    result=$(curl --fail --silent --show-error \
      -H "Authorization: Bearer $MINIMAX_API_KEY" \
      "$API_BASE/v2/query/video_generation/$task_id")
    status=$(printf '%s' "$result" | jq -r '.task.status // .status // "unknown"')
    echo "Scene $n status: $status"
    if [ "$status" = "succeeded" ]; then
      video_url=$(printf '%s' "$result" | jq -er '.task.content.url // .content.url')
      break
    fi
    if [ "$status" = "failed" ] || [ "$status" = "cancelled" ]; then
      echo "MiniMax H3 task failed: $(printf '%s' "$result" | jq -c '.task.base_resp // .base_resp // .task.status_msg // .status_msg // .task')"
      exit 1
    fi
  done
  if [ -z "$video_url" ]; then
    echo "Timed out waiting for MiniMax H3 scene $n"
    exit 1
  fi
  curl --fail --location --retry 3 "$video_url" -o "$OUT_DIR/scene-$n.mp4"
  test -s "$OUT_DIR/scene-$n.mp4"
done

# Normalize every generated clip before concatenation.
for i in 1 2 3 4; do
  ffmpeg -y -i "$OUT_DIR/scene-$i.mp4" \
    -an -vf "scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,fps=30,format=yuv420p" \
    -c:v libx264 -preset veryfast -crf 19 "$OUT_DIR/normalized-$i.mp4"
  printf "file '%s/%s/normalized-%s.mp4'\n" "$PWD" "$OUT_DIR" "$i" >> "$OUT_DIR/concat.txt"
done

ffmpeg -y -f concat -safe 0 -i "$OUT_DIR/concat.txt" \
  -vf "tpad=stop_mode=clone:stop_duration=1" -t 49 \
  -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p \
  -an "$OUT_DIR/h3-picture.mp4"

# Keep the Hindi Piper narration and original ambience over the AI-generated footage.
ffmpeg -y -i "$OUT_DIR/h3-picture.mp4" \
  -i public/story-audio/narration.wav \
  -i public/story-audio/train-atmosphere.wav \
  -filter_complex "[1:a]volume=1.0[voice];[2:a]volume=0.18[amb];[voice][amb]amix=inputs=2:duration=longest:dropout_transition=2[a]" \
  -map 0:v:0 -map "[a]" -t 49 -c:v copy -c:a aac -b:a 192k \
  out/akhri-train-ka-musafir-ai-h3.mp4

test -s out/akhri-train-ka-musafir-ai-h3.mp4
