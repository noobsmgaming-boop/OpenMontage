#!/usr/bin/env bash
set -euo pipefail

mkdir -p public/story-audio
cat > /tmp/akhri-train-narration-hi.txt <<'NARRATION'
रात के बारह बजकर सात मिनट हुए थे। बारिश में आख़िरी ट्रेन पुराने शहर की तरफ़ बढ़ रही थी। आरव घर लौट रहा था, तभी डिब्बे में एक बूढ़ा अजनबी आकर बैठा। उसने पूछा, बेटा, क्या यह ट्रेन आज भी पुराने शहर जाती है? आरव ने सिर हिलाया। बूढ़े ने एक टिकट दिखाया। उस पर तारीख़ थी, चौदह अगस्त उन्नीस सौ छिहत्तर। जबकि आज साल था दो हज़ार छब्बीस। फिर उसने एक पुरानी तस्वीर निकाली। तस्वीर में खड़ा छोटा बच्चा बिल्कुल आरव जैसा दिखता था। बूढ़े ने कहा, तुम्हारे दादाजी ने वादा किया था कि तुम एक दिन ज़रूर लौटोगे। अगले स्टेशन पर ट्रेन रुकी। आरव ने पलटकर देखा, तो सीट खाली थी। वहाँ सिर्फ़ वही तस्वीर पड़ी थी। पीछे लिखा था, चौदह अगस्त उन्नीस सौ छिहत्तर। और उसके नीचे, आरव का नाम। कुछ सफ़र कभी ख़त्म नहीं होते।
NARRATION

# Neural, offline Hindi narration (Piper). No paid API key or account is used.
# The model is an open Hindi medium voice distributed by the Piper voices project.
VOICE_DIR="public/story-audio/voice"
mkdir -p "$VOICE_DIR"
VOICE_BASE="https://huggingface.co/rhasspy/piper-voices/resolve/main/hi/hi_IN/pratham/medium"
curl --fail --location --retry 3 "$VOICE_BASE/hi_IN-pratham-medium.onnx" -o "$VOICE_DIR/hi_IN-pratham-medium.onnx"
curl --fail --location --retry 3 "$VOICE_BASE/hi_IN-pratham-medium.onnx.json" -o "$VOICE_DIR/hi_IN-pratham-medium.onnx.json"

python3 -m venv /tmp/piper-venv
/tmp/piper-venv/bin/python -m pip install --disable-pip-version-check --quiet --upgrade pip
/tmp/piper-venv/bin/python -m pip install --disable-pip-version-check --quiet piper-tts
/tmp/piper-venv/bin/piper \
  --model "$VOICE_DIR/hi_IN-pratham-medium.onnx" \
  --config "$VOICE_DIR/hi_IN-pratham-medium.onnx.json" \
  --length_scale 0.96 \
  --output_file public/story-audio/narration.wav \
  < /tmp/akhri-train-narration-hi.txt

# Original train/rain ambience and a restrained suspense drone.
ffmpeg -y \
  -f lavfi -i "anoisesrc=color=pink:amplitude=0.28:duration=49:sample_rate=44100" \
  -f lavfi -i "anoisesrc=color=white:amplitude=0.10:duration=49:sample_rate=44100" \
  -f lavfi -i "sine=frequency=48:duration=49:sample_rate=44100" \
  -f lavfi -i "sine=frequency=73.42:duration=49:sample_rate=44100" \
  -filter_complex "[0:a]highpass=f=70,lowpass=f=420,volume=0.42[rumble];[1:a]highpass=f=1800,lowpass=f=6500,volume=0.11[rain];[2:a]volume=0.17[drone1];[3:a]volume=0.07[drone2];[rumble][rain][drone1][drone2]amix=inputs=4:normalize=0,afade=t=in:st=0:d=2,afade=t=out:st=45:d=4,alimiter=limit=0.85[out]" \
  -map "[out]" -c:a pcm_s16le public/story-audio/train-atmosphere.wav

test -s public/story-audio/narration.wav
test -s public/story-audio/train-atmosphere.wav
echo "Narration duration:"
ffprobe -v error -show_entries format=duration -of csv=p=0 public/story-audio/narration.wav
echo "Atmosphere duration:"
ffprobe -v error -show_entries format=duration -of csv=p=0 public/story-audio/train-atmosphere.wav
