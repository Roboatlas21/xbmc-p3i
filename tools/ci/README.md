# P3i host regressions and device-target compilation

The temporary workflow runs every `tools/test-*.py` harness from the checked-out source, split across eight shards. Supported `--negative-controls` are enabled automatically. Script failures and timeouts fail the job, and individual logs and JSON results are uploaded. The separate lifecycle job runs the unmodified upstream lifecycle test and its existing negative controls. The PR-specific EOF test is not part of the upstream baseline.

Host FFmpeg 8.1 (including the Kodi libpostproc patch) and CoreELEC's pinned libass revision are built once and shared with the shards. The host harnesses test production code with the boundaries documented in each script; they do not establish on-device behavior. The real-film subtitle regression requires the original MKV/SRT, so it is reported separately as an external fixture requirement.

For the actual AM6B+ compilation, prepare a dedicated build workspace following [Pannal's build instructions](https://github.com/pannal/CoreELEC/blob/9ac15ec204103d5db13a33bbf6ad91706c284e64/README.md). Check out CoreELEC at `9ac15ec204103d5db13a33bbf6ad91706c284e64` and the local Kodi checkout at `7d692339ada6dcc16641bb75bed1b2e84b94fd17`; provision the other local source checkouts and build dependencies described there. Then run:

```sh
P3I_CORELEC_DIR=/path/to/prepared/CoreELEC bash tools/ci/build-coreelec-kodi.sh
```

The optional GitHub job uses a dedicated self-hosted Linux runner labeled `p3i-coreelec`. Set repository variables `P3I_CORELEC_BUILD_ENABLED=true` and `P3I_CORELEC_DIR` (absolute path on that runner) only once that workspace is ready. No hosted runner is queued for this large cross-build by default. The script refuses mismatched or dirty source checkouts and does not reset them. The device build is independent of the host results and must pass separately; real playback still requires a device smoke test.

No desktop Kodi build or Amlogic application stubs are part of this configuration.

Additional host fixtures are pinned to Pannal's CoreELEC package recipes and kernel revision: CE FFmpeg 8.1.3 source (AVI extraction), patched libbluray 1.5.0 headers, fmt 10.2.1 headers, the real native JsonSchemaBuilder, kernel source excerpts, and the exact PlexMod Git revisions expected by its harness. The host dependencies job records fixture preparation failures, while all shards still execute. No original media is fabricated.
