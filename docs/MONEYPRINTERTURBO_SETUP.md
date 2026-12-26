# MoneyPrinterTurbo integration

This integration adds a separate GitHub Actions workflow that runs the upstream
[MoneyPrinterTurbo](https://github.com/harry0703/MoneyPrinterTurbo) CLI. It does
not replace OpenMontage's existing pipelines or the earlier voxel prototype.

## One-time setup

Add these two repository Actions secrets in **Settings → Secrets and variables
→ Actions → New repository secret**:

- `MPT_LLM_API_KEY`: a Moonshot/Kimi API key. MoneyPrinterTurbo uses Moonshot
  as the configured script-writing provider in this workflow.
- `MPT_PEXELS_API_KEY`: a Pexels API key for stock-video search/download.

Never paste keys into workflow files, commits, or chat. The workflow writes them
only into the temporary runner's untracked `MoneyPrinterTurbo/config.toml`.

## Generate a video

1. Open **Actions** in this repository.
2. Select **Generate Hindi AI Reel (MoneyPrinterTurbo)**.
3. Tap **Run workflow**.
4. Enter a topic/story idea and choose portrait `9:16`.
5. Wait for the run to finish successfully.
6. Download the `moneyprinterturbo-hindi-reel` artifact and extract the MP4.

The workflow requests Hindi script generation, a Hindi Edge TTS voice, subtitles,
Pexels footage, and FFmpeg composition. The upstream project may change its CLI
or dependency lockfile; if so, the run can fail and must be updated against the
upstream version rather than silently falling back to the old procedural renderer.

## Important limitations and costs

- GitHub Actions is a temporary batch runner, not a permanent hosted website.
- Script generation requires a working Moonshot/Kimi API key and may incur API
  charges under that provider's pricing.
- Pexels API access is subject to Pexels' terms and rate limits.
- Edge TTS is an online service; availability and voice quality can vary.
- MoneyPrinterTurbo primarily assembles matched stock footage. It does not
  guarantee original 3D character animation or consistent Minecraft-style
  characters.
- The existing **Create Hindi Voxel Story Reel** workflow remains unchanged.
