# Hindi Voxel Story Reel (prototype)

This branch adds a manually triggered GitHub Actions workflow that renders a 36-second,
9:16 blocky/voxel-style animated story and uploads the MP4 as a workflow artifact.

## Run it

1. Open **Actions** in this repository.
2. Select **Create Hindi Voxel Story Reel**.
3. Choose **Run workflow** and select branch `feature/hindi-voxel-reels`.
4. Wait for the render job to finish.
5. Open the run and download the `hindi-voxel-story-reel` artifact.

## What this first version does

- Creates original, procedural voxel-inspired 2.5D artwork (not a generative AI video model).
- Renders a vertical 720x1280 H.264 MP4.
- Attempts Hindi narration with the system `espeak-ng` Hindi voice.
- Burns Hindi story captions into the video.
- Uploads the MP4 for 14 days.

## Current limitations

This is a working foundation/prototype, not yet a full text-to-video AI studio.
The story and scene timing are currently fixed to **आख़िरी फूल**. It does not call
paid video-generation APIs, so it does not need an API key or paid credits. The
visuals are procedural and simpler than the Instagram reference. A later phase can
connect a provider such as a properly licensed image/video generation API and add
editable story inputs, character reference images, richer 3D assets, and music.
