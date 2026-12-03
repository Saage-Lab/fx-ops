# Walkie-Talkie Loop — construction notes (Project "Ears & Mouth")

## Goal
Continuous voice conversation through the termux-mcp bridge:
user talks at phone mic → record_audio → speech_to_text (on-phone tool) →
text to Hermes (via chat or bridge poll) → Hermes reply → text_to_speech
(on-phone or server-side) → media_player_control → phone speaker.

## Inventoried pieces (all verified present in the 57-tool roster, Dec 1)
- record_audio (mic capture to file)
- speech_to_text (transcribes to text)
- text_to_speech (speak text aloud — phone-side termux-tts)
- media_player_control (play files)
- download_file / share_file / read_file / write_file (transfer)
- execute_command (orchestration glue)

## Server-side half (VERIFIED WORKING Dec 1, standalone)
- TTS render: text_to_speech TOOL → mp3 under /opt/data/cache/audio/. Discord
  delivery as MEDIA: path confirmed twice (male voice requested: provider is
  edge; discord voice男女 selectable at platform config, not per-call).
- STT: faster-whisper 1.2.1 in tools python; decode via av.AudioResampler
  (see adb-phone-audio-loop skill /opt/data/cache/scratch/stt_probe.py).

## The MISSING LINK (why not live yet)
Termux-MCP ↔ Hermes has no standing bidirectional channel. Currently calls
are fire-once scripts pushed through cloudflared quick tunnels (die on 429 /
expire), and there is no persistent socket Hermes can poll for incoming mic
audio. Options to close the gap, cheapest first:

1. POLL DOCTRINE (no new infra): put a loop on the root box that watches a
   directory (/root/wt/inbox) through the MCP bridge; Hermes drops tts.mp3
   there + plays via media_player_control; phone-side dropbox collects
   record_audio files which the same loop uploads to Hermes via the existing
   curl -F upload endpoint. Cadence 2-5s. Feels like a walkie-talkie.
2. WEBSOCKET: termux-mcp may expose ws later; watch repo releases.
3. Persistent named tunnel (Cloudflare account, free tier) → stable URL →
   subscribe webhook; cleanest, needs a Cloudflare login decision.

## Implementation order (when resumed)
1. Write wt_loop.sh for root box (pull instructions from Hermes-served queue
   file at /wt/pending — Hermes rewrites it each turn).
2. Extend Hermes uploads server with /wt/pending writable path.
3. Phone-side bootstrap script wt_install.sh: ensures storage perms
   (termux-setup-storage), installs jq + curl if missing, registers loop into
   $PREFIX/var/service via runsv (proper sv integration, unlike Fold8).
4. First live test: Chris speaks 'testing one two' → ring 24h.
5. Latencies: mic→inbox ~1s, upload ~1s, whisper cpu tiny.en ~0.3-2s, tts
   ~1-2s, playback immediate ⇒ worst case ~6s round-trip. Good enough v1.

## Blockers at park time
- Quick-tunnel 429 (retry window unknown; named tunnel = the fix)
- Battery 11% event earlier (ensure charger during long loops)
- tts male voice = provider config, set in platform not per call
