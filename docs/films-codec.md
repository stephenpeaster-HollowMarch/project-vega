# Duel film codec comparison

Keep H.264 for now. AV1 led both averages at comparable size, but no candidate reached 0.985 on fast motion. These six seconds measure image similarity only. Phone decoding, playback pacing and full-film sizes remain untested.

## Matched video payload

| Encode | Packet bytes | Dark mean SSIM | Fast mean SSIM |
|---|---:|---:|---:|
| Shipped | 4,414,494 | 0.978320 | 0.978879 |
| x264 slow animation | 4,449,677 | 0.980604 | 0.977262 |
| x265 slow | 4,422,839 | 0.983883 | 0.979212 |
| VP9 good speed 1, two passes | 4,468,794 | 0.979708 | 0.981381 |
| SVT-AV1 preset 4 | 4,420,428 | 0.986819 | 0.981570 |

## Higher bitrate trials

| Encode | Packet bytes | Dark mean SSIM | Fast mean SSIM |
|---|---:|---:|---:|
| x264 slow animation 8025 kb/s | 6,589,721 | 0.986576 | 0.984791 |
| x264 slow animation 8150 kb/s | 6,688,554 | 0.986776 | 0.985004 |

The first tested AVC pass above both group thresholds cost 51.5% more video bytes. Its weakest individual window still scored 0.978897. This brackets the target for this sample only.

## Six one-second windows

Frame numbers start at zero. Each start includes 24 consecutive frames. The last four columns use the matched-size trials.

| Edited source | Group | Source start | Shipped start | Shipped SSIM | AVC | HEVC | VP9 | AV1 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 1-charge-5s-good.bin | dark | 76 | 76 | 0.980791 | 0.985560 | 0.988321 | 0.984538 | 0.986872 |
| 1-charge-5s-good.bin | fast | 24 | 24 | 0.984023 | 0.987430 | 0.987935 | 0.988833 | 0.988737 |
| 2-win-break-with-sword.bin | dark | 78 | 199 | 0.971043 | 0.974261 | 0.977892 | 0.966110 | 0.982704 |
| 2-win-break-with-sword.bin | fast | 33 | 154 | 0.972916 | 0.967805 | 0.970033 | 0.974721 | 0.970344 |
| 3-win-kneel-cut.bin | dark | 110 | 337 | 0.983127 | 0.981990 | 0.985436 | 0.988477 | 0.990882 |
| 3-win-kneel-cut.bin | fast | 22 | 249 | 0.979697 | 0.976550 | 0.979669 | 0.980589 | 0.985629 |

Use the edited inputs from `art/bosses/duel/film2/plan.json` and the corresponding frames in `tools/bridge3d/films/film_duel_charge.bin`. Select the darkest mean grayscale window per clip and the nonoverlapping window with highest mean absolute frame change, excluding its two largest changes. Selection used 90×160 thumbnails and excluded the first five kneel frames.

Scale the edited inputs at 24 fps with Lanczos to cover 720×1280, center crop, then convert through BGR24 to YUV420p. Concatenate in table order. Encode with a maximum GOP of 12 and compare FFmpeg SSIM All against the uncompressed windows after matching timestamps by frame index. Average the three windows equally per group. The four matched trials fell within 1.3% of the shipped windows’ combined video packet bytes, excluding audio and container overhead. The shipped frames come from a continuous film with different keyframe placement.
