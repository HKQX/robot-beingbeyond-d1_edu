# arm_calibration — D1 EDU 手眼标定工具

*[中文版](./README_CN.md)*

Bench calibration toolchain for the D1 EDU head-arm and left-eye camera: collect
click points against a chessboard, fit the camera→base homography, and validate by
click-to-hover. Modules are the same files the grasp skill vendors (kept as a synced
snapshot; re-sync from the skill package after any fix).

| File | Role |
|---|---|
| `calibrate_handeye.py` | CLI/GUI entry: `live` (collect), `fit`, `project`, `validate`, plus `check-sdk` / `check-preparation` |
| `geometry.py` | npz save/load, homography fitting, projection, region checks |
| `camera.py` | left-eye capture from the stereo camera |
| `edu_arm.py` | EDU SDK adapter: state checks, head/arm motion, session limits, home-and-close |
| `preparation.py` | EDU numeric IK, lift/wrist preparation path pre-check |
| `offline_pixel_map.py` | offline pixel→base mapping checks |
| `test_click_goto.py` | standalone click-to-hover validation |

## Usage

Run on the robot host with the EDU SDK venv, after verifying the serial and camera
device paths (`SERIAL` / `CAMERA` constants at the top of `calibrate_handeye.py`):

```bash
cd tools/arm_calibration
~/d1_edu_deploy/venv-py310/bin/python -B calibrate_handeye.py live     # collect points (operator GUI)
~/d1_edu_deploy/venv-py310/bin/python -B calibrate_handeye.py fit      # fit and save a new npz
```

`live` starts with the Example-2 posture, moves the head by keys (I/K/J/L, 2°),
locks the view, and saves click points with `space`; `C` fits and saves a new
timestamped npz (never overwrites). Session range, tolerances and safety notes are
in the workspace docs; moving commands require on-site authorization and safety
measures — this is a **motion-capable** tool.

## Outputs and where they go

`fit` writes `handeye_calib.<timestamp>.npz` plus a raw samples file and a
`*.head.json` beside it. The deployed grasp skill does **not** read files from this
directory: it loads the calibration shipped in the skill package (`models/`) and
fingerprints it against the alignment and hand-pose records. After a re-calibration,
update the skill package `models/` per its README (replace npz + head.json, re-record
the two json records on this robot) — three files are fingerprint-bound.

The fitted plane is whatever surface the points were collected on; the homography
only holds for that plane. Remounting the camera or changing the table invalidates
the calibration.

## License

MulanPSL-2.0
